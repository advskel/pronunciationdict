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
| O-1 | What is the app called? `PronunciationDict` is the working name for the target and module. No home-screen name is set. | M21 (the name with the icon); the App Store listing in M22 |
| O-8 | Which contact address goes in the pipeline's User-Agent for Wikipedia (REQ-SRC-4)? | M10 |
| O-21 | What is the app's icon, and does the app get a visual design beyond the system's look (an accent color, the type used for IPA and respellings)? The spec gives structure only. | M21 |
| O-23 | Who verifies the answers of the evaluation set, and against what (REQ-EVAL-1)? At least 300 items each need a checked pronunciation and a note of where it was checked. | M18 |
| O-24 | What goes in the first override list, and who checks each line? The spec requires every line to be hand-checked but names no first entries. The design notes proposed Massachusetts towns and current slang. | M12 |
| O-25 | How much of the bulk run belongs to version 1? By the design notes' coverage figures, the lists of P-GEN-5 lack on the order of 100,000 spellings, which is about 500 chunks on the weekly limit (D-35). | M20 |
| O-30 | Should speech come back through a service the user holds a key for? The system voice cannot speak IPA (D-70). Of the providers M23 plans: Claude has no speech output; OpenAI's speech models take no IPA and shut down on January 6, 2027; Gemini's speech model is in preview and its IPA support is unconfirmed. Google Cloud Text-to-Speech documents IPA input but needs a Google Cloud key. Checked December 12, 2026. Whatever is chosen must pass the 20-word test of REQ-UI-21. | M23 |

## Facts to check

| ID | Question | Needed by |
|---|---|---|
| O-12 | Do the Claude subscription's terms allow publishing bulk-generated answers in a CC BY-SA dictionary (D-35)? | M20 |
| O-14 | What is the 8-bit encoding of Moby's `mpron.txt`? Mac Roman is likely. | M11 |
| O-22 | Which iPhone is "the slowest supported" for P-DEV-3 (the oldest model that runs iOS 18), and is one at hand to measure on? | M13; M22 |
| O-28 | Does a Mac run the same version of Apple's on-phone model as an iPhone on the same OS release? The evaluation runs the model on the Mac (REQ-EVAL-4), but what is measured must be what ships (REQ-FB-10). Found in M1's planning. One way to check: ask the Mac and an iPhone the same questions in M17 and compare. | M17; M19 |
| O-31 | Would Apple's voice speak our IPA correctly if it were written in Apple's own style? Audio failed its test (D-70), but the voice did read our IPA: words came out worse than the plain spelling, and both methods (the IPA attribute and SSML) failed alike. So a few symbols in the form of `03` §2 may be what it misreads: perhaps ɹ, ɡ (U+0261), where stress marks stand, ɚ and ɝ, tʃ and dʒ, or the dot. One way to check: the owner says a few words under Settings › Accessibility › Spoken Content › Pronunciations on the iPhone, which may show the system's own phonetic spellings. From those, write the symbol mapping, then rerun the 20-word test of REQ-UI-21 with the converted IPA on both devices. If it passes, a new decision reverses D-70, and the converter lives in `PronounceKit` (REQ-ARCH-2). Raised after M1, December 12, 2026. | M21 |

## Gaps in the spec

Found on December 12, 2026, while the milestone plan was written. Each
has a suggested answer; none is settled.

