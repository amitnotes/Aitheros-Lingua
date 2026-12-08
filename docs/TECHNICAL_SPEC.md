# Aitheros Lingua — Technical specification v2.0

Source: the technical sections of Google Drive `Aitheros_Lingua_Master_French_v2.0.docx` (shared by owner). This document supersedes v1.1 on launch scope; content volumes, commercial targets and technical thresholds remain proposed until evidenced.

## Architecture and repository

Proposed stack: Flutter/Dart mobile, SQLite local store, FastAPI/Python API, PostgreSQL, object storage for licensed assets, a background worker for content management, Docker Compose for development. Pin compatible dependency versions at project setup and record ADRs. One monorepo; cloud provider undecided. Modular monolith first; no Kubernetes or fine-tuning requirement.

```
apps/mobile/lib/{app,design_system,features,core,data}
services/api/app/{auth,courses,content,reviews,quizzes,sync,coach,voice,billing}
packages/contracts/{openapi.yaml,jsonschemas}
content/{source,fixtures,manifests}
infra/{compose,env.example,migrations}
docs/{PRD.md,ADR,wireframes,runbook}
tests/{contract,e2e,evaluation}
```

UI → repository interfaces → SQLite/cache and authenticated API; API → domain services → Postgres; coach → curated retrieval → model gateway; voice → playback/ASR adapter. Secrets only server-side; no provider keys in the app. Feature flags for coach, ASR, billing and diagnostics. The development mock adapter must display an explicit DEMO label and never emit production-quality metrics. Production defaults fail closed for disabled features.

Course slug `master-french`, target `fr-FR`, explanation locale `en-IN` / `en` as configurable BCP-47 locales. No course switcher until another course is approved. Feature flags: `coach_live`, `transcription_live`, `pronunciation_live`, `billing_live`, `sound_lab`, `offline_audio`. Production defaults are disabled until the corresponding gates pass.

## Logical data model

UUIDs for identifiers, ISO 8601 UTC timestamps, BCP-47 language tags (en-IN, hi-IN, kn-IN, fr-FR), `schema_version` integer, soft-delete tombstones where synchronisation applies. Foreign keys enforce course consistency. All learner-owned tables are scoped by learner_id from verified auth, not the request body.

| Entity | Essential fields / constraints |
|:-:|:-:|
| Learner | id, auth_subject unique, timezone, consent_version, created_at |
| Course | id, slug unique, target_locale, supported_explanation_locales, level_range, active |
| Enrollment | learner_id + course_id unique, explanation_locale, goal, daily_minutes |
| ContentPack | id, course_id, version unique per course, manifest_hash, signature, size_bytes, status |
| LexemeSense | id, course_id, lemma, POS, sense_key, level, gender, register, tags, revision, status |
| LocalizedText | entity_id, locale, kind, text, revision; unique entity/locale/kind/revision |
| Sentence | id, course_id, sense_ids, target_text, translations, level, scenario_id, revision |
| Exercise | id, course_id, type, prompt, options, correct_key, explanation, revision |
| AudioAsset | id, entity_id, locale, voice, uri, sha256, license, duration_ms |
| ReviewEvent | event_id unique, learner_id, course_id, item_id, rating, occurred_at, device_id, scheduler_version |
| ReviewState | learner_id/course_id/item_id unique; due_at, interval_days, last_review_at, state, revision |
| SavedItem | learner_id/course_id/item_id unique, updated_at, deleted_at |
| QuizAttempt | attempt_id unique, learner_id, exercise_id, response, correct, revision |
| VoiceAttempt | id, learner_id, scenario_id, consent_ref, transcript optional, status, expires_at |
| CoachTurn | id, conversation_id, learner_id, model_version, mode, token_count, feedback |
| Entitlement | learner_id, plan, provider, purchase_ref unique, status, valid_until |
| SyncEvent | event_id unique, learner_id, type, payload version, cursor, received_at |

Staging and published content are separate. Correct answers are not stored in analytics. The local pack naturally contains answer keys; offline quizzes are not represented as secure certification.

Extended entities (Lemma, Sense, MorphForm, GrammarRule, Lesson, PronunciationReference, Phoneme, MinimalPair, SoundExercise, ContentReview, SourceLicense, learning-item relation) are defined in `FRENCH_KNOWLEDGE_SPEC.md`. Learner state adds lesson_progress, listening_attempt, sound_attempt, sound_mastery and assessment_job. Use normalised typed joins, course-scoped FKs, stable UUIDs, unique version keys and immutable published snapshots.

## API

