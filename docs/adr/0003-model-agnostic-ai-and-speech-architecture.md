# ADR 0003: Model-agnostic AI, speech and pronunciation architecture

Status: proposed by Claude from the owner's recommended architecture (Drive/chat, 8 Dec 2026). Pending owner review. No model, provider or API is selected, and no paid call is made.

## Context

The owner recommends a model-agnostic design: a small multilingual LLM as the everyday French tutor, a larger model for complex tasks and content drafting, Whisper for transcription, a French TTS service for reference audio, and a separate pronunciation assessment service. The owner also states that the product's real asset is the curated French knowledge foundation and learning intelligence, not any one LLM.

Candidates named by the owner (not verified here): Gemma 4 E4B (primary tutor), Gemma 4 12B and Qwen 3.5 9B (alternatives or upgrade), Qwen3-8B-FR (French-specialised candidate), Dhīr (future Indian-language work), Whisper Small or Large V3 Turbo (ASR), Azure French Neural TTS and Azure Pronunciation Assessment (both subject to French support and quality validation), BGE-M3 (embeddings), PostgreSQL with pgvector, Ollama for local inference, vLLM for production inference, FastAPI for orchestration, Langfuse for evaluation and observability, FSRS for adaptive review.

The owner's own caveat applies: Whisper must not be used alone to assign phoneme-level pronunciation scores.

## Decision

1. Every AI, speech and pronunciation capability sits behind a typed interface owned by this repository. The app never depends on a model or vendor SDK. Interfaces are:
   - `TutorGateway.generate(request, context, budget) → TutorResponse` (matches the spec contract with mode `live|demo|fallback`).
   - `SpeechToText.transcribe(clip, locale) → Transcript` (transcript only, never a pronunciation score).
   - `ReferenceAudio.playback(entityId, speed)` (licensed recording or validated TTS, labelled with voice and licence).
   - `PronunciationAssessor.assess(clip, referenceId) → Assessment` (nullable scores; `null` means unsupported).
2. Model choice is configuration, not code. Selection requires a benchmark on 200–500 representative French learning tasks (translation, conjugation, grammar correction, A1–A2 teaching quality, conversational accuracy) and on the licence, latency and cost checks in the technical spec.
3. The server-side orchestration layer (FastAPI, M2+) owns context retrieval from curated content, guardrails, schema validation and fallback. Learner text is untrusted input.
4. FSRS replaces the P0 scheduler only in M2, with golden parity tests. The current scheduler stays behind the `Scheduler` interface.
5. Content is never auto-published from model output. LLM drafts go through the human review pipeline in `docs/FRENCH_KNOWLEDGE_SPEC.md`.

## M1 status

M1 ships the interfaces with simulated implementations only. The tutor shows a labelled DEMO or simulated state. Speech and pronunciation are shown as "Not in M1". No model is downloaded, no provider is called, and no score is produced.

## Consequences

- Swapping Gemma for Qwen, or Azure for another provider, changes one adapter and the configuration.
- Any pronunciation or AI output is marked by mode (demo, simulated, transcript-only, live) in the UI and in the data.
- Benchmarks, licence reviews and cost estimates are open work items, listed in `docs/PLAN.md`.
