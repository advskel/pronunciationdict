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
| O-263 | About 1,400 descriptions that the AI wrote still say "(AI)" because M31 used up a session's 4,000 web searches before reaching them. Search for these too (about 1,900 more searches, in a new session), or leave them marked? *Suggested: search, since 95% of those searched so far were confirmed.* | R7 |
| O-264 | M31 lists 20,496 doubtful pronunciations (`data/out/doubtful.tsv`), 970 of them on popular spellings: 1,590 that the reviewer called wrong outright, such as *someone* as "SUM-er" from Moby, and the rest far from the reviewer's own, such as *Villanueva* with an L sound. D-433 says to measure and not fix. Drop the ones called wrong when a second reviewer agrees, and let a second reviewer choose for the far ones, or leave all as they are? *Suggested: drop and choose, the popular ones first.* | R7 |
| O-30 | Should speech come back through a service the user holds a key for? The system voice cannot speak IPA (D-70). *Since M21 it can, in Apple's own style, and speech returns in M25 (D-333), so this may no longer be needed.* Of the providers M23 plans: Claude has no speech output; OpenAI's speech models take no IPA and shut down on January 6, 2027; Gemini's speech model is in preview and its IPA support is unconfirmed. Google Cloud Text-to-Speech documents IPA input but needs a Google Cloud key. Checked December 12, 2026. Whatever is chosen must pass the 20-word test of REQ-UI-21. | M23 |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