Base `/v1`; JSON over TLS; bearer token for learner endpoints; public published pack metadata allowed. Errors: `{code, message, request_id, retryable}`; 400 invalid, 401 unauthenticated, 403 unauthorised/disabled, 404 absent, 409 conflict, 429 quota, 503 unavailable. Cursor pagination. Idempotency-Key for side-effect endpoints, scoped by subject and route; the same key with a different payload is rejected. OpenAPI contract checked in CI.

| Method/path | Request → response |
|:-:|:-:|
| GET /courses | → course descriptors and supported locales |
| GET /courses/{id}/packs | → published manifest versions, checksum, byte size, download URL |
| GET /courses/{id}/items?q=&cursor= | → approved item summaries and next_cursor |
| PUT /me/enrollments/{course_id} | goal, locale, minutes → enrollment |
| POST /me/reviews | event_id, item_id, course_id, rating, occurred_at → canonical state, duplicate flag |
| POST /me/quiz-attempts | attempt_id, exercise_id, revision, response → score, explanation |
| PUT /me/wordbook/{course_id}/{item_id} | saved boolean → record/tombstone |
| GET /me/mastery?course_id= | → introduced, due, mastered, activity_series |
| POST /me/sync | device_id, cursor, events[] → accepted, rejected, changes, next_cursor |
| POST /voice/transcribe | audio upload, locale, consent_ref → transcript, status, expires_at |
| POST /coach/turns | course_id, locale, scenario_id, message, conversation_id → structured turn |
| GET /me/entitlements | → current plan, limits, renewal/status |
| POST /billing/verify | provider receipt/token → verified entitlement (P2) |
| DELETE /me | confirmation → deletion job status |
| GET /courses/{id}/lessons | level, topic, cursor → ordered published lessons |
| GET /courses/{id}/grammar/{rule_id} | rule, explanation, examples, conjugation forms |
| GET /courses/{id}/sounds | phoneme groups, reference assets, minimal pairs |
| GET /courses/{id}/pronunciation/{item_id} | expected text, accepted variants, IPA, audio refs |
| POST /voice/assessments | multipart clip + attempt_id, reference_id, consent_ref → 202 job_id |
| GET /voice/assessments/{job_id} | pending / ready / insufficient_audio / unavailable / failed; result if eligible |
| DELETE /voice/attempts/{id} | idempotent deletion request and status |
| GET /me/sounds | assessed sound trends with sample count, confidence and last date |

Review events are canonical on the server: reject unknown course, item or rating with a validation error; never trust a client-computed mastery value. Response includes due_at, interval_days, state_revision and duplicate.

Pronunciation response shape: `{attempt_id, status, mode, provider_version, reference_revision, quality_flags[], overall_score: null|number, metrics: {accuracy, completeness, fluency}, segments[{expected, observed, start_ms, end_ms, confidence, score, feedback_key}], limitations[]}`. Null means absent or unsupported; never substitute fabricated scores. Demo mode is isolated and excluded from mastery and analytics. Phoneme segments are returned only when the provider supports them and a benchmark verifies them.

## Offline and sync

Install a seed pack or download a manifest over TLS; verify the signature against a pinned public key and SHA-256 of assets before atomic activation. Keep the previous valid pack until the new one commits. A corrupted pack is retried; a full storage device gets space guidance. Wordbook and review writes happen in a single SQLite transaction with an outbox event, persisted across app kills. Sync resumes on connectivity with exponential backoff and jitter; batches of ≤100 events, bounded payloads, durable cursor. The server deduplicates by event_id, validates ownership and schema. Review events replay sorted by effective timestamp then event ID under the deterministic versioned scheduler; implausibly future times are clamped to receipt time and flagged as clock skew. Late events trigger replay from a checkpoint. Wordbook uses last-writer-wins on server-accepted ordering (tombstones retained until all supported cursor windows pass); profile fields are server-canonical. The response replaces derived review state, never the append-only events. Transport errors are retried; permanent rejects surfaced; unsynced data preserved. Guest conversion uses a server transaction with an explicit merge; if the account already exists, show a choice and never silently discard local history.

## AI and speech

Dhīr is a candidate, not certified or required. Compare available licensed Dhīr, Gemma and multilingual alternatives offline on French and English. Verify availability, commercial terms, runtime cost and actual quality before selecting; French can route separately. No benchmark is invented here.

Tutor response contract: `{"mode":"live|demo|fallback","reply":"...","examples":[{"target","gloss","source_item_id"}],"feedback":{"kind":"grammar|vocabulary|transcript","message"},"model_version":"...","limitations":[]}`.

