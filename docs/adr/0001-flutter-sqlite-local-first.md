# ADR 0001: Flutter with SQLite for the offline-first M1 slice

Status: accepted (proposed by Claude, pending owner review at the M1 gate)

Context: the PRD requires a French-only offline slice (FR-10) with local persistence, audio, and a review scheduler, and a mobile-first target. The technical spec proposes Flutter/Dart with SQLite.

Decision: build the mobile app in Flutter/Dart with SQLite for local persistence. Keep the scheduler behind an interface, starting with the deterministic P0 scheduler. Defer FSRS to M2 with golden tests.

Consequences: no backend is needed for M1. The Android build needs the Android SDK, which may not be available on every build machine; the build is then marked as not verified rather than claimed.
