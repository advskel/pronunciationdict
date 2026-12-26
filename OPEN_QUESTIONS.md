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
| O-309 | **Should a word built from a rare name also say "Did you mean"?** The app builds plurals and past tenses it has no entry for: it says *Kochs* from *Koch*. With the 5.6 million rare names in, a typo can look like such a form: someone who means *sciences* types *siences*, a rare surname *Sience* exists, and the app shows "Sience + s" with no mention of *sciences*. Today it corrects that typo by itself. The hint of D-497 is only for names found directly, not for forms built from them. Of 4,893 typos in common words, 44 would stop leading to the right word. The choices: (a) *recommended:* build no plural or past tense from a name that only the AI gives and that is not in the key list, so these typos are corrected as today; the plural of a rare name is then not found, its possessive still is; (b) keep the form and put "Did you mean sciences?" above it, one tap more; (c) leave it. Found in M34; it has no effect until the large run. | R8, before M35 |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
