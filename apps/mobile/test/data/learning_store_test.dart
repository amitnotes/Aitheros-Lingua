import 'package:aitheros_lingua/core/mastery.dart';
import 'package:aitheros_lingua/core/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 8, 9, 30);

  test('recording the same review event twice stores one event (idempotent)', () async {
    final store = await memoryStore();
    await store.introduce('lem-etre', t0);
    final first = await store.recordReview(eventId: 'e-1', itemId: 'lem-etre', rating: Rating.good, at: t0, timezone: 'UTC');
    final again = await store.recordReview(eventId: 'e-1', itemId: 'lem-etre', rating: Rating.good, at: t0, timezone: 'UTC');
    expect(first, isTrue);
    expect(again, isFalse);
    expect(await store.reviewEventCount(), 1);
  });

  test('a review schedules the item and updates progress', () async {
    final store = await memoryStore();
    await store.introduce('lem-etre', t0);
    await store.recordReview(eventId: 'e-1', itemId: 'lem-etre', rating: Rating.good, at: t0, timezone: 'UTC');
    final p = await store.progressFor('lem-etre');
    expect(p.introduced, isTrue);
    expect(p.latestRating, Rating.good);
    // FSRS: a first Good moves the card to the 10-minute learning step.
    expect(p.dueAt, t0.add(const Duration(minutes: 10)));
    expect(p.successfulReviews, 1);
  });

  test('due items come back once their due time has passed, oldest first', () async {
    final store = await memoryStore();
    await store.introduce('a', t0);
    await store.introduce('b', t0);
    await store.recordReview(eventId: 'ea', itemId: 'a', rating: Rating.again, at: t0, timezone: 'UTC');
    await store.recordReview(eventId: 'eb', itemId: 'b', rating: Rating.hard, at: t0, timezone: 'UTC');
    expect(await store.dueItemIds(t0), isEmpty);
    // FSRS learning steps: Again = 1 minute, first Hard = 5.5 minutes (mean of 1 and 10).
    expect(await store.dueItemIds(t0.add(const Duration(minutes: 2))), ['a']);
    expect(await store.dueItemIds(t0.add(const Duration(minutes: 6))), ['a', 'b']);
  });

  test('removing a saved item keeps its row and learning history', () async {
    final store = await memoryStore();
    await store.introduce('lem-pain', t0);
    await store.recordReview(eventId: 'e-9', itemId: 'lem-pain', rating: Rating.good, at: t0, timezone: 'UTC');
    await store.setSaved('lem-pain', true, t0);
    expect(await store.savedIds(), contains('lem-pain'));
    await store.setSaved('lem-pain', false, t0);
    expect(await store.savedIds(), isNot(contains('lem-pain')));
    expect(await store.reviewEventCount(), 1);
  });

  test('a quiz attempt is stored once per attempt id', () async {
    final store = await memoryStore();
    final ok = await store.recordQuizAttempt(
      attemptId: 'q1', exerciseId: 'ex-02', response: 'suis', correct: true,
      at: t0, explanationVersion: 'demo', timezone: 'UTC',
    );
    final dup = await store.recordQuizAttempt(
      attemptId: 'q1', exerciseId: 'ex-02', response: 'suis', correct: true,
      at: t0, explanationVersion: 'demo', timezone: 'UTC',
    );
    expect(ok, isTrue);
    expect(dup, isFalse);
  });

  test('settings persist across reads', () async {
    final store = await memoryStore();
    expect(await store.getSetting('onboarded'), isNull);
    await store.setSetting('onboarded', 'true');
    expect(await store.getSetting('onboarded'), 'true');
  });

  test('mastery over persisted state reports introduced and due', () async {
    final store = await memoryStore();
    await store.introduce('x', t0);
    final all = await store.progressForAll();
    expect(all['x']!.introduced, isTrue);
    expect(summarise(all.values, t0).introduced, 1);
  });

  test('out-of-order reviews give the same FSRS state as in-order reviews', () async {
    final inOrder = await memoryStore();
    final outOfOrder = await memoryStore();
    final t1 = t0.add(const Duration(days: 1));
    await inOrder.introduce('x', t0);
    await inOrder.recordReview(eventId: 'a', itemId: 'x', rating: Rating.good, at: t0, timezone: 'UTC');
    await inOrder.recordReview(eventId: 'b', itemId: 'x', rating: Rating.easy, at: t1, timezone: 'UTC');
    await outOfOrder.introduce('x', t0);
    await outOfOrder.recordReview(eventId: 'b', itemId: 'x', rating: Rating.easy, at: t1, timezone: 'UTC');
    await outOfOrder.recordReview(eventId: 'a', itemId: 'x', rating: Rating.good, at: t0, timezone: 'UTC');
    final p1 = await inOrder.progressFor('x');
    final p2 = await outOfOrder.progressFor('x');
    expect(p2.dueAt, p1.dueAt);
    expect(p2.intervalDays, p1.intervalDays);
  });
}
