# The pronunciation app: spec

This folder is the source of truth for what version 1 is (D-12). It was
written on December 12, 2026 from the design notes
(`docs/design-notes.md`) and the owner's decisions that day. Where the
design notes differ, this spec is right.

The app: the user types a word or a name and sees how to say it, as IPA
(/ˈpibədi/) and as a plain-letter respelling (PEE-buh-dee). American
English first.

## How to read it

| File | What it holds | IDs defined there |
|---|---|---|
| `00-parameters.md` | Every chosen value: versions, ranks, limits, thresholds | `P-*` |
| `01-requirements.md` | Product requirements, the decision log, assumptions, what is out of scope | `REQ-PROD`, `D-*`, `A-*` |
| `02-architecture.md` | Components, repository layout, the quality gate | `REQ-ARCH`, `REQ-DEV` |
| `03-pronunciation.md` | Folding, the IPA symbol set, conversions, syllables, respelling | `REQ-KEY`, `REQ-IPA`, `REQ-CONV`, `REQ-SYL`, `REQ-RSP` |
| `04-data-model.md` | Entries, the record format, the dictionary file, the phone's own data | `REQ-ENT`, `REQ-REC`, `REQ-DB`, `REQ-READ`, `REQ-USR` |
| `05-pipeline.md` | Sources, importers, the merge, the build | `REQ-PIPE`, `REQ-SRC`, `REQ-IMP`, `REQ-MRG`, `REQ-IDX`, `REQ-OUT` |
| `06-app.md` | Screens, results, states, the audio test (audio is not in version 1), accessibility | `REQ-UI`, `REQ-A11Y`, `REQ-UITEST` |
| `07-lookup-fallback.md` | The lookup flow, typo-tolerant search, word forms, the models | `REQ-FLOW`, `REQ-SRCH`, `REQ-WF`, `REQ-FB`, `REQ-SAVE` |
| `08-ai-answers-evaluation.md` | Valid AI answers, bulk generation, the evaluation, the server and the cloud model that were set aside | `REQ-ANS`, `REQ-GEN`, `REQ-EVAL` |
| `09-licensing-privacy.md` | Licenses, credits, privacy, security | `REQ-LIC`, `REQ-PRIV`, `REQ-SEC` |

Start with `01`. Read `00` whenever a rule cites a `P-` value.

## Conventions (binding)

- **IDs.** `REQ-<AREA>-<n>` is a requirement. `D-<n>` is a decision the
  owner made. `A-<n>` is an assumption the spec's author made. `P-<AREA>-<n>`
  is a parameter. `O-<n>` is an open question in `OPEN_QUESTIONS.md`. An
  ID is never reused or renumbered.
- **Requirement IDs are the definition of done.** Cite them in a code
  comment where a rule is enforced, in test names, and in commit
  messages.
- **Parameters.** `00` wins over every other file for a value. Code
  never inlines one.
- **Assumptions are provisional.** Keep what depends on one easy to
  change.
- **Changing the spec.** Only the owner decides. A change adds a dated
  `D` row, updates the rule it affects, and adds a line to the change
  log below.
- **Gaps.** If the spec is silent, wrong, or contradicts itself: stop,
  add an `O` entry, and ask the owner. Do not fill the gap from general
  practice or from the design notes.
- **Spelling.** U.S. English in code, comments, and documents.

## Glossary

| Term | Meaning |
|---|---|
| Spelling | A word or name as written and displayed, such as "Peabody". |
| Search key | A spelling folded loosely, so that what is typed finds it (`03` §1). |
| Merge key | A spelling folded strictly, to decide whether two sources mean the same spelling. |
| Entry | A spelling in a context: one thing the spelling can name. |
| Kind | What sort of thing an entry is: a word, a name, a place, a person, an organization, or a topic. |
| Context | What an entry refers to, such as "Peabody, Massachusetts". Empty for a plain word or name. |
| Pronunciation | One way of saying an entry, stored as IPA with a label, sources, and a confidence. |
| American English IPA | The symbol set and writing rules of `03` §2. |
| Original-language pronunciation | How a loanword or foreign name is said in its own language. IPA only. |
| Respelling | The plain-letter form, such as PEE-buh-dee. Made from the IPA when shown, never stored. |
| Label | What a pronunciation is: common, also heard, local, a person's own, original, derived, an AI answer, or a guess. |
| Source | Where a pronunciation came from. Sources are ranked. |
| Source family | Sources that are not independent, such as CMUdict and AmEPD. |
| Dictionary | The one database file shipped in the app. |
| Override list | Hand-written, hand-checked entries. The highest-ranked source. |
| Record | The JSON form of an entry that tools exchange (`04` §2). |
| Small model | The pronunciation model bundled in the app. |
| Apple's on-phone model | Apple's language model on the device. |
| Guess | A pronunciation from a model on the phone. |
| AI answer | A pronunciation from Claude, generated in bulk and shipped in the dictionary. |
| Bulk generation | Answering many missing words ahead of time and shipping the answers in the dictionary. |
| Canary | A word with a known pronunciation, hidden in a bulk chunk to check the generator. |
| Derived | A pronunciation built by rule from known words. |
| The gate | The one command, `make check`, that defines "green". |