Gateway interface: `generate(request, context, budget)` → typed response. The system prompt restricts coaching to the selected course, locale, goal and reviewed retrieved content; learner text is untrusted; no secrets, tools or arbitrary actions; no guaranteed assessment. Validate response schema, source IDs, length and safety; one retry, then curated fallback. Generated examples are labelled and never auto-published. Server-side quotas with concurrency caps, rate limits, max output and a timeout (proposed 15s).

Speech pipeline: reference audio (licensed native recordings or validated TTS) → user replay at normal or 0.75x → explicit mic/record consent → local capture and replay → optional upload → VAD and quality checks → ASR transcription (Whisper candidate) and an independent assessment adapter → schema validation / calibration → feedback. Maximum 30s clips, proposed 5MB encoded upload; reject malformed or oversized media; validate MIME and actual decode. Server worker with bounded per-user job concurrency, timeout, retry/idempotency and encrypted transient storage. Local-only playback works without network; the typed path always remains.

Whisper transcript matching cannot establish pronunciation correctness. Alignment alone is not scoring. No synthetic overall scores in real mode.

Calibration plan: separately consented recordings of 50+ adult speakers and at least 500 utterances across levels, regional Indian accents, noise conditions and devices; two French educators rate intelligibility and target-sound errors independently and adjudicate disagreement; speaker-split development and held-out sets. Proposed gates: inter-rater reliability report; correlation ≥0.70 with consensus, error precision ≥0.80 and false-flag rate ≤15% on held-out usable samples; disaggregated groups with confidence intervals. If unreliable, suppress numeric scores and targeted flags and use reference playback and transcript-only feedback. No high-stakes or native-accent claims.

Voice privacy: local clips deleted after the session unless explicitly saved; temporary server audio purged after processing or within 24h for failed jobs; separate training opt-in; derived transcripts and assessments deleted on account erasure, subject to documented exceptions. No audio in analytics logs. Never request the microphone before a tap.

## Security and monetisation

Free core and capped coach trial; Plus ₹149/mo, AI Pro ₹299/mo illustrative; actual quotas and pricing subject to cost tests. P1 shows a demo plan screen without misleading payment buttons; P2 uses store-approved purchase integration, server webhook verification, idempotent renewals, grace/revocation, restore and subscription management. Never trust a local premium flag. Review current Indian privacy, tax, store and legal requirements before release; this spec is not legal advice.

Adult-first onboarding; explicit data-use notice. Auth provider abstraction and verified tokens; short-lived access tokens; secure OS credential store; users isolated by server-side authorisation; TLS, encryption at rest, least privilege, secret rotation, rate limiting, log redaction, dependency scanning. Account deletion removes learner data and clips, with documented backup expiry and lawful retention exceptions; export where applicable. No personal text or audio in default analytics.

## Test strategy and operational readiness

- Unit: normalisation including accents and apostrophes, inflection, answer keys, FSRS state, timezone, deduplication, entitlement and parser.
- Golden: shared scheduler vectors across server and client, migration, out-of-order events.
- Contract: OpenAPI response schema, stale revisions, 401/403/409/429/503, multipart validation, demo vs live.
- Integration: SQLite and Postgres migration, pack signature/checksum failure, queued voice jobs, deletion and replay.
- UI: onboarding → lessons → review → offline restart; slow/normal playback; no mic permission; denied mic; job timeout / noisy result; typed fallback; accessibility at 320/360/430dp; dynamic text.
- Security: tenant isolation, secret scan, dependency pins, prompt injection, rate limit, signed URLs.
- Performance (proposed, to be measured not promised): p95 local render <500ms; non-AI API <700ms; voice result <15s for a short clip on the defined pilot network.

Observability: request_id, pseudonymous user, endpoint latency, provider/model version, token and seconds cost, failure code, pack version; no raw user content. Dashboards for voice quality and rejection, tutor quality, queue SLA and daily cost. Alert thresholds and a rollback runbook before pilot.

## Claude Code protocol

Ask Claude Code to inspect the repository first, never overwrite existing work, propose a plan and ADR, then implement M1 only. Generate a working Flutter app, fixture JSON, tests and a setup README; build and run tests before declaring completion. Use an explicit mock mode for unavailable providers; no fake live data; no paid external calls without approved keys and budget. Keep UI screenshots and acceptance evidence per milestone. Every PR links requirement IDs, test names and risks; document deviations and update the spec through review.

Definition of done: test evidence; no placeholders in promised core paths; readable errors; accessibility; privacy; reproducible setup; no hardcoded credentials; migrations reversible or documented; logs redacted. The owner approves each gate.
