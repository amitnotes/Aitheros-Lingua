# Aitheros Lingua

French-first mobile language app. Master French is the sole launch course.

## Repository layout

- `CLAUDE.md`: project instructions for AI-assisted work.
- `docs/PRD.md`, `docs/TECHNICAL_SPEC.md`, `docs/FRENCH_KNOWLEDGE_SPEC.md`, `docs/DESIGN_SYSTEM.md`: specifications (v2.0), from the owner's shared Drive folder.
- `docs/PLAN.md`: milestone plan and gates. `docs/adr/`: architecture decision records.
- `apps/mobile/`: Flutter app (M1, in progress; not yet built).

## Status

M1 (French offline slice, DEMO) is built and tested on the build host. See `docs/M1_ACCEPTANCE.md` for the matrix and limitations. Not verified: Android build, device run, screenshots.

## Run and test (M1)

From `apps/mobile`, with Flutter 3.50.x on the PATH:

```
flutter pub get
flutter analyze
flutter test test/app_service_test.dart test/core test/data test/widget/learn_widget_test.dart test/widget/shell_widget_test.dart
flutter run            # needs a connected Android device or emulator
```

The DEMO fixture is `apps/mobile/assets/fixtures/master_french_demo_pack.json`.

## Honesty labels

- DEMO: fixtures and prototype content, not validated learning content.
- Simulated: AI coach, pronunciation assessment and billing are not live in M1.
