# Open questions

Decisions not yet made and facts not yet checked. The spec (`docs/spec/`)
holds what is decided. Each question has an ID that is never reused.
When one is answered, the answer becomes a decision in
`docs/spec/01-requirements.md` or a value in `docs/spec/00-parameters.md`,
and the question is deleted from this file.

"Needed by" names the milestone in `PLAN.md` whose planning asks the
question. Tasks that need no decision are in `TODO.md`. IDs such as
`REQ-FB-2` refer to the spec.

## Yours to decide

| ID | Question | Needed by |
|---|---|---|
| O-30 | Should speech come back through a service the user holds a key for? The system voice cannot speak IPA (D-70). *Since M21 it can, in Apple's own style, and speech returns in M25 (D-333), so this may no longer be needed.* Of the providers M23 plans: Claude has no speech output; OpenAI's speech models take no IPA and shut down on January 6, 2027; Gemini's speech model is in preview and its IPA support is unconfirmed. Google Cloud Text-to-Speech documents IPA input but needs a Google Cloud key. Checked December 12, 2026. Whatever is chosen must pass the 20-word test of REQ-UI-21. | M23 |
| O-311 | Shall a native spelling from Wikidata count only when at least one in ten of the name's bearers has it? D-516 says so for the names that have an English entry in Wiktionary, and says too that *Michael* keeps its Hebrew line; the two exclude each other. Wikidata has 63,225 people named Michael, and 70 of them with the name in Hebrew letters. The rule would also take the right lines of *Daniel*, *Rachel*, *Cohen* (כהן), *Wang* (왕), and others, about 120 in all. What it was for is done without it (R8): a language of long ago no longer counts as today's, which cleared *Christopher*, *Robert*, and *Richard*, and three wrong lines are left out by hand (*Jason*, *Amber*, *Arnold*). **Recommended: leave the one in ten out.** The other choice builds it as D-516 words it, and *Michael* loses Hebrew. | M35 |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
