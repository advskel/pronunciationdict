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
| O-253 | Which of the rules that the agent added on December 22, 2026, for what a search shows first stay beside the AI's review of the order (M31)? Two are done in M30 on the owner's words of that day: a possessive that is another word shows again (*karens*: Karen's; D-424: "why not show the possessive?"), and *affect* begins with the verb (D-426: "affect should be verb"). The others wait for M31, whose review sets the order spelling by spelling: a famous person's own sound first (D-425: "not good, "famous" is subjective"), which goes then; a source's own first sound leads (D-426) and small letters show what most people mean (D-429: asked why *amor* begins with the surname), which then decide only what no review covers; and one entry for the dictionaries' plain word and the article of the same title (D-427, D-428), which stays. Asked again in M30's planning, the owner asked why rules came up before the UI was done, so nothing more is settled, and the rules are built in as they were. | M31 |
| O-257 | How should the short explainers that the AI writes in M31 be marked (D-442)? A word that is said one way as a noun and another way as a verb has a card for each, and each card is to say in a few words which use it is: *address*, "Word  noun (where someone lives)" and "Word  verb (speak to)". Our sources give such words for only 33 of 1,419, so the AI writes the rest. Descriptions the AI wrote, such as "Peoples of Myanmar and Thailand", have "(AI)" after them today (D-406); the categories it chose, such as Name or Place, have no mark, and the Data Sources screen says that AI sorted them. Marked, nearly every one of these cards ends in "(AI)"; unmarked, a wrong explainer looks like a source's. *Suggested:* no mark on them, as for the categories, and one sentence in Data Sources, since they only tell two uses of a common word apart. | M31 |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
