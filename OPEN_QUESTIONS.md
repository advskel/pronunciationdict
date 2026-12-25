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

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

| ID | Question | Needed by |
|---|---|---|
| O-288 | **May a native pronunciation hold the mark ˀ?** The line under a name's large pronunciation shows how its own language says it. Our list of accepted sound symbols (REQ-IPA-9 in `03` §6) leaves out ˀ, a small raised mark for a catch in the throat, because it is not on the official chart (D-151). Vietnamese and Danish names use it: Wiktionary's Hanoi pronunciation of *Nguyễn* is [ŋwiən˦ˀ˥], so the app now takes the next one it lists, from Huế, [ŋwiəŋ˧˨]. 41 of Wiktionary's names begin with such a pronunciation. *Suggested: accept ˀ.* It changes no other pronunciation. | R8 |
| O-289 | **May a native spelling hold the invisible joiners?** A card shows how a name's own language writes it. Persian separates two parts of a name with an invisible character, the zero-width non-joiner (U+200C: حسین‌زاده, *Hosseinzadeh*), and Sinhala and Malayalam join letters with another (U+200D). The rule for every text in the dictionary refuses invisible characters (REQ-REC-3, D-164), so 35 of Wiktionary's names lose their native spelling, and the AI is told to write a space instead, which Persians also do. *Suggested: allow these two characters in a native spelling, and nowhere else.* | R8 |
