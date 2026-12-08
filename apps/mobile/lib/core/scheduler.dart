/// Deterministic P0 review scheduler (PRD learning rules).
///
/// Behind an interface so FSRS can replace it in M2 with golden parity tests.
/// Intervals: Again = 10 minutes, Hard = 1 day, Good = 3 days, Easy = 7 days.
/// Consecutive Good/Easy answers may double the previous interval, capped at 90 days.
/// This is NOT FSRS. No FSRS claim is made until it is implemented and tested.
enum Rating { again, hard, good, easy }

extension RatingX on Rating {
  String get wire => name;
  static Rating parse(String value) =>
      Rating.values.firstWhere((r) => r.name == value,
          orElse: () => throw ArgumentError.value(value, 'rating', 'unknown rating'));
  bool get isSuccess => this == Rating.good || this == Rating.easy;
}

class ReviewOutcome {
  const ReviewOutcome({required this.dueAt, required this.intervalDays});
  final DateTime dueAt;
  final double intervalDays;
}

abstract class Scheduler {
  String get version;
  ReviewOutcome next({
    required Rating rating,
    required DateTime now,
    required double? previousIntervalDays,
    required Rating? previousRating,
  });
}

class SimpleSchedulerV1 implements Scheduler {
  const SimpleSchedulerV1();

  static const String id = 'p0-simple-v1';
  static const double maxIntervalDays = 90;

  @override
  String get version => id;

  @override
  ReviewOutcome next({
    required Rating rating,
    required DateTime now,
    required double? previousIntervalDays,
    required Rating? previousRating,
  }) {
    if (rating == Rating.again) {
      final due = now.add(const Duration(minutes: 10));
      return ReviewOutcome(dueAt: due, intervalDays: 10 / (24 * 60));
    }
    final base = rating == Rating.hard
        ? 1.0
        : rating == Rating.good
            ? 3.0
            : 7.0;
    var interval = base;
    final consecutive = rating.isSuccess &&
        previousRating != null &&
        previousRating.isSuccess &&
        previousIntervalDays != null;
    if (rating.isSuccess && consecutive) {
      final doubled = previousIntervalDays * 2;
      if (doubled > interval) interval = doubled;
    }
    if (interval > maxIntervalDays) interval = maxIntervalDays;
    return ReviewOutcome(
      dueAt: now.add(Duration(minutes: (interval * 24 * 60).round())),
      intervalDays: interval,
    );
  }
}
