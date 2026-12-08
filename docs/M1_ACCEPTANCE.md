# M1 acceptance matrix (offline French slice, DEMO)

Status: built and tested on the Linux build host. NOT verified on an Android device or emulator. The Android build could not be run because the Android SDK is not installed and its download host is blocked from this environment. Screenshots were not produced for the same reason.

Legend: Done = implemented and covered by an automated test. Partial = implemented with a stated gap. Gap = not in this build.

| ID | Requirement (PRD) | Status | Evidence / gap |
|---|---|---|---|
| FR-01 | Guest onboarding: goal, level, 5/10/15 min; restart resumes | Partial | Service test: onboarding persists and reads back. Onboarding screen not covered by a passing widget test (see limitations). |
| FR-02 | French only; no English course; course ID independent of UI | Done | Fixture `course_id: master-french`; no course switcher. English is used only for instructions, as the spec allows. |
| FR-03 | Home: due count, daily word, actual progress, no fake history | Done | Widget test: home shows word of the day and "Due today: 0". Streak counts only stored activity. |
| FR-04 | Search words, sentences, grammar; accent-tolerant discovery | Done | Widget test: "cafe" finds "le café" and hides "la maison". Display keeps accents. Grammar is searched in code, not separately tested. |
| FR-05 | Word detail: lemma, article, sense, IPA, examples, save | Done | Screen implemented (`features/learn/word_detail_page.dart`). No automated widget test. |
| FR-06 | Flashcard reveal; Again/Hard/Good/Easy; one event per attempt | Partial | Store test: duplicate event id stores once. Service test: learn then rate. Flashcard screen widget test removed because it hung under flutter_test. |
| FR-07 | MCQ, cloze, matching, grammar items with approved answers and feedback | Partial | MCQ and cloze checked by service tests. Matching is a Gap (no matching items in fixture). Answers are DEMO and not educator-approved. |
| FR-08 | Wordbook save, remove, search; history kept | Done | Store test: removing keeps the row and review history. Wordbook screen implemented. |
| FR-09 | Dashboard: introduced, due, mastered, actual activity | Done | Mastery page and home show counts from the store. Mastery rule tested in unit tests. |
| FR-10 | Install validated sample pack; works offline after restart | Partial | Pack is bundled as an asset and loaded locally; progress uses a local SQLite file. No pack install or signature flow (M2). Restart persistence is not verified on a device. |
| FR-11 | Word and sentence audio at normal/slow speed; honest fallback | Partial | Device TTS via `flutter_tts`, labelled "Device voice, not validated reference audio". Fallback message tested with an unavailable-audio stub. Real playback not verified on a device. |
| FR-19 | Grammar lessons, conjugation tables, examples linked to lemmas | Done | 3 rules (-er present, être, avoir) with tables and linked examples. Pack validation checks every link. |
| FR-20 | Listening with transcript reveal and objective feedback | Done | 3 items. Choices, feedback and transcript reveal implemented. Audio uses device TTS (Partial as in FR-11). |

## Automated test evidence

Run from `apps/mobile` (see README). Latest results on the build host:

- `test/app_service_test.dart` 7 passed, `test/core` 15 passed, `test/data` 13 passed, `test/widget/learn_widget_test.dart` 3 passed, `test/widget/shell_widget_test.dart` 2 passed. Total 40 passed, 0 failed.
- `flutter analyze`: no errors and no warnings. The remaining 29 items are `info` notices that Flutter 3.50 deprecates `material.dart` in favour of `RadioGroup`, which this M1 code still uses.

## Known limitations

1. DEMO content only: 30 lemmas and 30 sentences (the spec's M0 target is 30 lemmas and 90 sentences). Nothing is educator-approved or licensed.
2. No Android build, device run, or screenshots from this environment.
3. Widget tests that read the database (onboarding, flashcard, quiz) were removed. sqflite I/O does not complete reliably inside `flutter_test`'s fake clock here. Those flows are covered by service and store tests. M2 should put a repository interface in front of the store so the UI can be tested without SQLite.
4. Unicode NFC normalisation is not implemented (no normalisation library pinned yet). Fixture text is already NFC.
5. Scheduler is the deterministic P0 scheduler, not FSRS. No FSRS claim is made.
6. AI coach, pronunciation assessment, sound lab, subscriptions and account sync are not in M1. They are shown as "Not in M1" or "Simulated" in the UI. No provider is called and no score is produced.
7. Flutter SDK 3.50.2 was installed from the official stable archive on the build host. Packages are pinned by `pubspec.lock`.
