import 'dart:math' as math;

/// FSRS-6 scheduling, ported from the server's pinned `fsrs` 6.3.4 library
/// (services/api/app/scheduling.py). Default parameters, fuzzing OFF, so the same
/// review history gives the same due dates on the phone and on the server.
/// Parity is checked against services/api/tests/golden/fsrs_vectors.json.
enum FsrsState { learning, review, relearning }

enum FsrsRating { again, hard, good, easy }

/// Card state. [step] is null outside Learning and Relearning. [stability] and
/// [difficulty] are null until the first review.
class FsrsCard {
  const FsrsCard({
    this.state = FsrsState.learning,
    this.step = 0,
    this.stability,
    this.difficulty,
    required this.due,
    this.lastReview,
  });

  final FsrsState state;
  final int? step;
  final double? stability;
  final double? difficulty;
  final DateTime due;
  final DateTime? lastReview;
}

class FsrsOutcome {
  const FsrsOutcome({required this.card, required this.dueAt, required this.intervalDays});
  final FsrsCard card;
  final DateTime dueAt;
  final double intervalDays;
}

class FsrsScheduler {
  FsrsScheduler({
    this.parameters = defaultParameters,
    this.desiredRetention = 0.9,
    this.learningSteps = const [Duration(minutes: 1), Duration(minutes: 10)],
    this.relearningSteps = const [Duration(minutes: 10)],
    this.maximumInterval = 36500,
  }) : _decay = -parameters[20] {
    _factor = math.pow(0.9, 1 / _decay).toDouble() - 1;
  }

  static const List<double> defaultParameters = [
    0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796,
    1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542,
  ];

  static const String version = 'fsrs-6.3.4-default-params';

  final List<double> parameters;
  final double desiredRetention;
  final List<Duration> learningSteps;
  final List<Duration> relearningSteps;
  final int maximumInterval;
  final double _decay;
  late final double _factor;

  static const double _stabilityMin = 0.001;
  static const double _difficultyMin = 1.0;
  static const double _difficultyMax = 10.0;

  /// One review step. Pure: the input card is not changed.
  FsrsOutcome reviewCard(FsrsCard card, FsrsRating rating, DateTime when) {
    final now = when.toUtc();
    final last = card.lastReview;
    final daysSince = last == null ? null : _pyDays(now.difference(last));
    final oldStability = card.stability;
    final retrievability = _retrievability(last, oldStability, now);

    var state = card.state;
    int? step = card.step;
    var stability = oldStability;
    var difficulty = card.difficulty;
    double nextSeconds;

    switch (card.state) {
      case FsrsState.learning:
        if (stability == null || difficulty == null) {
          stability = _initialStability(rating);
          difficulty = _initialDifficulty(rating, clamp: true);
        } else if (daysSince != null && daysSince < 1) {
          stability = _shortTermStability(stability, rating);
          difficulty = _nextDifficulty(difficulty, rating);
        } else {
          stability = _nextStability(difficulty, stability, retrievability, rating);
          difficulty = _nextDifficulty(difficulty, rating);
        }
        final s = step ?? 0;
        if (learningSteps.isEmpty ||
            (s >= learningSteps.length && rating != FsrsRating.again)) {
          state = FsrsState.review;
          step = null;
          nextSeconds = _intervalDays(stability) * 86400;
        } else {
          switch (rating) {
            case FsrsRating.again:
              step = 0;
              nextSeconds = _seconds(learningSteps[0]);
            case FsrsRating.hard:
              nextSeconds = _hardSeconds(learningSteps, s);
            case FsrsRating.good:
              if (s + 1 == learningSteps.length) {
                state = FsrsState.review;
                step = null;
                nextSeconds = _intervalDays(stability) * 86400;
              } else {
                step = s + 1;
                nextSeconds = _seconds(learningSteps[step]);
              }
            case FsrsRating.easy:
              state = FsrsState.review;
              step = null;
              nextSeconds = _intervalDays(stability) * 86400;
          }
        }

      case FsrsState.review:
        if (daysSince != null && daysSince < 1) {
          stability = _shortTermStability(stability!, rating);
        } else {
          stability = _nextStability(difficulty!, stability!, retrievability, rating);
        }
        difficulty = _nextDifficulty(difficulty!, rating);
        if (rating == FsrsRating.again) {
          if (relearningSteps.isEmpty) {
            nextSeconds = _intervalDays(stability) * 86400;
          } else {
            state = FsrsState.relearning;
            step = 0;
            nextSeconds = _seconds(relearningSteps[0]);
          }
        } else {
          nextSeconds = _intervalDays(stability) * 86400;
        }

      case FsrsState.relearning:
        if (daysSince != null && daysSince < 1) {
          stability = _shortTermStability(stability!, rating);
          difficulty = _nextDifficulty(difficulty!, rating);
        } else {
          stability = _nextStability(difficulty!, stability!, retrievability, rating);
          difficulty = _nextDifficulty(difficulty, rating);
        }
        final s = step ?? 0;
        if (relearningSteps.isEmpty ||
            (s >= relearningSteps.length && rating != FsrsRating.again)) {
          state = FsrsState.review;
          step = null;
          nextSeconds = _intervalDays(stability) * 86400;
        } else {
          switch (rating) {
            case FsrsRating.again:
              step = 0;
              nextSeconds = _seconds(relearningSteps[0]);
            case FsrsRating.hard:
              nextSeconds = _hardSeconds(relearningSteps, s);
            case FsrsRating.good:
              if (s + 1 == relearningSteps.length) {
                state = FsrsState.review;
                step = null;
                nextSeconds = _intervalDays(stability) * 86400;
              } else {
                step = s + 1;
                nextSeconds = _seconds(relearningSteps[step]);
              }
            case FsrsRating.easy:
              state = FsrsState.review;
              step = null;
              nextSeconds = _intervalDays(stability) * 86400;
          }
        }
    }

    final dueAt = now.add(Duration(microseconds: (nextSeconds * 1e6).round()));
    final next = FsrsCard(
      state: state,
      step: step,
      stability: stability,
      difficulty: difficulty,
      due: dueAt,
      lastReview: now,
    );
    return FsrsOutcome(
      card: next,
      dueAt: dueAt,
      intervalDays: _roundTo6(dueAt.difference(now).inMicroseconds / 86400e6),
    );
  }

