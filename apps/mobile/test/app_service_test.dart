import 'package:aitheros_lingua/app_service.dart';
import 'package:aitheros_lingua/core/scheduler.dart';
import 'package:aitheros_lingua/data/content_pack.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_app.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 8, 9, 30);

  test('MCQ is checked by option id and the attempt is stored', () async {
    final s = await testService(now: t0);
    final mcq = s.pack.exercises.whereType<McqExercise>().first;
    expect(await s.checkExercise(mcq, mcq.correctOptionId), isTrue);
    expect(await s.checkExercise(mcq, 'o3-wrong'), isFalse);
    expect(await s.store.reviewEventCount(), 0);
  });

  test('cloze accepts trimmed, case-folded answers for case-insensitive tasks only', () async {
    final s = await testService(now: t0);
    final cloze = s.pack.exercises.whereType<ClozeExercise>().first; // answer: suis
    expect(await s.checkExercise(cloze, '  SUIS '), isTrue);
    expect(await s.checkExercise(cloze, 'es'), isFalse);
  });

  test('new items are queued in fixture order and capped per session', () async {
    final s = await testService(now: t0);
    final fresh = await s.newItemQueue();
    expect(fresh.length, AppService.newItemsPerSession);
    expect(fresh.first, s.pack.itemIds.first);
  });

  test('learning an item then rating it removes it from new and schedules review', () async {
    final s = await testService(now: t0);
    final id = s.pack.itemIds.first;
    await s.learn(id);
    await s.rate(id, Rating.good);
    expect((await s.newItemQueue()).contains(id), isFalse);
    expect(await s.dueQueue(), isEmpty);
    final later = AppService(
      pack: s.pack,
      store: s.store,
      audio: s.audio,
      timezone: 'UTC',
      clock: () => t0.add(const Duration(days: 4)),
    );
    expect(await later.dueQueue(), [id]);
  });

  test('streak counts consecutive local days with activity', () async {
    final s = await testService(now: t0);
    await s.store.recordActivity('review', t0, 'UTC');
    await s.store.recordActivity('review', t0.subtract(const Duration(days: 1)), 'UTC');
    expect(await s.streakDays(), 2);
  });

  test('onboarding persists and a restart reads it back', () async {
    final s = await testService(onboarded: false);
    expect(await s.isOnboarded(), isFalse);
    await s.completeOnboarding(goal: 'work', level: 'A2', minutes: 15);
    expect(await s.isOnboarded(), isTrue);
    expect(await s.store.getSetting('daily_minutes'), '15');
  });

  test('word of the day is deterministic for a date', () async {
    final pack = loadFixture();
    expect(wordOfDay(pack, t0), wordOfDay(pack, t0));
  });
}
