# Aitheros Lingua: AI model strategy and architecture

Status: proposed, pending owner review. Every model, provider and service named here is a candidate to evaluate, not a final production choice. No model is selected, downloaded or called by this document. Related: `docs/adr/0003-model-agnostic-ai-and-speech-architecture.md` (interfaces), `docs/PLAN.md` (milestones), `docs/TECHNICAL_SPEC.md` (AI and speech section).

## 1. Scope

- Launch scope is French only, CEFR A1 to A2, with Master French as the sole course (`CLAUDE.md`).
- Roadmap: C1 and other languages come later, through configuration and content, after demand is validated (PLAN M6 to M7). No other course is in scope.
- Explanation languages: the default is French and English. Hindi and Kannada will be added later, by owner decision. They are explanation settings for French learners, not separate courses.

## 2. Principles

1. Model-agnostic. The app and feature code never import a model or vendor SDK. Providers sit behind typed interfaces.
2. Configuration, not code. Model, provider, routing and fallback are set in server configuration and can change without an app release.
3. Curated knowledge first. The validated French knowledge base is the source of truth. Retrieval grounds AI answers in it.
4. Deterministic where possible. Vocabulary, flashcards, spaced repetition (FSRS) and standard lessons do not use an LLM.
5. LLMs never decide mastery or progression. They can explain and recommend, not score or advance a learner.
6. Accuracy before automation. Model output is never published as core content without human review.
7. Honest labels. Each AI, speech or assessment output carries its mode: `live`, `demo`, `simulated`, `fallback` or `transcript-only`. No production score is synthesised.
8. Speech is a dedicated service. Transcription alone is never a pronunciation measure.
9. Privacy and cost. Keys live on the server only. Learner text is untrusted input. Paid calls need an approved budget.

## 3. Capabilities and the layer that owns each

| Capability | Owner layer | AI model used? |
|---|---|---|
| Vocabulary, flashcards, FSRS review, mastery scores | Deterministic domain services | No |
| Standard lessons, grammar tables, conjugation drills | Curated content and rules | No |
| Grammar explanation, sentence correction | Tutor gateway, grounded in curated content | Yes (candidate) |
| Contextual examples, conversational practice | Tutor gateway with retrieval | Yes (candidate) |
| Quiz and exercise drafting | Offline drafting, then human review | Yes, offline only |
| Explanation in French or English | Tutor gateway, with locale setting | Yes (candidate) |
| Speech-to-text | `SpeechToText` adapter (Whisper candidate) | Speech model |
| Reference audio | `ReferenceAudio`: licensed recordings or validated TTS | TTS, pre-generated and cached |
| Pronunciation assessment | `PronunciationAssessor` (nullable scores) | Specialist speech model |

## 4. Candidate models (to evaluate, not selected)

