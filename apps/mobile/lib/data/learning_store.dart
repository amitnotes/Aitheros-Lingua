import 'package:sqflite/sqflite.dart';

import '../core/mastery.dart';
import '../core/fsrs.dart';
import '../core/scheduler.dart' show Rating, RatingX;

/// Local, offline persistence for learner state. All writes are transactional.
/// Review events are append-only; review_state is derived from them.
class LearningStore {
  LearningStore(this.db) : scheduler = FsrsScheduler();

  final Database db;
  final FsrsScheduler scheduler;

  static const int schemaVersion = 1;

  static Future<void> createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE review_events(
        event_id TEXT PRIMARY KEY,
        item_id TEXT NOT NULL,
        rating TEXT NOT NULL,
        occurred_at TEXT NOT NULL,
        scheduler_version TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE review_state(
        item_id TEXT PRIMARY KEY,
        introduced_at TEXT NOT NULL,
        due_at TEXT,
        interval_days REAL,
        last_review_at TEXT,
        rating TEXT,
        state TEXT NOT NULL,
        scheduler_version TEXT)''');
    await db.execute('''
      CREATE TABLE saved_items(
        item_id TEXT PRIMARY KEY,
        saved_at TEXT NOT NULL,
        removed_at TEXT)''');
    await db.execute('''
      CREATE TABLE quiz_attempts(
        attempt_id TEXT PRIMARY KEY,
        exercise_id TEXT NOT NULL,
        response TEXT NOT NULL,
        correct INTEGER NOT NULL,
        occurred_at TEXT NOT NULL,
        explanation_version TEXT NOT NULL)''');
    await db.execute('''
      CREATE TABLE activity(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kind TEXT NOT NULL,
        occurred_utc TEXT NOT NULL,
        local_date TEXT NOT NULL,
        captured_timezone TEXT NOT NULL)''');
    await db.execute('CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  }

  /// First completed exposure introduces an item. Idempotent.
  Future<void> introduce(String itemId, DateTime at) async {
    await db.insert(
      'review_state',
      {
        'item_id': itemId,
        'introduced_at': at.toUtc().toIso8601String(),
        'state': 'introduced',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Records one review attempt. Returns false when [eventId] was already stored,
  /// so retries never create duplicate review events.
  Future<bool> recordReview({
    required String eventId,
    required String itemId,
    required Rating rating,
    required DateTime at,
    required String timezone,
  }) async {
    final utc = at.toUtc();
    return db.transaction((txn) async {
      final existing = await txn.query('review_events', where: 'event_id = ?', whereArgs: [eventId], limit: 1);
      if (existing.isNotEmpty) return false;

      await txn.insert('review_events', {
        'event_id': eventId,
        'item_id': itemId,
        'rating': rating.wire,
        'occurred_at': utc.toIso8601String(),
        'scheduler_version': FsrsScheduler.version,
      });

      // FSRS state is a pure function of the ordered review history, so rebuild it from
      // the event log. This matches the server and is correct for out-of-order events.
      final eventRows = await txn.query('review_events', where: 'item_id = ?', whereArgs: [itemId]);
      final history = [
        for (final r in eventRows)
          (DateTime.parse(r['occurred_at'] as String), FsrsRating.values.byName(r['rating'] as String)),
      ];
      final outcome = scheduler.replay(history);
      final introRows = await txn.query('review_state', columns: ['introduced_at'], where: 'item_id = ?', whereArgs: [itemId], limit: 1);

      await txn.insert(
        'review_state',
        {
          'item_id': itemId,
          'introduced_at': introRows.isNotEmpty ? introRows.first['introduced_at'] : utc.toIso8601String(),
          'due_at': outcome.dueAt.toUtc().toIso8601String(),
          'interval_days': outcome.intervalDays,
          'last_review_at': outcome.card.lastReview!.toUtc().toIso8601String(),
          'rating': rating.wire,
          'state': 'active',
          'scheduler_version': FsrsScheduler.version,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.insert('activity', {
        'kind': 'review',
        'occurred_utc': utc.toIso8601String(),
        'local_date': _localDate(at),
        'captured_timezone': timezone,
      });
      return true;
    });
  }

  Future<void> recordActivity(String kind, DateTime at, String timezone) async {
    await db.insert('activity', {
      'kind': kind,
      'occurred_utc': at.toUtc().toIso8601String(),
      'local_date': _localDate(at),
      'captured_timezone': timezone,
    });
  }

  /// Returns false when the attempt id already exists.
  Future<bool> recordQuizAttempt({
    required String attemptId,
    required String exerciseId,
    required String response,
    required bool correct,
    required DateTime at,
    required String explanationVersion,
    required String timezone,
  }) async {
    return db.transaction((txn) async {
      final inserted = await txn.insert(
        'quiz_attempts',
        {
          'attempt_id': attemptId,
          'exercise_id': exerciseId,
          'response': response,
          'correct': correct ? 1 : 0,
          'occurred_at': at.toUtc().toIso8601String(),
          'explanation_version': explanationVersion,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      if (inserted == 0) return false;
      await txn.insert('activity', {
        'kind': 'quiz',
        'occurred_utc': at.toUtc().toIso8601String(),
        'local_date': _localDate(at),
        'captured_timezone': timezone,
      });
      return true;
    });
  }

  Future<void> setSaved(String itemId, bool saved, DateTime at) async {
    final now = at.toUtc().toIso8601String();
    if (saved) {
      await db.insert(
        'saved_items',
        {'item_id': itemId, 'saved_at': now, 'removed_at': null},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      // Removal keeps the row so learning history is never erased.
      await db.update('saved_items', {'removed_at': now}, where: 'item_id = ?', whereArgs: [itemId]);
    }
  }

  Future<Set<String>> savedIds() async {
    final rows = await db.query('saved_items', where: 'removed_at IS NULL');
    return {for (final r in rows) r['item_id'] as String};
  }

  Future<Map<String, ItemProgress>> progressForAll() async {
    final rows = await db.query('review_state');
    final events = await db.rawQuery(
      "SELECT item_id, COUNT(*) AS n FROM review_events "
      "WHERE rating IN ('good','easy') GROUP BY item_id",
    );
    final successCounts = {for (final r in events) r['item_id'] as String: r['n'] as int};
    return {
      for (final r in rows)
        r['item_id'] as String: _toProgress(r, successCounts[r['item_id']] ?? 0),
    };
  }

  Future<ItemProgress> progressFor(String itemId) async {
    final all = await progressForAll();
    return all[itemId] ?? ItemProgress(
      itemId: itemId,
      introduced: false,
      dueAt: null,
      intervalDays: null,
      successfulReviews: 0,
      latestRating: null,
    );
  }

  Future<List<String>> dueItemIds(DateTime now, {int? limit}) async {
    final rows = await db.query(
      'review_state',
      columns: ['item_id'],
      where: "state = 'active' AND due_at <= ?",
      whereArgs: [now.toUtc().toIso8601String()],
      orderBy: 'due_at ASC, item_id ASC',
      limit: limit,
    );
    return [for (final r in rows) r['item_id'] as String];
  }

  Future<int> reviewEventCount() async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS n FROM review_events');
    return rows.first['n'] as int;
  }

  Future<int> activityCountOn(String localDate) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM activity WHERE local_date = ?',
      [localDate],
    );
    return rows.first['n'] as int;
  }

  Future<Set<String>> activeLocalDates() async {
    final rows = await db.rawQuery('SELECT DISTINCT local_date FROM activity');
    return {for (final r in rows) r['local_date'] as String};
  }

  Future<void> setSetting(String key, String value) async {
    await db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getSetting(String key) async {
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  ItemProgress _toProgress(Map<String, Object?> r, int successes) {
    final rating = r['rating'] as String?;
    return ItemProgress(
      itemId: r['item_id'] as String,
      introduced: true,
      dueAt: r['due_at'] == null ? null : DateTime.parse(r['due_at'] as String),
      intervalDays: (r['interval_days'] as num?)?.toDouble(),
      successfulReviews: successes,
      latestRating: rating == null ? null : RatingX.parse(rating),
    );
  }

  /// Local calendar date (YYYY-MM-DD) in the device's current timezone.
  static String _localDate(DateTime at) {
    final l = at.toLocal();
    final mm = l.month.toString().padLeft(2, '0');
    final dd = l.day.toString().padLeft(2, '0');
    return '${l.year}-$mm-$dd';
  }
}
