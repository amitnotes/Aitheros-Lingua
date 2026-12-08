# ADR 0002: No paid or live dependencies in M1

Status: accepted (proposed by Claude, pending owner review)

Context: CLAUDE.md forbids hidden paid dependencies and paid external calls without approved credentials and budget. AI coach, pronunciation assessment and billing are specified but not approved for live use.

Decision: M1 contains no network calls to AI, ASR, TTS or billing providers. Those features are shown only as clearly labelled DEMO or disabled states, and never produce production scores or live charges.