| Role | Candidates named by the owner | Status |
|---|---|---|
| Everyday French tutor (local, free) | Gemma 4 E4B; Qwen3-8B-FR; Qwen 3.5 9B | Benchmark |
| Complex tasks and drafting | Gemma 4 12B; GPT (configurable option) | Benchmark |
| Default hosted tutor | Claude API (owner's own keys, server-side only, $20/month cap) | Default for owner-only testing; cap to be set in the provider console |
| Configurable alternative hosted tutor | GPT | Available by configuration; not the default |
| Multilingual reasoning | Soket EKA-1; Sarvam 105B | Evaluate |
| Indian-learner explanations and coaching | Sarvam 30B; BharatGen Param 2 | Evaluate |
| Lightweight offline Indic assistance | ZenteiQ Dhīr 2B/5B | Evaluate |
| Speech-to-text | Whisper (Small or Large V3 Turbo) | Evaluate |
| Reference TTS | Azure Neural TTS (French voices) | Evaluate; check licence |
| Pronunciation assessment | Azure Speech Pronunciation Assessment | Only if French locale and quality are validated |
| Embeddings | BGE-M3 | Evaluate for retrieval |

Indian foundation models are evaluated before any production adoption, with French accuracy as the main test. No licence, availability, price or benchmark claim is made here until verified.

## 5. Architecture

```
Flutter app (offline-first, SQLite)
   |  typed repositories; no model SDK
   v
FastAPI orchestration (M2 onward)
   |- Task router: task type -> provider/model from configuration
   |- Context builder: learner level (CEFR), mastery, retrieved curated items (pgvector)
   |- Prompt registry: versioned prompts and schemas
   |- Schema validation: reject or repair malformed JSON
   |- Fallback chain: primary -> secondary -> labelled fallback or demo
   |- Cache: responses for repeat questions
   |- Telemetry: latency, tokens, cost, model version (Langfuse candidate)
   v
Model gateways: Ollama (local), vLLM (production), hosted APIs (only when approved)

Speech service (separate): reference audio -> STT -> independent assessment -> schema check
Learning engine (deterministic): FSRS, mastery, CEFR progression, recommendations
Postgres (+ pgvector) for server data; SQLite on device for offline use
```

Tutor response contract (from the technical spec): `{"mode":"live|demo|fallback","reply":"...","examples":[{"target","gloss","source_item_id"}],"feedback":{"kind":"grammar|vocabulary|transcript","message"},"model_version":"...","limitations":[]}`

Every response records `model_version`, `mode` and any `limitations`.

## 6. Configuration and cost controls

- Provider and model are set per task in server configuration (for example `tutor.primary`, `tutor.fallback`, `stt.default`). Changing them is a config change plus a benchmark result.
- Provider keys are server settings only. They never go in the app, in chat, or in the repository.
- Hosted paid calls start only after the owner approves the key and the spend cap. The default hosted tutor is the Claude API, using the owner's own key, capped at $20/month, with the same cap set in the provider console. GPT is a configurable option with its own key and cap. No paid call runs before the key and cap are in place.
- Local models (Ollama) are the free default for development. Cloud GPU hosting is not approved.
- Per-user daily and monthly quotas apply, with an alert before the cap.

## 7. Evaluation

- Benchmark: 200 to 500 French learning tasks, labelled and reviewed by a French educator. Categories: vocabulary accuracy; grammar and conjugation; English to French translation; natural sentence construction; conversational fluency; CEFR appropriateness; error identification and correction; native-language explanations; structured-output reliability; latency and cost.
- Each candidate is scored on the same tasks with the same prompts. Results are recorded with model version and date.
- Gates before a model is chosen: French accuracy, schema reliability, latency on target hardware, licence terms, and cost per active learner.
- No benchmark result is claimed until it has been run and recorded.

## 8. Speech and pronunciation

- Whisper is for transcription only. It never assigns phoneme or pronunciation scores.
- Reference audio is licensed native recordings or validated TTS, labelled with voice and licence. Pre-generated and cached for core content.
- Pronunciation scores come only from a validated assessor and a calibration study (see `docs/TECHNICAL_SPEC.md`, AI and speech section). Until then, the UI shows transcript-only feedback or "Not in M1".
- Clips are deleted after processing as the spec requires. Audio is not written to analytics logs.

## 9. Knowledge base and generated content

- The curated French knowledge base (lemmas, sentences, grammar rules, IPA, contextual translations, exercises) is the primary asset.
- Target scale: 2,000 lemmas and 6,000 validated sentences at launch, scaling to 10,000 and 30,000.
- LLM output may be used to draft content offline. Drafts go to human review (`docs/FRENCH_KNOWLEDGE_SPEC.md`) and are never published automatically.
- Retrieval (RAG) pulls only published, validated items into the tutor's context.

## 10. Milestones

- M0: plan, ADR 0003 and this document (documents only).
- M1 (built, DEMO): interfaces and simulated adapters only. No model call.
- M2: FastAPI orchestration, router, schema validation, fallback, cache, telemetry hooks, FSRS parity. Tested with fake providers.
- M3: content review workflow; benchmark dataset drafted.
- M4: Whisper adapter, pronunciation benchmark, tutor with local model and approved hosted option (Claude API by default). Features behind flags until gates pass.
- M5: pilot with 200 to 500 adult learners; cost and quality report.

## 11. Owner decisions and open questions

Decided (owner, 2026-12-19):
1. Default hosted tutor is the Claude API, because the owner holds the keys. GPT stays as a configurable option.
2. Launch languages are French and English. Hindi and Kannada are added later.

Open:
1. Claude API spend cap of $20/month must be set in the provider console and the key stored as a server setting before any paid call.
2. GPT key and spend cap, if GPT is enabled later.
3. Evaluation order for Indian models (Sarvam, Param, Dhīr, EKA-1). Confirm whether any are needed before M4.
4. Licences and commercial terms for every candidate must be checked before use, per `CLAUDE.md`. Not yet verified.
5. Azure Pronunciation Assessment: confirm French locale support and quality before relying on it.
6. Whether a hosted or self-hosted Langfuse instance is required, given privacy rules.

## 12. Limitations

- This document is a plan. No model, provider, price or benchmark has been verified in this repository.
- Claims about model capabilities come from the owner's notes and are unverified.
- Nothing here is legal, privacy or tax advice.
