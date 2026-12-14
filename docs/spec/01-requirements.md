# 01 — Requirements, decisions, assumptions

Status: **version 1 baseline**, written December 12, 2026 from the design
notes and the owner's answers that day.

## 1. Product requirements (REQ-PROD)

| ID | Requirement | Detail |
|---|---|---|
| REQ-PROD-1 | The user types a word or a name and sees how to say it in two forms: IPA, such as /ˈpibədi/, and a plain-letter respelling with the stressed syllable in capitals, such as PEE-buh-dee. | `03` |
| REQ-PROD-2 | The app covers ordinary English words, including words whose pronunciation depends on meaning; slang; place names in their context; people's names in their context; and loanwords. | `05` |
| REQ-PROD-3 | The basic unit is a spelling in a context. One spelling can have many entries, and one entry many labeled pronunciations. A search shows every match, grouped by context. | `04` §1, `06` §3 |
| REQ-PROD-4 | A loanword shows both its American English pronunciation and its original-language one, each labeled. Only the American one has a respelling. | REQ-ENT-7 |
| REQ-PROD-5 | Every pronunciation records its sources and a confidence. The app shows where an answer came from and flags the weak ones. | REQ-UI-12 |
| REQ-PROD-6 | The whole app works with no network: the dictionary, suggestions, typo correction, respelling, and the models on the phone. | REQ-FLOW-7 |
| REQ-PROD-7 | Search forgives typos and predicts what is being typed. | `07` §2 |
| REQ-PROD-8 | A word the dictionary lacks is answered by a model on the phone, and the answer is labeled as a guess. | `07` §4 |
| REQ-PROD-9 | Version 1 has recent searches, favorites, and copy and share. It has no audio: audio failed its test (D-70). | `06` |
| REQ-PROD-10 | The app has no account, no server, and no analytics. | `09` §3 |
| REQ-PROD-11 | All sources are merged once, when the dictionary is built. | `05` §4 |
| REQ-PROD-12 | The app credits every source, and the dictionary is published under CC BY-SA 4.0. | `09` |

## 2. Decision log

Decisions made by the owner. Only the owner changes one, with a new
dated row; an old row is never rewritten.