  /// Full replay in (time, rating name) order, as the server does.
  FsrsOutcome replay(List<(DateTime, FsrsRating)> history) {
    final sorted = [...history]
      ..sort((a, b) {
        final byTime = a.$1.toUtc().compareTo(b.$1.toUtc());
        return byTime != 0 ? byTime : a.$2.name.compareTo(b.$2.name);
      });
    var card = FsrsCard(due: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    FsrsOutcome? last;
    for (final (at, rating) in sorted) {
      last = reviewCard(card, rating, at);
      card = last.card;
    }
    if (last == null) {
      throw StateError('replay needs at least one review');
    }
    return last;
  }

  // ---- internals, mirroring fsrs/scheduler.py ----

  double _retrievability(DateTime? last, double? stability, DateTime now) {
    if (last == null || stability == null) return 0;
    final elapsed = math.max(0, _pyDays(now.difference(last)));
    return math.pow(1 + _factor * elapsed / stability, _decay).toDouble();
  }

  double _clampStability(double s) => math.max(s, _stabilityMin);

  double _clampDifficulty(double d) => math.min(math.max(d, _difficultyMin), _difficultyMax);

  double _initialStability(FsrsRating r) => _clampStability(parameters[r.index]);

  double _initialDifficulty(FsrsRating r, {required bool clamp}) {
    final d = parameters[4] - math.exp(parameters[5] * r.index) + 1;
    return clamp ? _clampDifficulty(d) : d;
  }

  int _intervalDays(double stability) {
    final raw = (stability / _factor) * (math.pow(desiredRetention, 1 / _decay).toDouble() - 1);
    var days = _roundHalfEven(raw);
    days = math.max(days, 1);
    return math.min(days, maximumInterval);
  }

  double _shortTermStability(double stability, FsrsRating r) {
    var inc = math.exp(parameters[17] * (r.index - 3 + parameters[18])) *
        math.pow(stability, -parameters[19]);
    if (r != FsrsRating.again) inc = math.max(inc, 1.0);
    return _clampStability(stability * inc);
  }

  double _nextDifficulty(double difficulty, FsrsRating r) {
    final arg1 = _initialDifficulty(FsrsRating.easy, clamp: false);
    final delta = -(parameters[6] * (r.index - 3));
    final arg2 = difficulty + (10.0 - difficulty) * delta / 9.0;
    return _clampDifficulty(parameters[7] * arg1 + (1 - parameters[7]) * arg2);
  }

  double _nextStability(double d, double s, double retrievability, FsrsRating r) {
    final next = r == FsrsRating.again
        ? _nextForgetStability(d, s, retrievability)
        : _nextRecallStability(d, s, retrievability, r);
    return _clampStability(next);
  }

  double _nextForgetStability(double d, double s, double retrievability) {
    final long = parameters[11] *
        math.pow(d, -parameters[12]) *
        (math.pow(s + 1, parameters[13]) - 1) *
        math.exp((1 - retrievability) * parameters[14]);
    final short = s / math.exp(parameters[17] * parameters[18]);
    return math.min(long.toDouble(), short);
  }

  double _nextRecallStability(double d, double s, double retrievability, FsrsRating r) {
    final hardPenalty = r == FsrsRating.hard ? parameters[15] : 1.0;
    final easyBonus = r == FsrsRating.easy ? parameters[16] : 1.0;
    return s *
        (1 +
            math.exp(parameters[8]) *
                (11 - d) *
                math.pow(s, -parameters[9]) *
                (math.exp((1 - retrievability) * parameters[10]) - 1) *
                hardPenalty *
                easyBonus);
  }

  double _hardSeconds(List<Duration> steps, int step) {
    if (step == 0 && steps.length == 1) return _seconds(steps[0]) * 1.5;
    if (step == 0 && steps.length >= 2) {
      return (_seconds(steps[0]) + _seconds(steps[1])) / 2.0;
    }
    return _seconds(steps[step]);
  }

  static double _seconds(Duration d) => d.inMicroseconds / 1e6;

  /// Python's timedelta.days: floor of the whole days.
  static int _pyDays(Duration d) => (d.inMicroseconds / 86400e6).floor();

  /// Python's round(): halves go to the even neighbour.
  static int _roundHalfEven(double x) {
    final f = x.floor();
    final diff = x - f;
    if (diff > 0.5) return f + 1;
    if (diff < 0.5) return f;
    return f.isEven ? f : f + 1;
  }

  static double _roundTo6(double x) => double.parse(x.toStringAsFixed(6));
}
