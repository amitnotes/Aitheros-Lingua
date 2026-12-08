import 'package:aitheros_lingua/core/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const s = SimpleSchedulerV1();
  final t0 = DateTime.utc(2026, 12, 8, 9, 30);

  test('version is the P0 deterministic scheduler, not FSRS', () {
    expect(s.version, 'p0-simple-v1');
    expect(s.version.toLowerCase(), isNot(contains('fsrs')));
  });

  test('Again is due in 10 minutes', () {
    final o = s.next(rating: Rating.again, now: t0, previousIntervalDays: null, previousRating: null);
    expect(o.dueAt, t0.add(const Duration(minutes: 10)));
  });

  test('Hard = 1 day, Good = 3 days, Easy = 7 days on first success', () {
    expect(s.next(rating: Rating.hard, now: t0, previousIntervalDays: null, previousRating: null).intervalDays, 1);
    expect(s.next(rating: Rating.good, now: t0, previousIntervalDays: null, previousRating: null).intervalDays, 3);
    expect(s.next(rating: Rating.easy, now: t0, previousIntervalDays: null, previousRating: null).intervalDays, 7);
  });

  test('consecutive Good doubles the previous interval', () {
    final o = s.next(rating: Rating.good, now: t0, previousIntervalDays: 3, previousRating: Rating.good);
    expect(o.intervalDays, 6);
  });

  test('interval is capped at 90 days', () {
    final o = s.next(rating: Rating.easy, now: t0, previousIntervalDays: 80, previousRating: Rating.easy);
    expect(o.intervalDays, 90);
  });

  test('a lapse breaks the doubling chain', () {
    final o = s.next(rating: Rating.good, now: t0, previousIntervalDays: 30, previousRating: Rating.again);
    expect(o.intervalDays, 3);
  });

  test('Rating parsing rejects unknown values', () {
    expect(RatingX.parse('good'), Rating.good);
    expect(() => RatingX.parse('perfect'), throwsArgumentError);
  });
}
