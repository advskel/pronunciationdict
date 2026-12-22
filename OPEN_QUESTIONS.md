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
| O-253 | Are the five rules that the agent added on December 22, 2026, for what a search shows first, settled as the plan has it? The owner answered on the same day: (1) a word typed without an apostrophe hides its possessive (D-424): "why not show the possessive?"; (2) a famous person's own sound first (D-425): "not good, "famous" is subjective"; (3) a source's own first sound leads (D-426): "affect should be verb"; (5) small letters show what most people mean (D-429): asked why *amor* begins with the surname. Nothing was said of (4), the dictionaries' plain word and the article of the same title as one entry (D-427, D-428). The plan: M30 shows a possessive again when it is another word (*karens*: Karen's) and puts *affect*'s verb first; M31 reviews the order of every spelling with several meanings, so that (2), (3), and (5) decide only what no review covers, and (2) goes; (4) stays. Until then the five are built in as they were. | M30 |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
