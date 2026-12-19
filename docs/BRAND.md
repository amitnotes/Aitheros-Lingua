# Aitheros brand architecture

Status: approved by the owner on 2026-12-19. Visual reference: the owner's brand architecture image. Written specs in `docs/PRD.md` and `docs/DESIGN_SYSTEM.md` win on any conflict.

## Hierarchy

| Level | Name | Role |
|:--|:--|:--|
| Parent brand | Aitheros.ai | Company and umbrella brand |
| Product | Aitheros Lingua | AI-powered language learning companion |
| First course | Master French | The only course in the launch app |
| Knowledge engine | Aitheros Lexica | Language knowledge and intelligence engine (vocabulary, grammar, semantics, phonetics, context, linguistic relationships) |

Future courses are roadmap only and must not appear as selectable or purchasable content: Master English, Master German, Master Japanese, Master Spanish, Master Kannada.

## Identity

| Element | Choice |
|:--|:--|
| Parent brand | Aitheros.ai |
| Product brand | Aitheros Lingua |
| Knowledge engine | Aitheros Lexica |
| Tagline | Learn. Speak. Connect. |
| First commercial course | Master French |
| Product positioning | AI-powered language learning companion |
| Visual identity | Clean, minimalist and premium |

## Lock-up for the app

- Header: wordmark "aitheros lingua", tagline "Learn. Speak. Connect.".
- Course line: "Master French" with "Powered by Aitheros Lexica" beneath it.
- Do not use "Lexica" as a course name, and do not claim Lexica powers anything it does not (mock or demo content must stay labelled as such).

## Colour tokens

| Name | Hex | Use |
|:--|:--|:--|
| White | #FFFFFF | Canvas |
| Indigo | #312B62 | Primary buttons, headers, Lexica and parent brand blocks |
| Soft indigo | #6254A4 | Secondary accents |
| Lavender | #F3F1FA | Learning cards, product block |
| Charcoal | #29273A | Body text |

Grey #E5E7EB is kept as a neutral utility border colour from `DESIGN_SYSTEM.md`; it is not part of the brand palette. Primary buttons are indigo, not black.

## Implementation

- Flutter tokens: `apps/mobile/lib/theme.dart` (`Brand`).
- Header and course line: `apps/mobile/lib/widgets/brand_header.dart`.
- Governance: `CLAUDE.md` and `docs/DESIGN_SYSTEM.md` link here.
