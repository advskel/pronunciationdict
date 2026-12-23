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
| O-261 | Does the rule that a famous person's own entry says how the person is said (D-425) go, as D-447 says, or stay for what no review covers, as the other two rules do? *Found on December 22, 2026, when it was taken out and the dictionary rebuilt: 442 search keys begin with another first sound, most of them worse (*Camus* ˈkæmɪs, *Favre* ˈfeɪvɚ, *Swayze* sweɪz, *Rowling* ˈɹaʊlɪŋ; *Mahler* better), 13 of them among the 20,000 most popular, and 661 bare "Person" entries appear, whose sound is the AI pass's guess. The review covers all of these spellings in stage A, but the extra entries would be meanings in its lines, and a spelling added later would have no rule. Suggested: it stays, for gaps only.* | M31, the stop after the pilot |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
