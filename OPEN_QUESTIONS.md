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
| O-253 | Keep five rules that the agent added on December 22, 2026, while checking the dictionary built for the review R6? Each decides what a search shows first, was found by running the 20,000 most popular searches through the version before the cards and categories and the new one, and is built in already. (1) A word typed without an apostrophe no longer also shows its possessive: "months" gave a second card for *months'*, with a slip of one source, "mahnths" (D-424). The cost: "karens" now finds only the language Karens, not the plural of Karen. (2) For a famous surname, the famous person's own entry comes first: "Swayze" now begins SWAY-zee, not "swayz", which is what one dictionary guesses (D-425). It helps about 60 of the 100 most popular such names and hurts three, *Mahler*, *Assad*, and *Berle*, whose best-known bearer no source has. (3) When one source gives several ways to say a word, its own first one leads, instead of the one whose symbols sort first: "croissant" begins kruh-SAHNT, not kwah-SAHN (D-426). (4) The dictionaries' plain word and the Wikipedia article of the same title are one entry: "Nepal" is one card, "Place · Country in South Asia", where a first card said only "Place" (D-427, D-428). (5) Typing in small letters shows first what most people mean: "maria" is the name, muh-REE-uh, and no longer first the rare word *maria*, MAR-ee-uh (D-429). This changes, for small letters only, the rule you set in the review R3 that the spelling exactly as typed comes first (D-277); within one kind it still does. Any of them can be undone in about ten minutes. Recommended: keep all five. | M22, before the upload |

## Facts to check

None is open.

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

None is open.
