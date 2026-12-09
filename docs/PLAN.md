# Aitheros Lingua — milestone implementation plan

Baseline: `docs/PRD.md`, `docs/TECHNICAL_SPEC.md`, `docs/FRENCH_KNOWLEDGE_SPEC.md`, `docs/DESIGN_SYSTEM.md`, `CLAUDE.md`. Stop at each milestone gate for owner review.

## Assumptions (reversible defaults)

- Flutter/Dart app with SQLite local store; no backend in M1.
- M1 uses only the French demo fixture (30 lemmas, 90 sentences, small grammar and sound drills), explicitly labelled DEMO. No licensed content is claimed.
- Scheduler is the deterministic P0 scheduler (Again 10 min, Hard 1 day, Good 3 days, Easy 7 days), behind an interface. FSRS is not claimed until implemented in M2.
- Audio: device TTS or no audio, labelled as such; no synthetic voice is presented as validated reference audio.
- AI coach, pronunciation assessment and billing are not built in M1; they appear as clearly labelled simulated or disabled features.
- Android build is attempted only if the Android SDK is available on the build machine.

## Blocking or open decisions for the owner

- Cloud provider and backend hosting (M2).
- Content licensing sign-off for any non-demo lemma source (M0/M3).
- Educator sign-off on fixture accuracy (M0).
- Push target: the repository `amitnotes/Aitheros-Lingua` is linked; M1 is committed to `main` only after owner review, or on a branch if preferred.

## Milestones

| Milestone | Scope | Evidence required to pass |
|---|---|---|
| M0 | Discovery, licensing, educator rubric, provider benchmark plan, 30 demo lemmas | Documents in `docs/`; fixture reviewed |
| M1 | French-only offline Flutter slice: onboarding, Learn (words, sentences, grammar, listening), flashcards, quizzes, wordbook, mastery, audio playback with honest fallback, local persistence, navigation | Unit, widget and integration tests passing; acceptance matrix (FR-01–11, FR-19–20); screenshots; limitations |
| M2 | FastAPI, PostgreSQL, auth, signed packs, sync, pinned FSRS with golden parity | Contract tests, sync and migration tests |
| M3 | Reviewed 300–500 lemma beta pack, grammar and listening workflow | Content QA sample report |
| M4 | Voice recording and replay, Whisper adapter, pronunciation benchmark, sound lab, tutor | Calibration report; flags off until gates pass |
| M5 | Pilot 200–500 adult learners | Usability, learning gain, retention, speech fairness and cost report |
| M6 | Commercial launch gate: 2,000 lemmas, 6,000 sentences, quality and privacy/billing gates | Gate review |
| M7 | B1–C1 content and courses via configs only after demand validation | Content validation |

## M2 status (backend, local; see ADR 0004)

- Built: FastAPI service in `services/api`, with courses, signed DEMO packs (Ed25519), idempotent review writes, FSRS scheduling (pinned fsrs 6.3.4), sync batches up to 100, error envelope, feature flags off.
- Tests: 25 pass on SQLite and 25 pass on PostgreSQL 16 locally.
- Not done: Azure provisioning (needs subscription, credentials and budget), JWKS token verification, Alembic migrations, Blob storage for packs, and client-side FSRS parity.

## AI, speech and pronunciation architecture (proposed; see ADR 0003)

- Model-agnostic design. Every AI, speech and pronunciation capability sits behind a typed interface in this repository (`TutorGateway`, `SpeechToText`, `ReferenceAudio`, `PronunciationAssessor`).
- Candidate models named by the owner: Gemma 4 E4B (primary tutor), Gemma 4 12B and Qwen 3.5 9B (upgrade or alternative), Qwen3-8B-FR (French-specialist candidate), Whisper Small or Large V3 Turbo (ASR), Azure French Neural TTS, Azure Pronunciation Assessment (subject to French support and validation), BGE-M3 (embeddings), PostgreSQL with pgvector, Ollama (local), vLLM (production), FastAPI orchestration, Langfuse (observability), FSRS (M2).
- Whisper is for transcription only. It never assigns pronunciation or phoneme scores.
- Benchmark plan: 200–500 French learning tasks before any production model choice. No benchmark result is claimed yet.
- M1: interfaces plus simulated adapters only. No model download, no provider call, no paid service.
- M2: FastAPI orchestration and FSRS. M4: Whisper adapter, pronunciation benchmark, tutor.

## M1 acceptance matrix (filled in during the build)

See `docs/M1_ACCEPTANCE.md` once M1 is built.