| ID | Gap | Suggested answer | Needed by |
|---|---|---|---|
| O-26 | REQ-SRCH-1 shows "plain prefix matches read from the database" until the key list is loaded, but `04` §4 offers its reads "and no others", and none finds keys by prefix. The full-text read cannot stand in: its table leaves out one-word entries without a context (REQ-DB-6). M4's planning left it for M13, at the owner's choice (December 13, 2026). | A fifth read: the search keys that start with given text, most popular first. | M13 |
| O-45 | `03` §3.4's Wikipedia reader merges sounds before ɹ itself (ær, ɛr, ɛər to ɛɹ; ʌr to ɝ; ɪr, ɪər to ɪɹ; ʊr, ʊər to ʊɹ), and Wikipedia is where the label `local` comes from ("locally"). Under REQ-IPA-10 (D-75), which American value does each of those give in a local pronunciation? Found in M2's planning. | Each keeps its own vowel in a local pronunciation (ær as æɹ, ʌr as ʌɹ, and so on), decided against the saved pages. | M10 |
| O-46 | A pronunciation derived from a base word (REQ-WF-2) is labeled `derived`. Is it written in General American even when its base pronunciation keeps its vowels before ɹ (REQ-IPA-10: `local`, `self`, or from the override list), as in *Harry's* from a local ˈhæɹi? Found in M2's planning. | It keeps its base's vowels before ɹ. | M14 |
| O-52 | REQ-SRCH-2 ranks suggestions, full-text matches among them, by cost, then popularity, then length. Since D-91 the full-text read gives its matches in `entry.sort` order, and an entry has no popularity of its own: popularity belongs to keys (REQ-DB-5). Found in M4's planning. | Full-text matches follow the key matches, in the read's order. | M13 |
| O-53 | What is the context of a `person` entry from Wikipedia? `05` §3 makes it the article title ("John Smith (footballer)"); P-ENT-5 makes it the full name. With the full name, two people of one name become one entry (REQ-MRG-1). Split out of O-18 in M4's planning. | The article title, as `05` §3 says; P-ENT-5 changes to match. | M10 |
| O-54 | How does a record carry a source's own reference, such as a Wikipedia article's title (D-92)? The record format (`04` §2) has no field for it, and the merge must copy it to the source of each pronunciation. Found in M4's planning. | An optional record field `ref`, written after `detail` (REQ-REC-2); the merge copies it to the source of each pronunciation the record gives. | M10 |
| O-83 | A suggestion shows its key's display text, which REQ-IDX-4 takes from the key's first entry in `sort` order (REQ-IDX-3: kind, then spelling by code point). An apostrophe or a period sorts before every letter, so in the first dictionary 3,102 keys display an apostrophe form although a plain spelling shares the key: "is" shows *i's*, "were" *we're*, "its" *it's*, "as" *a.'s*, and "james" *james'*, a word that sorts before the name *James*. M13's suggestions would show those. Found in R1's planning, December 15, 2026. | The display text is the spelling of the key's entry with the fewest characters that the search key drops (apostrophes, periods, spaces, hyphens), then the first in `sort` order: "is" shows *is*, "james" *James*. | M13 |
| O-87 | Characters that folding and the text checks do not settle: (a) invisible format characters (U+200B, U+FEFF, a leading combining mark) pass REQ-REC-3, which names control characters only, and the merge key keeps them, so *Koch* and *Koch*+U+200B become two entries; (b) the ʻokina (U+02BB) and modifier letters such as ʾ are letters to Unicode, so *Hawaiʻi* folds to `hawaiʻi`, not `hawaii`; (c) fullwidth hyphens, commas, and slashes split a merge key but not a query; (d) "lowercase" leaves Greek final sigma apart (ΟΔΟΣ, οδος); (e) whether ǖ "contains ü" for REQ-KEY-3. Found in R1. | (a) refuse text with a format character; (b) treat the ʻokina and modifier-letter apostrophes as P-KEY-2 apostrophes; (c) fold compatibility forms before splitting; (d) and (e) leave as they are. | M10 |
| O-90 | Ranking and display for suggestions: (a) 677 keys show a word's small letters with a name's popularity ("smith" shows *smith* at 255, where the word alone has 123), which O-83's suggested rule leaves as they are; (b) P-SRCH-7 puts unrelated lists on one scale: "michael" and "smith" equal "the", "rodriguez" is above "for". Found in R1. | (a) the display text follows the entry that gives the key its popularity; (b) settle with A-11's tuning. | M13 |
| O-91 | Display and places: (a) REQ-UI-11 does not say whether original-language IPA stands between slashes; the app shows /ˈɲɔkki/, and Wikipedia's original-language IPA is often phonetic; (b) REQ-IDX-1's US place takes any region named like a state ("Tbilisi, Georgia" gets `tbilisiga`) and not "Washington, D.C.". Found in R1. | (a) no slashes on original-language IPA; (b) a US place is one whose source says it is in the US. | M10 |
| O-92 | Gaps in `06` that the code fills sensibly: no row in the states table for while the dictionary opens (the code shows progress and disables search); no IDs for the flow tests of §8 (the code names flow test 1 `REQ-UITEST-1`); no requirement for the "Nothing" state; P-FB-1 does not say what a character is (the code counts them as a reader sees them, as P-ENT-6 does); several windows on iPad. Found in R1. | Write each into `06` as the code does it, with one field and content area for each window (R1-24). | M13 |
| O-93 | Rank and confidence disagree: Misaki silver is rank 6 with confidence 0.60, AmEPD and CMUdict ranks 8 and 9 with 0.75, and REQ-MRG-3 orders by rank, so in 1,180 entries a silver-only form is "Common US" ahead of a better-supported one (*Carlos* /ˈkɑɹloʊz/, *Colin* /ˈkɑlɪn/). Also, `generated` counts as a family, so Moby and an AI answer that agree get 0.90. Found in R1. | Settle with the evaluation (P-SRC, A-16). | M19 |
| O-94 | An AI answer that carries `local`, `self`, or `original` keeps that label (REQ-MRG-4, REQ-MRG-7), so it is not labeled `ai` and the app shows no warning (REQ-UI-12), though REQ-GEN-7 says generated answers are labeled `ai`. Found in R1. | A pronunciation whose only source is `generated` is labeled `ai` whatever it carries, and an original-language one gets the warning too. | M20 |
| O-102 | A capitalized word or an initialism shares one entry with a lowercase word of another sound, because the merge key ignores case (REQ-KEY-4): today *us* shows "Also heard ˌjuˈɛs" (*US*) and *job* "Also heard dʒoʊb" (*Job*), which D-131 accepted for about a dozen words. Wiktionary adds 171 such spellings (*SOB* and *sob*, *XOR* and *xor*, *Genoa* and *genoa*). Found in M9's planning. | Decide with the full dictionary: for example, a spelling in capitals only, or a capitalized one, joins a lowercase word's entry only when they share a pronunciation. | R2 |

## Settled by the evaluation

The evaluation (REQ-EVAL-5) settles these in M19. Their current
defaults are in `docs/spec/00-parameters.md`.

| Question | Current default |
|---|---|
| Does Wiktionary or CMUdict rank higher in the merge? | Wiktionary (P-SRC) |
| What are the confidence values? | P-CONF |
| Which on-phone answer is shown first, and is Apple's on-phone model good enough to switch on? | The small model first; Apple's model off until it passes (P-FB-3, P-FB-4) |
| Is swift-bart-g2p accurate enough? | If not, DeepPhonemizer is the second candidate |
| How accurate is the bulk generator? | Unmeasured. The owner sees the figure before a bulk run (REQ-GEN-9) |