## Change log

| Date | Change |
|---|---|
| 2026-12-12 | First version. The file planned as `08-server.md` became `08-ai-answers-evaluation.md` after decision D-28. |
| 2026-12-12 | D-42 to D-45 added: the power gate, when the owner's approval is required, notifications, and when the milestone commands are set up. |
| 2026-12-12 | D-46 to D-48 added with the milestone plan: the order of the milestones (answering O-2), the commands' efforts, and commits on `main`. `02` §3 no longer calls `PLAN.md` unwritten. |
| 2026-12-12 | D-49 and D-50 added: version 1 has no cloud model and no Settings switch for Apple's models. REQ-FB-4, P-VER-4, P-CONF-6, and A-20 are withdrawn. Updated to match: REQ-PROD-6 and -8; P-FB-2 to -4 and P-EVAL-4; REQ-USR-5; REQ-UI-16 and -18, the Guessing state, and UI smoke test 5; REQ-FLOW-7, REQ-FB-3 and -6 to -8, and REQ-SAVE-2; REQ-EVAL-2, -4, and -5; REQ-PRIV-2; the glossary. What was dropped is recorded in `08` §4. |
| 2026-12-12 | D-51 to D-62 added in M0's planning: the doc-comment checker on swift-syntax (D-51); how a test is named for an ID (D-52); the linters' rule sets and the code layout (D-53, D-54); what "every declaration" covers (D-55); no UI tests in the gate, which overturns D-40 (D-56), and flow tests below the screen in their place (D-59); the `PronounceGate` package (D-57); the SwiftLint pin and the gate's version check (D-58); `make check` in parallel lanes, which settles A-19 (D-60); the `LICENSE` copyright line (D-61); the `licenses/` folder (D-62). P-VER-9 now pins SwiftLint; P-VER-11, P-VER-12, and P-DEV-7 are new; P-DEV-2 is withdrawn. Updated to match: `02` §1 and §3, REQ-ARCH-3, REQ-DEV-2 to -6 and -10, `06` §8, and `09` §2. |
| 2026-12-12 | D-63 added while M0 was built: SwiftLint's analyzer rules run in the gate, on a full rebuild in lanes of their own. REQ-DEV-2 updated to match. |
| 2026-12-12 | D-64 to D-68 added in M1's planning: the audio test's 20 words, its devices, and when the owner listens (D-64); A-14's pass mark confirmed (D-65); where snapshots are kept, answering O-7 (D-66); the VOA and Say How? snapshot taken now, pages only (D-67); what M1 does if swift-bart-g2p fails on iOS 18 (D-68). Updated to match: REQ-UI-21, with the new table 6.1 in `06`, and REQ-SRC-2. |
| 2026-12-12 | D-69 added while M1 was built: table 6.1 swaps ten common words for names that a voice reading the spelling gets wrong, still covering every sound of `03` §2. This amends D-64. |
| 2026-12-12 | D-70 added while M1 was built: audio failed its test on both iOS versions, with the IPA attribute and with SSML, so audio leaves version 1 (D-15). REQ-UI-22 is removed; `06` §6 keeps the test as the record; REQ-PROD-9 and the out-of-scope list in `01` §4 updated to match. M1's other checks are recorded as notes on P-VER-6, P-VER-7, and P-VER-8, answering O-9 and O-13 (`docs/early-checks.md`). |
| 2026-12-12 | D-71 added: bring your own key for AI answers comes after version 1, as M23 with the review R5. Version 1's rules stand until M23 changes them. The out-of-scope list in `01` §4 mentions it; speech through the same key is O-30. |
| 2026-12-12 | D-72 to D-83 added in M2's planning: folding in either case, and apostrophes first in the merge key (D-72); which characters are spaces and hyphens, in the new P-KEY-5, and empty tokens dropped (D-73); A-3 and A-5 confirmed (D-74); A-4 confirmed, except that local, own, and override pronunciations keep the vowel their source gives before r, in the new REQ-IPA-10, at the owner's request (D-75); where a stress mark blocks a row of table 2.1 (D-76); REQ-SYL-4 for the respelling only (D-77); a primary stress required in two or more syllables (D-78); what `normalize` rejects and repairs (D-79); REQ-SYL-4 never takes ɹ (D-80); "rr" for a kept short vowel before r (D-81); the characters of an original-language pronunciation (D-82); its length as the new P-ENT-6 (D-83). Updated to match: REQ-KEY-1 and -3 to -5, REQ-IPA-2 and -6 to -9, the note under table 2.1, REQ-SYL-4, REQ-RSP-5, P-KEY-1, P-KEY-3, and A-3 to A-5. |
| 2026-12-12 | D-84 to D-88 added in M3's planning: the entry model, the record format, the comparison of REQ-MRG-2, and the checks of a valid answer live in `PronounceKit`, answering O-15 (D-84); the new parameter P-CONV-1, in the new `00` §12, holds the most readings of a General IPA string, answering O-41 (D-85); the record writer's layout, the new REQ-REC-2, answering O-47 (D-86); the record reader's strict checks, the new REQ-REC-3, answering O-48 (D-87); A-1, A-2, and A-6 confirmed, with A-6 checked in M5 (D-88). Updated to match: `02` §1, `03` §3.1, the opening of `04`, REQ-ANS-5, and A-1, A-2, and A-6. |
| 2026-12-13 | D-89 to D-94 added in M4's planning: GRDB pinned to its 7.12 line (D-89); the full-text table indexes folded words, answering O-29 (D-90); full-text matches in `sort` order, answering O-17 (D-91); the new column `pron_source.ref` for a source's own reference, such as a Wikipedia article's title, answering O-18 (D-92); opening the dictionary reads `meta`, answering O-50 (D-93); the same bytes for the same SQLite version, answering O-49 (D-94). Updated to match: P-VER-7; REQ-ENT-3; the schema of `04` §3, REQ-DB-6 and -7, and the new REQ-DB-10; REQ-READ-1 and -3, and the new REQ-READ-5; REQ-PIPE-2. O-26 waits for M13, at the owner's choice. |
| 2026-12-13 | D-95 to D-103 added in M5's planning, the last six from reading the real AmEPD and Misaki files: swift-argument-parser pinned to its 1.8 line (D-95); the name lists from the 2020 Census, last names and first names, answering O-55 (D-96); the manifest's `date`, answering O-51 (D-97); AmEPD's part-of-speech tags mapped, with five new tags, answering O-57 (D-98); AmEPD's name marks read, answering O-58 (D-99); AmEPD's rows for other varieties of English skipped, answering O-59 (D-100); records from sources that are not case-aware written as words in small letters, answering O-56 (D-101); Misaki gold's names need a small letter, answering O-60 (D-102); a Misaki tagged value equal to `DEFAULT` adds no tag, answering O-61 (D-103). Updated to match: P-VER-9, P-ENT-3, A-9, REQ-SRC-1, the list paragraph of `05` §2, REQ-IMP-5, the `misaki_gold`, `misaki_silver`, and `amepd` rows of `05` §3, REQ-DB-2, and `09` §2. |
| 2026-12-13 | D-104 and D-105 added after M5, at the owner's request: `/go` and `/go-review` stop and name the right command instead of handing an item over; every question to the owner stands on its own, with plain context, the technical facts, and every ID explained. |
| 2026-12-13 | D-106 to D-114 added in M6's planning, after the merge's rules were measured on the real records: an entry's spelling when its best source gives two (D-106) or when no source gives capitals, with names capitalized by the new P-ENT-7 (D-107); how a spelling is found in the name lists (D-108); A-9 confirmed, with a follow-up for M9 as O-71 (D-109); the layout of a note (D-110); `common` for the first pronunciation without a label (D-111); the details of the comparison (D-112); the detail and popularity of a name in both lists (D-113); the merge's other readings (D-114). Updated to match: REQ-ENT-6, REQ-IMP-5, REQ-MRG-1 to -9, REQ-IDX-1 to -3, A-9, and P-ENT-7. O-70, on the names D-102 makes, waits for R1. |
| 2026-12-13 | D-115 to D-123 added in M7's planning: the word frequency list is wordfreq's English list, answering O-5 (D-115); the coverage table uses the design notes' own lists, traced in planning, answering O-19 (D-116); the `source` table's rows, the lists the merge uses included, answering O-72 (D-117); what a disagreement between sources is, answering O-73 (D-118); what the fixture dictionary is built from, answering O-74 (D-119); `PronounceStore`'s whole-file check besides its reads, answering O-75 (D-120); the repository on GitHub, private until the release, with GitHub's Git LFS limits, answering O-6 and O-11 (D-121); a rebuilt dictionary committed by every milestone that rebuilds it, answering O-20 (D-122); the fixture's own small manifest, answering O-76, found after D-119 (D-123). Updated to match: REQ-SRC-1, the list paragraph of `05` §2, the `fixture` command, REQ-OUT-2 to -4, the opening of `04` §4, REQ-DB-9, P-SRC, the layout of `02` §3, and `09` §2. |
| 2026-12-13 | D-124 to D-130 added in M8's planning, after the shared cards and the order were measured on the first dictionary: the lookup flow, the state behind each screen, and the result cards live in a new package, `PronounceFlow`, answering O-16 (D-124); when a word and a name share a card and what it shows, answering O-77 (D-125); every pronunciation shows its sources, flagged and checked ones included, answering O-78 (D-126); REQ-FLOW-4's order stands, answering O-79 (D-127); A-18 confirmed, with what the content area shows while the user types before M13, answering O-81 (D-128); how the label `original` names its language, answering O-80 (D-129); the screen texts the spec did not give, answering O-82 (D-130). Updated to match: `02` §1 (a row for `PronounceFlow`), REQ-ARCH-2, `02` §3, and REQ-DEV-6; the introduction of `06`, REQ-UI-5 and -9 to -12, the states table, and `06` §8; the introduction of `07` and REQ-FLOW-4; P-ENT-2; and A-18. |
| 2026-12-15 | D-131 and D-132 added in R1's planning, after the names were measured on the first dictionary: a Misaki gold name stays a name only when a Census name list has its spelling, and never when a capital, an apostrophe, and a small letter start it, answering O-70 (D-131); R1 runs as six reviewers at once, one for each area, and every finding is reproduced before it enters the report (D-132). Updated to match: REQ-IMP-5 and the `misaki_gold` row of `05` §3. O-83, on the display text of a search key, was added for M13. |
| 2026-12-15 | D-133 to D-136 added when R1's report was answered: Misaki and ARPAbet read hw as w (D-133); only a primary stress stops REQ-SYL-2 in the respelling (D-134); table 2.1 gains ɝɹ, ɚɹ → ɝ, ɚ before no vowel (D-135); four wordings for R1's fixes (D-136). Updated to match: `02` §1, `03` §3.2, §3.3, table 2.1, REQ-SYL-2, REQ-MRG-4, -7, -8. O-84 to O-94 were added from R1's findings. |
| 2026-12-15 | D-137 added while R1's fixes were made: D-134 applies only after a stressed vowel, and its *tourism* example is corrected. REQ-SYL-2 updated to match. |
| 2026-12-15 | D-138 added at the end of R1: Xcode 27.3 in P-VER-5 and P-VER-12. |
| 2026-12-15 | D-139 to D-153 added in M9's planning, after the Wiktionary dump of October 1, 2026 was downloaded and measured: the dump and its pin (D-139); A-7's details, answering O-95 (D-140); British-style transcriptions, answering O-96 (D-141); parts of speech as tags only where sounds differ, and affixes skipped, answering O-97 (D-142); six rows of the General IPA table (D-143); Wiktionary's proper nouns as names by the Census or by Wiktionary's own given names and surnames, answering O-98 (D-144); Wiktionary as evidence only through its records, answering O-71 against its suggested answer (D-145); capitals by evidence, the pronoun I, and hyphens kept at the ends of a merge key, answering O-89, whose part (a) the owner first approved and then withdrew (D-146); parts of speech in a note only beside another pronunciation, answering O-88 (D-147); A-8 confirmed with its link narrowed to the same word in the first etymology, classical languages included, answering O-99 to O-101 (D-148 to D-150); original-language codes and characters, answering O-86 (D-151); and the small IPA rules of O-84 and O-85 (D-152, D-153). Updated to match: A-7 and A-8; the `wiktionary` row of `05` §3, REQ-IMP-5, REQ-MRG-6 to -8, and REQ-OUT-2; REQ-KEY-4 and its test vectors, REQ-IPA-1, REQ-IPA-8, `03` §3.1, and `03` §6; REQ-REC-3; P-ENT-6 and P-CONV-1. O-102, on capitalized words that share an entry with a lowercase word of another sound, was added for R2. |
| 2026-12-15 | D-154 to D-168 added in M10's planning, after a sample of 2,035 Wikipedia leads was fetched and measured: the User-Agent's contact, answering O-8 (D-154); the snapshot as one compressed file pinned by its date and hash, answering O-103 (D-155); SwiftSoup pinned to its 2.15 line to clean the HTML inside wikitext (D-156); a Wikipedia person's context is the article's title, answering O-53 (D-157); the record field `ref`, answering O-54 (D-158); the card's line linking each article, answering O-105 (D-159); a Wikipedia name has no context or detail, answering O-104 (D-160); `{{IPAc-en}}`'s variants, partial forms, six stress tokens, and `nbsp`, answering O-106 (D-161); which `{{IPA}}` templates are read, answering O-107 (D-162); a local pronunciation keeps ær and ʌr, answering O-45 (D-163); the ʻokina folds as an apostrophe and invisible format characters are refused, answering O-87 (D-164); REQ-IMP-4's table of first letters and its three additions, answering O-108 (D-165); a template in an infobox field takes the lead's first bold term, answering O-109 (D-166); A-21 confirmed for Wikipedia, with the kinds of table 3.2, answering O-110 (D-167); no slashes on original-language IPA, and D-114's US places unchanged, answering O-91 (D-168). Updated to match: P-VER-9, P-ENT-5, P-KEY-2, and P-CONV-1; `03` §3.4 and §7; the record table, REQ-REC-2, and REQ-REC-3 in `04` §2; REQ-IMP-4 with the new table 3.1, the `wikipedia` row with the new table 3.2, REQ-MRG-2, and REQ-OUT-2 in `05`; REQ-UI-11 and REQ-UI-13; and A-21. |
| 2026-12-15 | D-169 to D-180 added in M11's planning, after M1's VOA and Say How? pages and Moby's file (downloaded then) were read in full and measured: REQ-IMP-4's whole name fits only a pronunciation with at least as many words, which changes 3,264 Wikipedia pronunciations, answering O-111 (D-169); M1's two archives are the pinned snapshots, never downloaded again, answering O-112 (D-170); VOA's capitals, answering O-113 (D-171); A-21 confirmed for VOA, with names of two or three words without a comma as persons, answering O-114 (D-172); VOA's key fixed against its pages, answering O-115 (D-173); seven readings shared by the two respelling keys, answering O-116 (D-174); hw as w in both, and j and hu for w in table 3.1, answering O-117 (D-175); Say How?'s and VOA's names and contexts, with a surname of several words as one candidate, answering O-118 (D-176); VOA's third-party material, answering O-119 (D-177); Moby's file in Mac Roman, answering O-14 (D-178); Moby's key fixed against its file, answering O-120 (D-179); Moby's capitalized headwords decided as Misaki gold's, answering O-121 (D-180). Updated to match: `03` §3.5 and §3.6; the `fetch` command, REQ-IMP-4, table 3.1, REQ-IMP-5, and the `sayhow`, `voa`, and `moby` rows of `05`; the VOA row of `09` §2; and A-21. |
| 2026-12-16 | D-181 to D-184 added in M12's planning, after the Massachusetts places and the most popular disagreements of M11's dictionary were measured: the first override list, about 100 lines of Massachusetts towns and fixes for the worst errors, answering O-24 (D-181); each line checked by the agent against two independent published sources, the list approved by the owner, and the sources kept in `data/overrides-sources.tsv`, answering O-24 (D-182); the override list's manifest entry, with the manifest's date moving whenever the list changes, answering O-123 (D-183); a town's line labeled `local` and written with its r's (D-184); the owner's approval of the first list, 71 lines, after it was checked (D-185). Updated to match: REQ-SRC-1 and the `override` row of `05` §3, the layout of `02` §3, and `09` §2. O-122, on wrong pronunciations that the override list cannot remove, was added for R2. |
