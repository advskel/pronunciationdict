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
| O-275 | May a second AI reviewer check about 1,060 phrases in which one old word list says a word wrong? That list, Moby, is the only source of about 72,000 of our phrases, and in some of them it says a word as nobody does: *best man*, *new man*, and 170 more have MAHN for *man*, *marriage counselor* has the sound of "mirage", *feel fine* has FEEN, and *non-African* begins with NUN. In M31 an AI reviewer wrote its own sound for each phrase without seeing ours, and in these 1,060 it says the word in the usual way. A sound changes only when a second reviewer agrees (REQ-REV-15, the rule for doubtful sounds), and no second one was asked, since that rule passes over a difference of one sound. Of the 56 that one of your private dictionaries has too, ours is right in 9 and the reviewer's in 35. **Recommended: yes**, about 6 batches and one rebuild (143 MB more on GitHub's storage). Found in R7, as R7-47. | M22, before the build that goes to the App Store |
| O-276 | May two wrong sounds go onto the drop list, `data/drops.tsv`, the file that takes a wrong sound out of the dictionary? *shoebox* begins SHOH-bahks, before the right SHOO-bahks, and *dumbass* has DUM-bass, with the b spoken, under "Also said". Only CMUdict, a word list made for speech programs, gives either; three other sources give only the right ones. The reviewers of M31 had taken both out. R7 asked about the two spellings again, and this time two reviewers chose the wrong sound. No rule settles it: one that would put these two right would put *collaborations* and *dovish* wrong, where the reviewers contradicted each other the same way. Each row of the list needs your yes (D-188). **Recommended: yes**, with the rebuild of O-275. Found in R7. | M22, before the build that goes to the App Store |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