| ID | Decision | Date |
|---|---|---|
| D-1 | American English first. Other accents come later. | before Dec 12, 2026 |
| D-2 | iOS now, on iPhone and iPad. Android possibly later. | before Dec 12, 2026 |
| D-3 | Minimum iOS 18. The Apple LLM path is active only on iOS 26 and later. | Dec 11, 2026 |
| D-4 | Free and open source wherever possible. | before Dec 12, 2026 |
| D-5 | Swift only, for the app and the data pipeline. Not used: Python, Rust, MisakiSwift, eSpeak NG. | Dec 11, 2026 |
| D-6 | A respelling uses plain letters only, writes schwa as "uh", and puts the syllable with primary stress in capitals. | before Dec 12, 2026 |
| D-7 | All dictionary sources are kept and merged in a fixed order. A merge discards nothing. | before Dec 12, 2026 |
| D-8 | The online fallback is Claude Haiku 5.5 behind a small server. *Replaced for version 1 by D-28.* | before Dec 12, 2026 |
| D-9 | The offline fallback is a small pronunciation model on every phone, plus Apple's built-in LLM when the phone has it. | before Dec 12, 2026 |
| D-10 | An LLM fallback is part of version 1. | before Dec 12, 2026 |
| D-11 | The bundle identifier is `io.github.advskel.pronunciationdict`. | Dec 11, 2026 |
| D-12 | The spec in `docs/spec/` is the source of truth. The old plan is archived as `docs/design-notes.md`. The name `PLAN.md` is reserved for the milestone plan. | Dec 12, 2026 |
| D-13 | The spec is ten short numbered files with requirement IDs. | Dec 12, 2026 |
| D-14 | Version 1 includes recent searches, favorites, copy and share, and "suggest a fix". *"Suggest a fix" removed by D-34.* | Dec 12, 2026 |
| D-15 | Version 1 speaks pronunciations aloud, on condition that an early test shows IPA speech works on iOS 18 and on the current iOS. If the test fails, audio leaves version 1 and nothing else changes. | Dec 12, 2026 |
| D-16 | The respelling style is "Readable": short vowels are i, e, u in closed syllables and ih, eh, uh in open ones; the "eye" sound is "y" after a consonant and "eye" alone; an s that ends a syllable right after a vowel is "ss". | Dec 12, 2026 |
| D-17 | A respelling shows primary stress only. Secondary stress looks like an unstressed syllable. The IPA shows both. | Dec 12, 2026 |
| D-18 | A one-syllable word is respelled in capitals (KAHCH). | Dec 12, 2026 |
| D-19 | The app asks the server only on submit, after a one-time consent notice, with a Settings switch. *Replaced by D-33.* | Dec 12, 2026 |
| D-20 | GRDB is the SQLite library everywhere: the bundled dictionary, the pipeline, and the phone's own data. | Dec 12, 2026 |
| D-21 | Database code lives in a new package, `PronounceStore`, linked by the app and the pipeline. `PronounceKit` stays free of dependencies. | Dec 12, 2026 |
| D-22 | The dictionary is one database file, published as a whole under CC BY-SA 4.0. This replaces the earlier plan of a separate file for CC BY-SA rows. | Dec 12, 2026 |
| D-23 | The app target uses the Swift 6 language mode, with main-actor isolation by default. | Dec 12, 2026 |
| D-24 | Wikipedia's lead pronunciations are fetched through the Wikipedia API, and the raw responses are kept as a dated snapshot. The full dump is not used. | Dec 12, 2026 |
| D-25 | GovTrack is not a source. Its repository has no license and its site terms restrict reuse. | Dec 12, 2026 |
| D-26 | `PronouncePipeline` may depend on swift-argument-parser and SwiftSoup. No other third-party package is approved for it. | Dec 12, 2026 |
| D-27 | In the merge, two pronunciations count as the same if they differ only in secondary stress or in an unstressed ɪ versus ə. The higher-ranked source's form is kept and both sources are credited. | Dec 12, 2026 |
| D-28 | Version 1 has no server and makes no Claude call from the app: "if using Claude Haiku requires a server, then drop this feature for v1." This replaces D-8 for version 1. | Dec 12, 2026 |
| D-29 | AI answers for known gaps are still generated in bulk on the Mac and shipped inside the dictionary. | Dec 12, 2026 |
| D-30 | The built dictionary file is stored in git, through Git LFS. | Dec 12, 2026 |
| D-31 | Search is typo-tolerant and predictive in version 1. It uses fuzzy matching in memory for typos, plus SQLite FTS5 to find a word inside a longer name or context. This replaces the earlier plan to add typo tolerance later. | Dec 12, 2026 |
| D-32 | Suggestions are ranked by how common a word or name is. The pipeline builds a popularity score into the dictionary. | Dec 12, 2026 |
| D-33 | A word that is not in the dictionary is answered by the small bundled model on every phone, by Apple's on-phone model on iOS 26 or later, and by Apple's cloud model (Private Cloud Compute) on iOS 27 or later if Apple grants the entitlement. Each Apple model is switched on only if it scores well enough in the evaluation. Lookups run automatically when a search is submitted, and a Settings switch turns Apple's models off. There is no consent notice, because nothing goes to our server or to Claude. This replaces D-19. *The cloud model was removed by D-49, and the Settings switch by D-50.* | Dec 12, 2026 |
| D-34 | "Suggest a fix" is not in version 1. This amends D-14. | Dec 12, 2026 |
| D-35 | Bulk AI answers are generated through the owner's Claude subscription (its weekly limits), not through paid API calls. The project holds no API key. | Dec 12, 2026 |
| D-36 | The app flags only weak answers. Dictionary answers show their sources and nothing more; AI answers and on-phone guesses carry a clear warning label; hand-checked entries carry a small "Checked" mark. | Dec 12, 2026 |
| D-37 | The quality gate checks Swift style with swift-format and SwiftLint. | Dec 12, 2026 |
| D-38 | The quality gate is as strict as the LEGO project's. Every declaration has a doc comment giving its parameters, return value, and thrown errors, including private ones and test helpers; a test named for a requirement is exempt. Tests cover at least 90% of the lines in the packages. | Dec 12, 2026 |
| D-39 | Bulk generation runs in Claude Code, always with Claude Opus 5.5 at medium effort as subagents, in chunks that are checked and committed. | Dec 12, 2026 |
| D-40 | The quality gate runs a small set of UI smoke tests on one simulator. *Overturned by D-56.* | Dec 12, 2026 |
| D-41 | The repository's code is under the MIT license. | Dec 12, 2026 |
| D-42 | Each milestone command starts with a power gate, as in the LEGO project: it does not start under 25% battery when the Mac is not charging, and otherwise keeps the Mac awake with Amphetamine until the work ends. | Dec 12, 2026 |
| D-43 | The owner's approval between planning a milestone and implementing it is required only when planning found a decision to make or setup for the owner to do. Otherwise implementation starts on its own. | Dec 12, 2026 |
| D-44 | A push notification is sent before each pause for questions and with a milestone's final report. | Dec 12, 2026 |
| D-45 | The `/prep`, `/go`, and `/go-review` commands are set up together with the milestone plan, not before it. | Dec 12, 2026 |
| D-46 | Version 1 is built in the order of `PLAN.md`: 23 build milestones (M0 to M22) and four review milestones (R1 to R4). The core logic, the dictionary file, and a first dictionary from the four simple sources come first; then a first app; then the remaining sources; then suggestions, the rest of the lookup, history, and the models; then the evaluation, bulk AI answers, and the release. | Dec 12, 2026 |
| D-47 | Each milestone command fixes its own effort: `/prep` runs at max, `/go` at medium, and `/go-review` at max. | Dec 12, 2026 |
| D-48 | Milestone commits go on `main`. M0 first fast-forwards `main` to `project-setup`. | Dec 12, 2026 |
| D-49 | Version 1 does not use Apple's cloud model (Private Cloud Compute): "on-device only for now". A word that is not in the dictionary is answered on the phone only, by the small bundled model on every phone and by Apple's on-phone model on iOS 26 or later. A later version may add answers from Claude. This amends D-33. | Dec 12, 2026 |
| D-50 | Settings has no switch for Apple's models. With no cloud model, nothing a user types leaves the phone, and iOS's own Apple Intelligence setting still turns Apple's on-phone model off. UI smoke test 5 becomes a test that Apple's answer joins the small model's guess. This amends D-33. *The UI smoke tests became flow tests below the screen by D-56 and D-59.* | Dec 12, 2026 |
| D-51 | The doc-comment checker (REQ-DEV-4) reads Swift with swift-syntax, Apple's official Swift parser. It is added as a pinned package to the gate's tools only, and never to the app. | Dec 12, 2026 |
| D-52 | A test is named for a requirement ID by a name in backticks that starts with the ID as the spec writes it, such as `` `REQ-KEY-1 the search key ignores case` ``. An ID of any kind counts: `REQ-`, `D-`, `P-`, or `A-`. | Dec 12, 2026 |
| D-53 | Every rule of swift-format and of SwiftLint is on unless it contradicts the other tool, the spec, or another rule. Each rule left off is listed in the configuration with its reason. Layout is swift-format's job. | Dec 12, 2026 |
| D-54 | Swift code is indented by 4 spaces, and a line has at most 100 columns. | Dec 12, 2026 |
| D-55 | In the doc-comment rule, "every declaration" means every declaration outside a function body: every type, extension, protocol requirement, function, initializer, property, enum case, and type alias, including overrides and a SwiftUI view's `body`. Nothing declared inside a function body needs a doc comment. | Dec 12, 2026 |
| D-56 | The gate runs no UI tests, and every test uses Swift Testing, with no exception for XCTest, the only framework Apple's UI automation runs in. The gate still builds the app, and it needs no simulator. This overturns D-40. | Dec 12, 2026 |
| D-57 | The gate's own tools (the doc-comment checker, the coverage check, and tests of the repository's rules) live in a fifth package, `Packages/PronounceGate/`. Its tool is `pronounce-gate`. The gate holds it to every rule it holds the other packages to. | Dec 12, 2026 |
| D-58 | SwiftLint is pinned at 0.65.1, and swift-format is the one inside Xcode. `make check` first checks the versions of Xcode and SwiftLint against `00`, and stops on a mismatch. | Dec 12, 2026 |
| D-59 | Each of the five flows of `06` §8 is tested one level below the screen: a Swift Testing test of the logic behind the screen, run on the Mac against the fixture dictionary and stub engines. The screen itself is checked by hand, as exact steps in the milestone's report. This amends D-50: its test 5 is such a test. | Dec 12, 2026 |
| D-60 | The gate is one command, `make check`, that runs its checks in parallel lanes, as the LEGO project's does. This settles A-19. | Dec 12, 2026 |
| D-61 | The copyright line of the `LICENSE` file is "Copyright (c) 2026 Adam Xu". | Dec 12, 2026 |
| D-62 | Third-party license texts are kept in a `licenses/` folder at the root, one plain text file for each package or source. | Dec 12, 2026 |
| D-63 | SwiftLint's analyzer rules, which need the log of a full rebuild, run in the gate, in lanes of their own: each run of `make check` rebuilds every package and the app from nothing for them. | Dec 12, 2026 |
| D-64 | The audio test (REQ-UI-21) speaks the 20 words of `06` table 6.1, chosen to cover every sound of `03` §2. iOS 18.0 is judged on the iPhone 16 simulator, and the current iOS on the owner's iPhone. The owner listens during M1's build, before its commit. | Dec 12, 2026 |
| D-65 | A-14 is confirmed: audio passes its test if at least 18 of the 20 words are right by ear on both iOS versions, spoken with the system's default US English voice. | Dec 12, 2026 |
| D-66 | Raw source snapshots are kept in iCloud Drive, in the folder `pronunciation-dict/snapshots`, one compressed archive for each snapshot. This answers O-7. | Dec 12, 2026 |
| D-67 | The VOA Pronunciation Guide and Say How? are saved now, in M1, as a one-off download: web pages only, no audio, one request a second, with the User-Agent `pronunciation-dict snapshot (one-off)` and no name or email. M11 enters the snapshot in the manifest. | Dec 12, 2026 |
| D-68 | If swift-bart-g2p does not build or run on iOS 18, M1 tries a throwaway local fix to learn what a fix would take, records it, and the owner decides later with that evidence. D-9 stands until then. | Dec 12, 2026 |
| D-69 | The audio test's words favor names that a voice reading the spelling gets wrong, so that passing shows the IPA is used. Table 6.1 replaces ten common words (Massachusetts, Des Moines, hurry, music, Paris, hero, Martha's Vineyard, Yosemite, measure, Netherlands) with Leominster, Billerica, Yarmouth, Cairo (Illinois), Saoirse, Versailles (Kentucky), Southwark, La Jolla, Mount Desert, and Baton Rouge, and gives Missouri its older local form. Every sound of `03` §2 is still covered. This amends D-64. | Dec 12, 2026 |
| D-70 | Audio leaves version 1, as D-15 provides: IPA speech failed its test (REQ-UI-21). On the iPhone 16 simulator with iOS 18.0 and on the owner's iPhone with iOS 27.2.1, the system's default US English voice said almost all of the 20 words wrong from their IPA, both with `AVSpeechSynthesisIPANotationAttribute` and with SSML's `<phoneme>` element, which the owner asked to try as well. REQ-UI-22 is removed and the test screen deleted; nothing else changes. The test and its results are in `docs/early-checks.md` §1. | Dec 12, 2026 |
| D-71 | Bring your own key for AI answers comes after version 1, as milestone M23 with the review R5. A user adds their own key for OpenAI, Anthropic (Claude), or Google (Gemini), chooses the model and effort, and the service answers words the dictionary lacks, checked like every other answer. Version 1's rules stand until M23 writes the changes and the owner approves them. Speech through the same key waits (O-30). | Dec 12, 2026 |
| D-72 | Folding replaces the letters of P-KEY-1 and P-KEY-3 in either case, so *Łódź* folds to "lodz" as `03` §7 requires. The merge key turns every apostrophe variant into `'` before its first step, so *O´Brien* merges with *O'Brien*. This answers O-32. | Dec 12, 2026 |
| D-73 | In a merge key and when a query is split into tokens, every Unicode space counts as a space, and the hyphen-minus, the Unicode hyphens and dashes, and the minus sign count as hyphens (P-KEY-5). A word of a query that folds to nothing is dropped from its tokens. This answers O-33. | Dec 12, 2026 |
| D-74 | A-3 (two foldings) and A-5 (the syllable and respelling details) are confirmed. | Dec 12, 2026 |
| D-75 | A-4 is confirmed, except that a pronunciation labeled `local` or `self`, and every pronunciation the override list gives, keeps the vowel its source gives before ɹ: the rows of table 2.1 that merge sounds do not apply to it (REQ-IPA-10). A local form such as *marry* ˈmæɹi or *hurry* ˈhʌɹi, common in parts of the Northeast, is then stored and shown. The owner asked for this after a note that A-4 also rewrote local pronunciations: local accuracy comes first. It does not change the order of an entry's pronunciations (REQ-MRG-3). This answers O-42 and O-44. | Dec 12, 2026 |
| D-76 | A stress mark blocks a row of table 2.1 where it stands after `normalize` has moved it, not where the source put it: a row is blocked exactly when its ɹ directly precedes a stressed vowel. The result is the same whatever convention a source uses for stress marks. This answers O-34. | Dec 12, 2026 |
| D-77 | REQ-SYL-4 changes only the respelling. Stress marks in the IPA stand at the syllable starts of REQ-SYL-1 to -3 and -5 (*metro* ˈmɛˌtɹoʊ). This answers O-35. | Dec 12, 2026 |
| D-78 | A pronunciation of two or more syllables has at least one primary stress; `normalize` rejects one with none. This answers O-36. | Dec 12, 2026 |
| D-79 | `normalize` rejects a stress mark with no vowel after it in its word, two stress marks before one vowel, and an empty string. It trims and collapses extra spaces and drops a dot that REQ-IPA-4 does not call for. This answers O-37. | Dec 12, 2026 |
| D-80 | REQ-SYL-4 never takes ɹ, as it never takes h, j, or w: *ˌhɪˈɹoʊ* is "hih-ROH", not "hir-OH". This answers O-38. | Dec 12, 2026 |
| D-81 | A stressed æ or ʌ directly followed by an ɹ that starts an unstressed syllable is respelled with "rr", as Wikipedia's respelling key does: *marry* ˈmæɹi is "MARR-ee" and *hurry* ˈhʌɹi is "HURR-ee". Only a pronunciation of REQ-IPA-10 can meet this case, so D-80's examples stand. This answers O-43. | Dec 12, 2026 |
| D-82 | An original-language pronunciation may contain the IPA chart's letters and diacritics, its marks for stress, length, and tone, the syllable dot, and the linking mark, with one space between words. Any other character rejects it, and the pipeline counts rejections by symbol, so the list grows from evidence, as `03` §3.1's does. This answers O-39. | Dec 12, 2026 |
| D-83 | The longest original-language pronunciation is the parameter P-ENT-6: 64 characters, counted as a reader sees them, so a letter with its marks counts once. This answers O-40. | Dec 12, 2026 |
| D-84 | The entry model and the record format (`04` §1, §2), the comparison of REQ-MRG-2, and the checks of a valid answer (`08` §1) live in `PronounceKit`. They need only Foundation, and the model engines and the word-form rules use them without a database. `PronounceStore` keeps the dictionary's schema, reader, and writer, and the phone's own data. This answers O-15. | Dec 12, 2026 |
| D-85 | A General IPA string gives at most P-CONV-1 readings through its optional parts: 4, the value `03` §3.1 already gave, now a parameter in the new `00` §12. This answers O-41. | Dec 12, 2026 |
| D-86 | The record writer writes one line in the layout of the example in `04` §2: the fields in the order of its table, `, ` and `: ` between items, `lang` and `tags` always, `context`, `detail`, and `label` only when set, and `reviewed` only when false (REQ-REC-2). The example, joined into one line, reads and writes back byte for byte. This answers O-47. | Dec 12, 2026 |
| D-87 | The record reader is strict beyond `04` §1 (REQ-REC-3). It rejects an unknown field, a null, a blank line, empty or space-padded text, a line break or control character in text, a pronunciation or tag given twice, a spelling that folds to nothing, a malformed language code, and a label that contradicts its language. It uses Foundation's JSON reader, which keeps the first copy of a key written twice. An answer's `respelling` field is removed before the record is read (REQ-ANS-5). This answers O-48. | Dec 12, 2026 |
| D-88 | A-1, A-2, and A-6 are confirmed. M5 checks A-6 against the Misaki files by listing the entries with a flap and no t in their spelling; a flap that stands for d goes back to the owner. | Dec 12, 2026 |
| D-89 | GRDB is pinned to its 7.12 line: 7.12.1 or a later 7.12 release, never 7.13 or later without a new decision. The resolved-versions files in git fix the version in use, 7.12.1 today, so a bug-fix release comes in only through an explicit update. This narrows P-VER-7. | Dec 13, 2026 |
| D-90 | The full-text table indexes folded words, not the text as displayed: each word of the spelling and of the context, split and folded as a query's tokens are (REQ-KEY-5), and also the alternate key of a word that has one (REQ-KEY-3). A query matches through its own tokens, so "lod pol" finds Łódź, Poland and "obrien" finds Conan O'Brien, which the tokenizer alone could not (checked with SQLite 3.54.0). A spelling has more than one word when it has more than one such token. The schema's text is unchanged. This answers O-29. | Dec 13, 2026 |
| D-91 | The full-text read returns its matches in `entry.sort` order alone (kind, then spelling, then context, REQ-IDX-3), not most popular first: popularity belongs to keys, not to entries. This answers O-17. | Dec 13, 2026 |
| D-92 | `pron_source` gains a text column, `ref`, that is part of its key: a source's own reference for one pronunciation, empty when the source gives none. For Wikipedia it is the article's title, so the app can link each Wikipedia pronunciation to its article (REQ-UI-13, `09` §2). A pronunciation that several articles give keeps every title (D-7). M4 adds the column and carries references in the entry model; M10's importer fills it. This answers O-18. The context of a person from Wikipedia stays open as O-53, and how a record carries the title as O-54. | Dec 13, 2026 |
| D-93 | Opening the dictionary reads `meta` once: it refuses a file of another schema version (REQ-DB-3) and keeps the other values, such as `data_version` for About (REQ-UI-20), for the app (REQ-READ-5). No separate read is added for them. This answers O-50. | Dec 13, 2026 |
| D-94 | The dictionary file has the same bytes for the same inputs and the same SQLite version. GRDB uses the SQLite inside macOS, which writes its own version into each file, so a macOS update may change the bytes. A check that a built file is up to date, such as M7's for the fixture dictionary, compares its schema and rows, not its bytes. This answers O-49. | Dec 13, 2026 |
| D-95 | swift-argument-parser is pinned to its 1.8 line: 1.8.2 or a later 1.8 release, never 1.9 or later without a new decision. The resolved-versions files in git fix the version in use, 1.8.2 today, so a bug-fix release comes in only through an explicit update. This narrows P-VER-9 for it, as D-89 did for GRDB. | Dec 13, 2026 |
| D-96 | The two name lists come from the 2020 Census, released April 14, 2026: its last names and its first names, each with a rank, public domain, and fetched from census.gov. The Census's first names replace Social Security's given names, whose site refuses scripted downloads and which give yearly birth counts, not ranks. The files are Excel workbooks, read with Apple's own frameworks and no new package. This answers O-55 and amends A-9. | Dec 13, 2026 |
| D-97 | The source manifest, `data/sources.json`, has a top-level `date` (YYYY-MM-DD), changed whenever the manifest changes, and the dictionary's `meta.data_version` copies it (REQ-SRC-1, REQ-DB-2). This answers O-51. | Dec 13, 2026 |
| D-98 | AmEPD's part-of-speech tags map to P-ENT-3: `noun` and `verb` as named; `adj`, with its forms `adj@attr` and `adj@pred`, as `adjective`; `adv` as `adverb`; `det` as `determiner`; `verb@past` as `past`. P-ENT-3 gains `pronoun`, `preposition`, `interjection`, `conjunction`, and `numeral`, for AmEPD's `pron`, `prep`, `intj`, `conj`, and `num`. This answers O-57. | Dec 13, 2026 |
| D-99 | AmEPD's name marks are read. A row whose comment marks it as a person's name (family, male, female, patronym, or nickname, alone, in a list, or with a qualifier such as family/von) becomes a `name` record, and the merge does not decide its kind again (REQ-IMP-5). A row marked as a place or a company is rejected and counted, since Wikipedia covers those things. This answers O-58. | Dec 13, 2026 |
| D-100 | AmEPD's language marks are read only to skip a row whose every mark is a variety of English other than American, such as en-GB, en-AU, en-GB-x-geordie, or Early Modern English (en-emodeng): 39 rows, skipped and counted, as Wiktionary's rows for other accents are (A-7). A row marked en, en-US, or another language is kept, because AmEPD's pronunciations are all General American and those marks name a spelling's variety or a word's origin. This answers O-59. | Dec 13, 2026 |
| D-101 | An importer of a source that is not case-aware (P-SRC) writes the kind `word` and the spelling in small letters, lowering AmEPD's capitals. The merge decides word or name again for each such record by REQ-IMP-5, except a row that AmEPD marks as a person's name (D-99). The record format is unchanged. This answers O-56. | Dec 13, 2026 |
| D-102 | In Misaki gold, a key is a `name` only when it starts with a capital letter and has a small letter (*Peabody*, *McDonald*, *O'Brien*). A key in capitals only, such as the acronym ASAP, or a single capital letter is a `word`. This answers O-60. | Dec 13, 2026 |
| D-103 | Within one Misaki key, a tagged value that reads as the same pronunciation as the `DEFAULT` value adds no tag: `DEFAULT` covers every other use, so the pronunciation stays untagged. A tag is kept only on a pronunciation that differs from `DEFAULT`'s, so *be* /bi/ is not noted "stressed". This answers O-61. | Dec 13, 2026 |
| D-104 | `/go` and `/go-review` no longer hand an item to each other. Each checks the item it is given: `/go` with a review, or `/go-review` with a build milestone, stops before the power gate and tells the owner which command to type. The efforts of D-47 stand. | Dec 13, 2026 |
| D-105 | Every question to the owner stands on its own, because the owner often reads it on a phone without the spec or the code at hand. It says in plain words what the thing is, what it is for, and why it needs deciding now; gives the technical facts and a concrete example; explains every ID it cites; and has each option say what happens and what it costs. A short paragraph of background comes before each batch (`PLAN.md` §2.0). | Dec 13, 2026 |
| D-106 | When an entry's highest-ranked case-aware source gives it in more than one spelling, the entry shows the one with fewer capital letters; then the one that source gives with the entry's first pronunciation (REQ-MRG-3); then the first in code-point order. Misaki gold gives 397 entries two spellings, mostly an acronym and a word that sound the same (*US* and *us*, *AIDS* and *aids*): they show *us* and *aids*, and *able* beats *-able* by its pronunciation. This answers O-62. | Dec 13, 2026 |
| D-107 | An entry that no case-aware source has takes the spelling of its highest-ranked source, chosen by D-106's rule when that source gives several. For a `name`, the merge writes a capital for the first letter of each word and for the letter after a prefix of P-ENT-7 (a leading O' or D', and Mc): *adams* shows as *Adams*, *o'neal* as *O'Neal*, *mcadams* as *McAdams*, and *Mac* is left alone. About 54,000 names in the first dictionary come only from sources without capitals. A word keeps its small letters. This answers O-63. | Dec 13, 2026 |
| D-108 | A spelling is looked up in the Census name lists by its search key (REQ-KEY-1), because the lists hold capital letters only (*ONEAL*, *DELACRUZ*), except that a possessive (ending in 's or s'), a clipped word (starting or ending with an apostrophe), or a spelling with a period is never found there. The same lookup decides word or name (REQ-IMP-5) and gives a name its detail (REQ-ENT-6) and its popularity (REQ-IDX-2). *o'neal* is found as ONEAL; *all's*, *bankers'*, *'bout*, and *a.m.* are not. This answers O-64. | Dec 13, 2026 |
| D-109 | A-9 is confirmed for M6 as written: the name lists tell names from words in sources without capitals. On the real records its second test makes about 54,500 spellings names, mostly real surnames, but also up to 2,800 word forms such as *acres* and *dies*, because Misaki gold, the only case-aware source before M9, lacks many plurals. M9's planning asks whether every English Wiktionary headword, even one without a pronunciation, counts as a case-aware source having that spelling (O-71). | Dec 13, 2026 |
| D-110 | A pronunciation's note lists its tags other than usages in the order of P-ENT-3, joined by ", ", then ": " and its usage texts in code-point order, joined by ", ": "noun: metal", "noun, verb", "noun, adjective: sound". A record's tags are a flat list, so the note does not claim which part of speech a usage belongs to. This answers O-67. | Dec 13, 2026 |
| D-111 | In REQ-MRG-4, `common` goes to the first pronunciation without a label, even when one labeled `local` or `self` comes before it: a place shows Local /ˈpibədi/, then Common US. This answers O-68. | Dec 13, 2026 |
| D-112 | The comparison of REQ-MRG-2 removes secondary stress marks first, then reads every ɪ in a syllable without a stress mark as ə, so *invite* ɪnˈvaɪt and ˌɪnˈvaɪt are the same, as D-27 requires. The only syllable of a one-word, one-syllable pronunciation, written without a mark (REQ-IPA-5), counts as unstressed: *to* tə and tɪ are the same (O-66). When two pronunciations that are the same have the same best source, the stored form is the first in code-point order of its IPA, as in REQ-MRG-3's last tie-break: CMUdict's *concluded* keeps kənˈkludəd (O-65). This answers O-65 and O-66. | Dec 13, 2026 |
| D-113 | A `name` entry that both name lists know has the detail "surname and given name", and its popularity comes from the better of its two ranks. This answers O-69. | Dec 13, 2026 |
| D-114 | The merge's other readings, accepted in M6's planning: records merge only when their contexts are the same text (REQ-MRG-1); more source families sort first (REQ-MRG-3); a label a source sets wins, then `ai`, then `american`, then `common` and `also`, and of two labels that sources set on one pronunciation, the higher-ranked source's is kept (REQ-MRG-4); a family's confidence is the highest of its sources' values, and `generated` counts as a family (REQ-MRG-5); original-language pronunciations are ordered among themselves as REQ-MRG-3 orders (REQ-MRG-7); `reviewed` comes from the sources alone (REQ-MRG-9); REQ-IMP-5 decides from the case-aware records, AmEPD's person-name rows, and the name lists only, never from rows it decides itself, and places each of a row's pronunciations on its own when both entries exist; a US place is a `place` whose context ends in ", " and the name of a state or "District of Columbia", and its extra key is the search key of the part before that comma followed by the postal abbreviation (REQ-IDX-1); text sorts by code point (REQ-IDX-3). A-16 stands until the evaluation tunes P-CONF (M19). | Dec 13, 2026 |

## 3. Assumptions

Defaults the spec's author chose where the design notes were silent and
the owner was not asked. They are provisional: the owner can overturn
any of them, and code should keep them easy to change.

| ID | Assumption | Where |
|---|---|---|
| A-1 | *Confirmed by D-88.* The kinds are `word`, `name`, `place`, `person`, `organization`, and `topic`. There is no loanword kind: any entry can carry an original-language pronunciation. Surname and given name are a detail of a `name` entry, not kinds. `topic` is new: a specific thing that is not a place, person, or organization. This changes the design notes' list. | P-ENT-1, REQ-ENT-6, REQ-ENT-7 |
| A-2 | *Confirmed by D-88.* Part of speech and meaning are notes on a pronunciation, not separate entries, so sources that word a meaning differently still merge. | REQ-ENT-5, REQ-MRG-6 |
| A-3 | *Confirmed by D-74.* There are two foldings: a loose search key that ignores apostrophes, hyphens, spaces, and periods, and a strict merge key that keeps them. | `03` §1 |
| A-4 | *Confirmed by D-75, except for local, own, and override pronunciations, which keep the vowel their source gives before r (REQ-IPA-10).* The stored IPA follows General American: *hurry* rhymes with *furry*, *marry* with *merry*, and tense vowels before r are written with their short partners. A one-syllable word has no stress mark, and a dot keeps apart the three sound pairs that would otherwise read as one. | REQ-IPA-4, REQ-IPA-5, REQ-IPA-10, table 2.1 |
| A-5 | *Confirmed by D-74.* The syllable and respelling rules beyond D-16: the list of legal onsets, the r-colored nuclei, "n" for ŋ before k or ɡ, and "eye" after a y sound. | REQ-SYL-2, REQ-SYL-3, REQ-RSP-4, REQ-RSP-5 |
| A-6 | *Confirmed by D-88; M5 checks it against the Misaki files.* Misaki's flap is always read as t, because in the dictionary files it never stands for d. | `03` §3.2 |
| A-7 | From Wiktionary, pronunciations tagged US or General American are taken; untagged ones only where an entry has none tagged; ones tagged for another accent never. | `05` §3 |
| A-8 | Original-language pronunciations come from the same Wiktionary extract, by following a word's borrowing link. They are added only to entries the dictionary already has. | `05` §3 |
| A-9 | *Amended by D-96: the given names come from the 2020 Census, not from Social Security. Confirmed by D-109, with a follow-up in M9 (O-71).* The 2020 Census's last names and first names tell names from words in sources without capitals, and give names their popularity. | REQ-IMP-5, REQ-IDX-2 |
| A-10 | The order of the lookup steps: inflection before typo correction, composition after it, and full-text matching for queries of several words. | REQ-FLOW-3 |
| A-11 | The search numbers: allowed edits, edit costs, the automatic-correction rule, and the popularity formula. | P-SRCH |
| A-12 | The model engines live in a fourth package, `PronounceFallback`, so the app and the evaluation run the same code and the engines are tested without a simulator. | `02` §1, REQ-FB-10 |
| A-13 | A favorite keeps a copy of its entry. The caps on recent searches and saved answers. | REQ-USR-2, P-SRCH-8, P-FB-5 |
| A-14 | *Confirmed by D-65.* Audio passes its test if 18 of 20 words are right by ear on both iOS versions. It uses the system's US English voice. | REQ-UI-21, REQ-UI-22 |
| A-15 | Bulk generation is checked with hidden canary words, in chunks of 200, with the rejection rule of P-GEN-4. | REQ-GEN-2, REQ-GEN-4 |
| A-16 | The confidence values. | P-CONF |
| A-17 | Keeping the dictionary in a public repository satisfies CC BY-SA's rule against restricting access, although the App Store copy is protected. | REQ-LIC-3 |
| A-18 | The app's shape: one search screen with a single content area, the same layout on iPad, and English only. | REQ-UI-1 to REQ-UI-4 |
| A-19 | *Settled by D-60, which keeps `make check` with parallel lanes, and by D-56, which removes the UI tests.* It was: the gate is `make check`, with parallel lanes, and its UI tests run on an iPhone 16 simulator with iOS 18.0. | REQ-DEV-1, REQ-DEV-2 |
| A-20 | *Withdrawn by D-49.* It was: Apple's cloud model is evaluated from a debug screen in the app, because it needs the app's entitlement. | |
| A-21 | The importers' rules of thumb: which part of a name a source pronounces, what kind a Wikipedia article is, and what kind a VOA entry is. | REQ-IMP-4, `05` §3 |

## 4. Out of scope for version 1

- A server, and any Claude call made from the app (D-28). What was
  planned is in `08` §4. A later version may add answers from Claude
  (D-49): answers from a service the user holds a key for are planned
  after the release, as M23 (D-71).
- Apple's cloud model, Private Cloud Compute (D-49), and the Settings
  switch for Apple's models (D-50). What was planned is in `08` §4.
- "Suggest a fix" (D-34).
- Accents other than American English (D-1), and Android (D-2).
- Accounts, sync between devices, and analytics (REQ-PROD-10).
- Searching by sound ("wooster" finding Worcester).
- Speaking any pronunciation aloud. The system voice could not speak IPA
  in M1's test (D-70).
- Editing or adding entries in the app.
- Languages other than English for the app's own text.
- GovTrack (D-25), WikiPron's tables, and Wikidata as sources
  (REQ-SRC-3).
- Widgets, a share extension, and an Apple Watch app.

## 5. Open questions

Open questions live in `OPEN_QUESTIONS.md` at the repository root, each
with an ID (`O-n`) and what it is needed by. When one is answered, the
answer becomes a decision here or a value in `00`, and the question is
deleted.
