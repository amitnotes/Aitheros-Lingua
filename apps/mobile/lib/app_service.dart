import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'dart:math';

import 'core/audio.dart';
import 'core/mastery.dart';
import 'core/text_normalise.dart';
import 'core/scheduler.dart';
import 'data/content_pack.dart';
import 'data/learning_store.dart';

/// Holds the demo pack, the local store and the clock, and is the only path from the UI
/// into learning writes. Screens call these methods; they never write SQL directly.
class AppService {
  AppService({
    required this.pack,
    required this.store,
    required this.audio,
    DateTime Function()? clock,
    this.timezone = 'UTC',
  }) : _clock = clock ?? DateTime.now;

  final ContentPack pack;
  final LearningStore store;
  final FrenchAudio audio;
  final String timezone;
  final DateTime Function() _clock;

  static const int dueReviewLimit = 10;
  static const int newItemsPerSession = 5;

  DateTime now() => _clock();

  static Future<AppService> open({
    required FrenchAudio audio,
    String timezone = 'UTC',
    DateTime Function()? clock,
  }) async {
    final json = await rootBundle.loadString('assets/fixtures/master_french_demo_pack.json');
    final pack = ContentPack.fromJsonString(json);
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'aitheros_lingua.db'),
      version: LearningStore.schemaVersion,
      onCreate: (db, v) => LearningStore.createSchema(db, v),
    );
    return AppService(pack: pack, store: LearningStore(db), audio: audio, timezone: timezone, clock: clock);
  }

  // Onboarding (FR-01). Restart resumes because the completed flag is stored.
  Future<bool> isOnboarded() async => (await store.getSetting('onboarded')) == 'true';

  Future<void> completeOnboarding({required String goal, required String level, required int minutes}) async {
    await store.setSetting('goal', goal);
    await store.setSetting('level', level);
    await store.setSetting('daily_minutes', minutes.toString());
    await store.setSetting('onboarded', 'true');
  }

  /// First exposure to an item. This introduces it for mastery and due counts.
  Future<void> learn(String itemId) => store.introduce(itemId, now());

  Future<void> rate(String itemId, Rating rating) async {
    await store.recordReview(
      eventId: newId(),
      itemId: itemId,
      rating: rating,
      at: now(),
      timezone: timezone,
    );
  }

  /// Returns whether the answer was correct and whether it was stored as new.
  Future<bool> checkExercise(Exercise exercise, String response) async {
    final correct = switch (exercise) {
      McqExercise e => response == e.correctOptionId,
      ClozeExercise e => normaliseAnswer(response, caseInsensitive: e.caseInsensitive) == normaliseAnswer(e.answer, caseInsensitive: e.caseInsensitive),
    };
    await store.recordQuizAttempt(
      attemptId: newId(),
      exerciseId: exercise.id,
      response: response,
      correct: correct,
      at: now(),
      explanationVersion: pack.version,
      timezone: timezone,
    );
    return correct;
  }

  Future<void> setSaved(String itemId, bool saved) => store.setSaved(itemId, saved, now());

  /// Due review first (up to the limit), then new items to learn this session.
  Future<List<String>> dueQueue() => store.dueItemIds(now(), limit: dueReviewLimit);

  Future<List<String>> newItemQueue() async {
    final progress = await store.progressForAll();
    final out = <String>[];
    for (final id in pack.itemIds) {
      if (!progress.containsKey(id)) {
        out.add(id);
        if (out.length >= newItemsPerSession) break;
      }
    }
    return out;
  }

  Future<MasterySummary> mastery() async {
    final progress = await store.progressForAll();
    return summarise(progress.values, now());
  }

  Future<int> completedToday() => store.activityCountOn(_localDate(now()));

  Future<int> streakDays() async {
    final dates = await store.activeLocalDates();
    var day = now().toLocal();
    var streak = 0;
    while (dates.contains(_localDate(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static String _localDate(DateTime at) {
    final l = at.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }
}

/// Local, unique-enough event id. Client ids only need to be unique per device.
String newId() {
  final r = Random.secure();
  return List.generate(4, (_) => r.nextInt(1 << 32).toRadixString(16).padLeft(8, '0')).join('-');
}

/// Lets the UI pick the word of the day deterministically.
String wordOfDay(ContentPack pack, DateTime at) {
  final ids = pack.lemmas.map((l) => l.id).toList();
  final dayIndex = DateTime.utc(at.year, at.month, at.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return ids[dayIndex % ids.length];
}

/// Used in tests to build an in-memory store without touching platform paths.
Future<Database> openInMemory(DatabaseFactory factory) => factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: LearningStore.schemaVersion,
        onCreate: (db, v) => LearningStore.createSchema(db, v),
      ),
    );
