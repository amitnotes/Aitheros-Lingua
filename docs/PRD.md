# Aitheros Lingua — Master French | Product requirements v2.0

8 December 2026 • French-first implementation baseline • Source: Google Drive `PRD.md` (shared by owner)

## Product intent and evidence convention

DECISION (user-confirmed): Master French is the sole launch course, English is the instructional language, pure white and indigo are the brand colours, and pronunciation is a flagship capability. TARGET: 2,000 validated lemmas and 6,000 contextual sentences for A1–A2 launch; 10,000 lemmas and 30,000 sentences on the A1–C1 roadmap. These are editorial targets, not official CEFR word counts or demonstrated proficiency. HYPOTHESIS: Indian students and professionals will pay for practical French speaking confidence. No pilot, revenue or model-quality measurements are supplied. DEMO: prototype navigation and fixtures are not production AI, billing or pronunciation assessment.

Source baseline: Aitheros Lingua PRD and Spec v1.1. This v2.0 supersedes conflicting v1 requirements; original files remain intact.

## Personas and jobs to be done

| Persona | Job | Success signal |
|---|---|---|
| Student (18+) | Prepare for study abroad and basic social exchanges | Complete practical introductions and campus tasks |
| Working professional | Build conversational French for travel and work | Handle a meeting introduction and everyday requests |
| Traveller/relocating adult | Navigate cafés, transport, accommodation and services | Understand and respond to common prompts |
| Returning learner | Strengthen recall and speaking confidence | Complete due reviews and improve delayed assessment |

Discovery: 25–40 interviews, 10–15 usability sessions, 5 potential institutional buyers. Test one metro and two non-metro clusters. Adult-first; no children or claims of official qualification.

## Scope and requirement matrix

P0 = offline vertical slice; P1 = beta; P2 = commercial gate; P3 = growth.

| ID | Priority | Acceptance |
|---|---|---|
| FR-01 | P0 | Guest onboarding: goal, current level, 5/10/15 min daily routine; restart resumes |
| FR-02 | P0 | French only visible; course ID, locale and progress are independent of UI; no English course |
| FR-03 | P0 | Home shows due count, daily word and actual progress; no fabricated history |
| FR-04 | P0 | Search words, sentences, grammar by topic and level; accent-sensitive display, tolerant discovery |
| FR-05 | P0 | Detail shows lemma, gender/article, sense, meaning, IPA, examples and save |
| FR-06 | P0 | Reveal flashcard and rate Again/Hard/Good/Easy; one event per attempt |
| FR-07 | P0 | MCQ, cloze, matching and grammar items use approved answers and feedback |
| FR-08 | P0 | Wordbook save/remove/search and review without erasing learning history |
| FR-09 | P0 | Dashboard shows introduced, due, mastered and actual activity |
| FR-10 | P0 | Install validated sample pack; learn, quiz, review and save offline after restart |
| FR-11 | P0 | Play French word and sentence audio at normal/slow speed; honest fallback |
| FR-12 | P1 | Account sync and guest merge are idempotent with no silent loss |
| FR-13 | P1 | Mic consent, record, stop, replay, delete, optional online transcription |
| FR-14 | P1 | Coach uses curated context and typed model adapter; explicit demo/fallback |
| FR-15 | P1 | Opt-in reminders, local time and dismissible |
| FR-16 | P1 | Plans displayed with illustrative pricing, no live charge |
| FR-17 | P2 | Store-compliant billing, verified entitlement, restore and cancellation guidance |
| FR-18 | P3 | Levels B1–C1 and new courses only after launch gate |
| FR-19 | P0 | Grammar lessons, conjugation tables and examples linked to lemmas |
| FR-20 | P0 | Listening exercises with transcript reveal and objective feedback |
| FR-21 | P1 | Dedicated pronunciation coach: expected text, reference audio, playback, recording, retry |
| FR-22 | P1/P2 | Phoneme assessment behind flag; only live scores after expert calibration; commercial release gate |
| FR-23 | P1 | Sound lab: nasal vowels, /y/ vs /u/, French R, silent letters and liaison, minimal pairs |
| FR-24 | P1 | Scenario-based conversation with typed fallback, grammar feedback, no guaranteed fluency |
| FR-25 | P1 | Weak-sound history uses only reliable assessment events; suggest linked drills |
| FR-26 | P2 | All launch content licensed, educator-approved, versioned and auditable |

## Learning outcomes and curriculum

