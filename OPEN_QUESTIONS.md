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
| O-5 | Which word frequency list gives words their popularity (P-SRCH-7)? Its license must fit CC BY-SA 4.0. | M7 |
| O-6 | Where is the repository hosted, and when does it become public? The dictionary must be publicly available (REQ-LIC-3), and the host's Git LFS limits apply (O-11). | M7 (the host, before the first dictionary commit); M15 (the address About links to); M22 (public) |
| O-8 | Which contact address goes in the pipeline's User-Agent for Wikipedia (REQ-SRC-4)? | M10 |
| O-20 | How often is a rebuilt dictionary committed? Every changed copy adds its full size, up to 150 MB, to Git LFS storage (D-30, O-11). The plan commits one in M7 and M12, after M19's rebuild, and in M22. | M7 |
| O-21 | What is the app's icon, and does the app get a visual design beyond the system's look (an accent color, the type used for IPA and respellings)? The spec gives structure only. | M21 |
| O-23 | Who verifies the answers of the evaluation set, and against what (REQ-EVAL-1)? At least 300 items each need a checked pronunciation and a note of where it was checked. | M18 |
| O-24 | What goes in the first override list, and who checks each line? The spec requires every line to be hand-checked but names no first entries. The design notes proposed Massachusetts towns and current slang. | M12 |
| O-25 | How much of the bulk run belongs to version 1? By the design notes' coverage figures, the lists of P-GEN-5 lack on the order of 100,000 spellings, which is about 500 chunks on the weekly limit (D-35). | M20 |
| O-30 | Should speech come back through a service the user holds a key for? The system voice cannot speak IPA (D-70). Of the providers M23 plans: Claude has no speech output; OpenAI's speech models take no IPA and shut down on January 6, 2027; Gemini's speech model is in preview and its IPA support is unconfirmed. Google Cloud Text-to-Speech documents IPA input but needs a Google Cloud key. Checked December 12, 2026. Whatever is chosen must pass the 20-word test of REQ-UI-21. | M23 |

## Facts to check

| ID | Question | Needed by |
|---|---|---|
| O-11 | What are the host's Git LFS storage and bandwidth limits for a file of up to 150 MB per data release (D-30)? | M7 |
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
| O-16 | Where does the lookup flow live (`07` §1 and §5), and how is it unit-tested? `02` §1 assigns it to no component. It needs the reader, the matcher, the engines, and the saved answers, and the coverage floor covers packages only (REQ-DEV-6). | In `PronounceKit`, written against small protocols that `PronounceStore` and `PronounceFallback` fulfill, so that it is tested on the Mac with stubs. The other choice is a package of its own. Since M0's planning, the flows of `06` §8 are tested there too, below the screen (D-59), and the gate needs no simulator (D-56), which rules out unit tests in the app target. | M8 |
| O-19 | The nine test lists behind the coverage table (REQ-OUT-3) are not in the repository. Three were made by hand or cut from other data (54 slang terms, 81 loanwords, 511 Massachusetts place names), and the word list behind "top 10,000" and "top 100,000" is not named. | The owner supplies the December 11 lists if they still exist. Otherwise the table is rebuilt from lists named in the manifest, and each difference from the design notes is explained. | M7 |
| O-26 | REQ-SRCH-1 shows "plain prefix matches read from the database" until the key list is loaded, but `04` §4 offers its reads "and no others", and none finds keys by prefix. The full-text read cannot stand in: its table leaves out one-word entries without a context (REQ-DB-6). M4's planning left it for M13, at the owner's choice (December 13, 2026). | A fifth read: the search keys that start with given text, most popular first. | M13 |
| O-45 | `03` §3.4's Wikipedia reader merges sounds before ɹ itself (ær, ɛr, ɛər to ɛɹ; ʌr to ɝ; ɪr, ɪər to ɪɹ; ʊr, ʊər to ʊɹ), and Wikipedia is where the label `local` comes from ("locally"). Under REQ-IPA-10 (D-75), which American value does each of those give in a local pronunciation? Found in M2's planning. | Each keeps its own vowel in a local pronunciation (ær as æɹ, ʌr as ʌɹ, and so on), decided against the saved pages. | M10 |
| O-46 | A pronunciation derived from a base word (REQ-WF-2) is labeled `derived`. Is it written in General American even when its base pronunciation keeps its vowels before ɹ (REQ-IPA-10: `local`, `self`, or from the override list), as in *Harry's* from a local ˈhæɹi? Found in M2's planning. | It keeps its base's vowels before ɹ. | M14 |
| O-52 | REQ-SRCH-2 ranks suggestions, full-text matches among them, by cost, then popularity, then length. Since D-91 the full-text read gives its matches in `entry.sort` order, and an entry has no popularity of its own: popularity belongs to keys (REQ-DB-5). Found in M4's planning. | Full-text matches follow the key matches, in the read's order. | M13 |
| O-53 | What is the context of a `person` entry from Wikipedia? `05` §3 makes it the article title ("John Smith (footballer)"); P-ENT-5 makes it the full name. With the full name, two people of one name become one entry (REQ-MRG-1). Split out of O-18 in M4's planning. | The article title, as `05` §3 says; P-ENT-5 changes to match. | M10 |
| O-54 | How does a record carry a source's own reference, such as a Wikipedia article's title (D-92)? The record format (`04` §2) has no field for it, and the merge must copy it to the source of each pronunciation. Found in M4's planning. | An optional record field `ref`, written after `detail` (REQ-REC-2); the merge copies it to the source of each pronunciation the record gives. | M10 |
| O-70 | D-102 makes every Misaki gold key that starts with a capital and has a small letter a `name`, so *I'm*, *I'll*, *I've*, *A's*, *Afro-Cuban*, *Anglo-French*, and proper adjectives such as *Polish* and *English* are names. Is that wanted? Found in M6's planning, on the real records. | Review in R1 with the first dictionary at hand: perhaps a key with an apostrophe right after one capital, or a hyphenated compound, stays a `word`. | R1 |
| O-71 | Does every English Wiktionary headword count as "a case-aware source has that spelling" in REQ-IMP-5, even one without a pronunciation? With Misaki gold as the only case-aware source, the name lists make up to 2,800 word forms names (*acres*, *woods*, *dies*), because gold lacks many plurals; Wiktionary lists them as words. Raised in M6's planning, where the owner kept A-9 as written and asked for this follow-up (December 13, 2026). | Yes: the Wiktionary importer also yields its English headwords by case and kind, and REQ-IMP-5 counts them as evidence. | M9 |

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
