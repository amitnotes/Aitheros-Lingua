import 'package:aitheros_lingua/core/mastery.dart';
import 'package:aitheros_lingua/core/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

ItemProgress p({
  String id = 'x',
  bool introduced = true,
  DateTime? due,
  double? interval,
  int successes = 0,
  Rating? latest,
}) =>
    ItemProgress(
      itemId: id,
      introduced: introduced,
      dueAt: due,
      intervalDays: interval,
      successfulReviews: successes,
      latestRating: latest,
    );

void main() {
  final now = DateTime.utc(2026, 12, 8, 12);

  test('mastered needs 3 successes, latest Good/Easy and interval >= 14 days', () {
    expect(isMastered(p(successes: 3, latest: Rating.good, interval: 14)), isTrue);
    expect(isMastered(p(successes: 2, latest: Rating.good, interval: 14)), isFalse);
    expect(isMastered(p(successes: 3, latest: Rating.hard, interval: 14)), isFalse);
    expect(isMastered(p(successes: 3, latest: Rating.good, interval: 13.9)), isFalse);
  });

  test('a non-introduced item is never mastered or due', () {
    final item = p(introduced: false, successes: 5, latest: Rating.easy, interval: 30, due: now.subtract(const Duration(days: 1)));
    expect(isMastered(item), isFalse);
    expect(isDue(item, now), isFalse);
  });

  test('due is at or before now', () {
    expect(isDue(p(due: now), now), isTrue);
    expect(isDue(p(due: now.add(const Duration(minutes: 1))), now), isFalse);
  });

  test('summary counts introduced, due and mastered separately', () {
    final items = [
      p(id: 'a', due: now.subtract(const Duration(hours: 1))),
      p(id: 'b', due: now.add(const Duration(days: 1))),
      p(id: 'c', introduced: false),
      p(id: 'd', successes: 3, latest: Rating.easy, interval: 20, due: now.add(const Duration(days: 5))),
    ];
    final s = summarise(items, now);
    expect(s.introduced, 3);
    expect(s.due, 1);
    expect(s.mastered, 1);
  });
}
