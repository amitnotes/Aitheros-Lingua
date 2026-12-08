import 'dart:io';

import 'package:flutter/material.dart';
import 'package:aitheros_lingua/app.dart';
import 'package:aitheros_lingua/app_service.dart';
import 'package:aitheros_lingua/core/audio.dart';
import 'package:aitheros_lingua/data/content_pack.dart';
import 'package:aitheros_lingua/data/learning_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Loads the bundled DEMO fixture from disk for tests (the app uses rootBundle).
ContentPack loadFixture() {
  final file = File('assets/fixtures/master_french_demo_pack.json');
  return ContentPack.fromJsonString(file.readAsStringSync());
}

/// In-memory sqflite (FFI) store so tests never touch platform paths.
Future<LearningStore> memoryStore() async {
  sqfliteFfiInit();
  // A fresh temp file per store: sqflite_ffi shares ':memory:' handles, so tests would leak rows.
  final dir = Directory.systemTemp.createTempSync('aitheros_test_');
  final db = await databaseFactoryFfi.openDatabase(
    '${dir.path}/test.db',
    options: OpenDatabaseOptions(
      version: LearningStore.schemaVersion,
      onCreate: (db, v) => LearningStore.createSchema(db, v),
    ),
  );
  return LearningStore(db);
}

/// Audio that always reports the device voice as unavailable (honest fallback path).
class UnavailableAudio implements FrenchAudio {
  @override
  Future<PlaybackResult> speak(String text, {required bool slow}) async => PlaybackResult.unavailable;

  @override
  Future<void> stop() async {}
}

Future<AppService> testService({DateTime? now, bool onboarded = true}) async {
  final store = await memoryStore();
  final t = now ?? DateTime.utc(2026, 12, 8, 9, 30);
  final service = AppService(
    pack: loadFixture(),
    store: store,
    audio: UnavailableAudio(),
    timezone: 'UTC',
    clock: () => t,
  );
  if (onboarded) {
    await service.completeOnboarding(goal: 'travel', level: 'A1', minutes: 10);
  }
  return service;
}

/// Wraps a screen the way the app does, so AppScope.of works.
Widget withService(AppService service, Widget child) {
  return AppScope(
    service: service,
    child: MaterialApp(home: child),
  );
}

/// Real sqflite I/O does not complete inside FakeAsync. Let real time pass in small steps
/// until no loading spinner remains (bounded, so a real hang still fails the test).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
  }
  await tester.pump();
}