A1: greetings, introductions, numbers, time, food, family, transport, present-tense basics. A2: routine work and travel, social invitations, directions, shopping, everyday past/future constructions. B1: independent interaction and narration; B2: complex texts and professional communication; C1: nuanced register, idioms and detailed argument. Map each lesson to educator-approved can-do outcomes for listening, reading, spoken interaction, spoken production and writing; do not imply certification from completion.

## Learning rules

- Daily session: due review first (up to 10), then 3–5 new items, one contextual quiz, optional voice attempt, completion. If backlog exceeds limit, leave due items pending; no silent deletion.
- Daily goal measures completed learning activities; streak is consecutive local calendar days with at least one completed activity, not app opens. Timezone changes never backdate activity. Store UTC and captured timezone.
- Review scheduler: start with a deterministic versioned scheduler behind an interface (P0); implement FSRS with pinned library and parameter version in P1 after golden tests. For P0: Again = 10 min, Hard = 1 day, Good = 3 days, Easy = 7 days; consecutive Good/Easy may double the previous interval, capped at 90 days. No claim of FSRS until actually implemented. Store due_at, last_review_at, interval_days, state, rating, scheduler_version. Sort by due_at then stable ID. Reviews use an append-only event log.
- Mastered = distinct item with ≥3 successful reviews (Good/Easy), latest rating Good/Easy and scheduled interval ≥14 days. Report definition; not fluency. Introduced = first completed exposure; due = active introduced items due at current time. Reset only explicit.
- Quizzes: deterministic answer keys; Unicode NFC and trim whitespace; case folding for case-insensitive tasks; preserve accent distinctions when assessed. MCQ accepts option ID, not text. Save attempt ID, score and explanation version. No AI needed.
- French scenario example: “Je voudrais un café, s’il vous plaît.” Listen at normal/slower speed; repeat; optionally compare recognised transcript; display English meaning. No phoneme score from ASR.

## Commercial model and validation

Free core and capped coach trial; Plus ₹149/mo, AI Pro ₹299/mo illustrative; actual quotas and pricing subject to cost tests. P1 shows a demo plan screen without payment buttons that mislead; P2 uses store-approved purchase integration, server webhook verification, idempotent renewals, grace/revocation, restore and subscription management. Never trust a local premium flag. Review current Indian privacy/tax/store/legal requirements before release; this spec is not legal advice.

## Quality and outcome gates

| Area | Proposed test / release threshold |
|---|---|
| Accessibility | 320/360/430dp; large text, screen-reader labels, keyboard and contrast; no clipping |
| Offline | 30-item pack; airplane mode full session, restart, reconnection; zero duplicate review events |
| Sync | duplicate, out-of-order, clock skew, merge, interrupted requests, concurrent devices |
| Content | ≥95% expert-reviewed core accuracy sample; all published entries have provenance and review status |
| Speech | ≥90% successful voice-attempt completion in pilot; opt-out and denied permission tested |
| AI | ≥90% acceptable tutor responses on bilingual rubric; zero critical privacy/safety failures in test set |
| Performance | proposed p95 local screen render <500ms after app ready; API non-AI p95 <700ms in pilot; report device/network |
| Security | no cross-account reads; expired tokens and receipt replay rejected; dependency scan and deletion test |
| Learning | target ≥15 percentage-point gain on delayed matched assessment; report sample and limitations |
| Engagement | activation ≥60%, D7 ≥30%, D30 ≥15%; by learner cohort |

All thresholds are targets, not measured outcomes.

## Milestones and decision gates

| Milestone | Work and evidence |
|---|---|
| M0 | Discovery, licensing, educator rubric, provider benchmark plan, 30 French demo lemmas |
| M1 | French-only offline Flutter slice: onboarding, words/sentences, grammar, review, quiz, wordbook, mastery, audio |
| M2 | FastAPI, PostgreSQL, auth, signed content packs, sync, pinned FSRS with golden parity tests |
| M3 | Reviewed 300–500 lemma beta pack, grammar/listening and editor workflow |
| M4 | Voice recording/replay, Whisper adapter, pronunciation service benchmark, sound laboratory, tutor |
| M5 | Pilot 200–500 adult learners; usability, learning gain, retention, speech fairness and cost |
| M6 | Commercial launch only with 2,000 validated lemmas, 6,000 sentences, quality and privacy/billing gates |
| M7 | B1–B2 then C1; add future courses through configs only after demand and content validation |

Indicative 12-week first beta is a planning hypothesis dependent on staffing, content and speech validation; commercial dates not committed.
