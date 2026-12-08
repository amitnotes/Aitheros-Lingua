# French language knowledge foundation v2.0

Source: Google Drive `FRENCH_KNOWLEDGE_SPEC.md` (shared by owner).

## Editorial inventory and progression

All counts are cumulative targets; no actual inventory is supplied. Count canonical French lemmas (normalised lemma + POS, excluding inflections and aliases), distinct example sentences and other stable published IDs. Homographs with distinct POS may be separate lemmas; senses within a lemma do not inflate counts. Deduplicate across levels and tracks. A1 target 750; A2 2,000; B1 3,500; B2 6,000; C1 10,000. Educator mapping, not CEFR-certified lexical thresholds.

| Content | A1–A2 launch | B1–B2 | C1 roadmap |
|:-:|:-:|:-:|:-:|
| Lemmas | 2,000 | 6,000 | 10,000 |
| Example sentences | 6,000 | 18,000 | 30,000 |
| Phrases | 500 | 1,500 | 3,000 |
| Idioms/expressions | 100 | 500 | 1,500 |
| Grammar lessons | 50 | 120 | 200 |
| Conversation scenarios | 50 | 150 | 300 |
| Practice questions | 5,000 | 15,000 | 30,000 |
| Pronunciation exercises | 500 | 1,500 | 3,000 |
| Reading passages | 50 | 200 | 500 |
| Listening exercises | 100 | 300 | 600 |

A1/A2 packs include high-frequency function words and verbs, greetings, home, family, dining, transport, time, shopping, education, work and social interaction. Allocate one primary topic per lemma for reporting while allowing multiple tags. Rank by licensed frequency, usefulness, level and pedagogical prerequisite. A2 includes everyday past and near future, agreement, negation and common pronouns. B1–C1 progressively introduce more complex structures, register and idioms. Every unit has can-do outcome, vocabulary, grammar, listening, speaking, review and checkpoint.

## Structured knowledge schema

All tables have stable UUID, course_id, revision, editorial status, source provenance and timestamps where applicable. Course supports fr-FR target and English gloss; future locales are added via translation rows, not columns. Immutable published version per content entity.

| Entity | Required data and constraints |
|:-:|:-:|
| Lemma | NFC display, normalised key, POS, level, frequency rank/source, primary topic; unique course/normalised/POS |
| Sense | lemma_id, sense_key, English gloss, register, usage notes, level; unique lemma/sense key |
| MorphForm | lemma_id, surface, person, number, tense, mood, gender, morphology tags; unique feature bundle/surface |
| GrammarRule | rule_id, title, level, explanation, prerequisites, counterexample, rule version |
| Sentence | French text, English translation, level, register, context, difficulty, reference_id; unique normalised text within course |
| SentenceSense | sentence_id, sense_id, character span, relationship; validate NFC span |
| Phrase | surface, sense_id optional, translation, register, scenario_id, type |
| Relation | source entity, target entity, typed edge (synonym/antonym/variant/prerequisite/example); no dangling references |
| PronunciationReference | entity_id, locale, IPA, syllables, stress/liaison notes, phoneme sequence, accepted variants, reference revision |
| Phoneme | inventory_id, IPA symbol, category, articulation tip, example references |
| MinimalPair | sound_a, sound_b, reference_a, reference_b, level, educator notes |
| AudioAsset | reference_id, voice_id, locale, speed, SHA256, duration, license_id, provenance |
| Lesson | level, can_do, sequence, prerequisite IDs, content slots, estimated minutes |
| Exercise | prompt, item IDs, type, options/answer key, normalisation policy, rationale, difficulty |
| Scenario | role, setting, goal, dialogue steps, accepted intents, phrases, rubric, fallback script |
| SourceLicense | source URL, snapshot/date, author, license text/version, permissions, attribution, reviewer, decision |
| ContentReview | entity/revision, reviewer, rubric version, issue codes, decision, date |
| PackManifest | course, version, schema, hash, signature, files, counts, min app version, revoked IDs |

Example fixture (illustrative, not educator approved): parler, verb, A1, sense “to speak”; je parle, nous parlons; sentence “Je parle français.” = “I speak French.” IPA /paʁ.le/; link sounds, audio and the present-tense rule. A noun stores gender and article (e.g. le café); irregular forms and elision are explicitly represented. A sentence has a validated reference independent of isolated words because connected speech can differ.

## Pronunciation content and sound laboratory

Educator-reviewed inventory for standard metropolitan French with accepted variants. Teach nasal vowels, /y/ vs /u/, uvular R, oral vowels, silent endings, elision, liaison, rhythm and intonation. Each drill: objective, reference audio, normal and slow playback, minimal contrast where appropriate, listen discrimination, repeat, explanation, linked example IDs, success criterion. Do not equate spelling with phonemes; store context-specific variants and optional/mandatory/prohibited liaison. Use intelligibility-focused feedback, not accent eradication. No approximate transliteration presented as authoritative.

Audio coverage: every launch lemma and sentence must have validated normal reference audio and slow playback (validated time stretching or separate recording), a pronunciation reference and licensing; missing assets count as incomplete. Validate TTS with a bilingual educator and audit French names, ambiguous homographs, liaisons and rate artifacts. Label synthetic voices; record voice and licence metadata.

## Content factory and licensing

Source shortlist for due diligence: Wiktionary, Lexique, licensed frequency lists and licensed corpora. No claim of permission until exact version and commercial redistribution terms, attribution and derivative obligations are verified. Capture source snapshots and provenance per field. Avoid copying commercial dictionaries. Prefer original or commissioned examples and independently reviewed LLM drafts. Reject conflicting or unknown rights; keep a separate quarantine and attribution manifest. Counsel review where terms are unclear.

Pipeline: ingest → normalise → deduplicate → candidate selection → structured LLM enrichment from approved sources → deterministic lint → bilingual educator review → audio generation/recording → audio verification → publish signed versioned pack. Drafts are never served directly. Validate grammar, translation fidelity, natural phrasing, level, IPA, gender, inflection, example sense, respectful context, answer uniqueness and asset accessibility. Flag ambiguous, unsafe or culturally inappropriate examples. A reviewer can approve, request changes or reject; a revision invalidates approval. A second reviewer is required for flagged pronunciation and sampled content.

QA release: 100% launch entities approved and licensed; 100% audio/reference coverage for lemmas/sentences; no orphan links, duplicate canonical keys or absent answers; independently audited stratified sample ≥95% core correctness with zero critical errors; repair and resample failures. Store reviewer IDs and revision history, allow user reports, triage and revoke flawed items in the manifest. Content counters are computed from published unique IDs only.

## Delivery and operating model

M0: 30 demo lemmas, 90 original example sentences, small grammar and sound drills, explicitly demo. M3: 300–500 reviewed beta lemmas. M6: 2,000 / 6,000 reviewed launch; scale in batches after pilot outcomes. Content product owner owns taxonomy; French educator owns language sign-off; engineer owns pack/schema reproducibility; QA owns sampling. Benchmark cost per approved item, reviewer throughput, rejection rate, audio coverage and report turnaround. No commitment to complete all 10,000 before MVP.
