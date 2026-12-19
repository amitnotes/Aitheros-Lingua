# Aitheros Lingua — Mobile design system v2.0

Source: Google Drive `DESIGN_SYSTEM.md` (shared by owner). Brand architecture, names and tagline: `docs/BRAND.md`.

## Brand and accessibility

Brand architecture (`docs/BRAND.md`): Aitheros.ai, Aitheros Lingua, Master French, Aitheros Lexica; tagline "Learn. Speak. Connect.". Pure white #FFFFFF canvas; deep indigo #312B62 primary CTA and headers; soft indigo #6254A4 secondary; light lavender #F3F1FA learning cards; charcoal #29273A body; grey #E5E7EB borders. Flat colours, no gradients, gold or heavy shadows. 8dp grid, 16dp margins and cards, 12–16dp radius, 44–48dp hit target, accessible contrast, visible keyboard focus, 320–430dp adaptive layout, large type and screen-reader labels. French diacritics and IPA fonts; no text embedded in app images. Use native controls rather than image replicas.

Navigation: Home, Learn, Practice, Speak, Profile. Home shortcuts to Wordbook and Mastery. Learn tabs: Vocabulary, Sentences, Grammar, Listening. Speak offers Pronunciation, Sound Lab and Conversation. French is the sole course; a future course picker stays hidden. One obvious primary action per screen; back preserves session; offline and demo status are visible.

## Screen contract

| ID | Screen | Layout and action |
|:-:|:-:|:-:|
| S01 | Onboarding | Master French, goal, level, time; Start / guest |
| S02 | Home | Bonjour; daily goal; resume; due review; word of day; six learning pillars |
| S03 | Learn | search, topics/level, tabs; lesson list; download pack |
| S04 | Word detail | lemma, article/POS, IPA, normal/slow audio, gloss, inflections, example, save |
| S05 | Sentences | contextual phrase, English gloss, audio; practice |
| S06 | Grammar | concept, rule, examples, conjugation, check knowledge |
| S07 | Listening | playable clip, slow, choices, reveal transcript |
| S08 | Flashcard | hidden answer, reveal, Again/Hard/Good/Easy |
| S09 | Quiz | prompt, options or cloze, check, explanation, next |
| S10 | Speak hub | pronunciation, sound lab, roleplay |
| S11 | Pronunciation | target text, IPA, listen, record, stop, replay, consent, retry |
| S12 | Feedback | real validated metrics or transcript-only; segment tips; uncertain/low audio state |
| S13 | Sound lab | sound category, contrasts, listen discrimination, targeted drills |
| S14 | Conversation | scenario, coach turn, speech/typed response, correction, quota |
| S15 | Wordbook | search, filters, saved items, remove, review |
| S16 | Mastery | introduced/due/mastered, seven-day activity, weak sounds with sample sizes |
| S17 | Plans | Free, Plus, AI Pro, demo pricing, verified entitlement when live |
| S18 | Settings | download, reminders, audio/captions, consent, deletion and export |
| S19 | Results | completed, correct/attempted, next review, resume |

## Interaction rules

All screens render loading, empty, offline, permission denial, retry, error and disabled states where relevant. Recording has explicit tap, timer and stop; no background capture. Audio playback shows real playing/paused state and speed. Assessment mode visible: demo, transcript-only, validated live. Demo scores labelled as sample and excluded from progress. No confidence score displayed when quality is insufficient; allow re-record. Correct answers shown with accessible text, not colour only. Plans screen makes no charge until billing is enabled. No fake streak, mastery or certification.

## Visual references

Twelve French-first mobile screen design concepts exist in the owner's visual assets folder and consolidated Word document. They are schematic designs with illustrative content, not production screenshots. Implement as responsive native widgets; textual specifications take precedence over sample counts and scores.
