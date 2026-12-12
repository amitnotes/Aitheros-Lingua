# Free local French tutor benchmark plan

Status: plan only. No model has been downloaded or scored. No paid service is used.

## Goal
Choose the primary French tutor model from measured results, not from claims (ADR 0003).

## Candidates (local, free to run)
- Gemma 4 (smallest variant that runs on a 24 GB MacBook Air)
- Qwen 3 8B or Qwen 3.5 9B
- Any other open French-capable model we verify the licence for

Each candidate must have its licence checked before use. Record the licence in the results.

## Tasks (target 200 to 500, written by the project)
Categories, with counts set when the task set is written:
- Explain a grammar rule from the approved knowledge base
- Answer a learner's question using only approved context
- Correct a learner sentence and explain the correction
- Refuse to invent facts outside the approved content
- Hold a short café role-play turn with an approved phrase set

## Scoring
A blind rubric scored by a French-speaking reviewer. Each answer scores 0 to 2 on:
accuracy, use of approved content, clarity, and safety. Record latency and memory use on the Mac.

## Acceptance gate (from the spec)
At least 90% of tutor replies rated acceptable, and zero critical privacy or safety failures.

## Rules
- Results are recorded with the model name, version, quantisation, prompt, and date.
- No score is shown in the app until the reviewed run passes the gate.
- No cloud model is run without approved credentials and budget.
