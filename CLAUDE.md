# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

An iOS app: the user types a word or name and sees how to say it, as IPA (/ˈpibədi/) and as a plain-letter respelling (PEE-buh-dee). American English first.

These documents steer the work:

- `docs/spec/` is the source of truth for what version 1 is. Start with `docs/spec/README.md` (reading order, ID rules, glossary), then `01-requirements.md` (requirements, the decision log, assumptions). Read the file for an area before designing or changing anything in it. Only the owner changes the spec: if work has to depart from it, stop and ask.
- `OPEN_QUESTIONS.md` lists what is still undecided or unverified. Do not settle those on your own. When one is answered, record the answer in the spec and delete the entry.
- `TODO.md` lists tasks that are not build steps. Delete a task when it is done.
- `docs/design-notes.md` is the archived plan the spec was written from: the source survey, measurements, and reasoning. It is background only. Where it differs from the spec, the spec is right.
- `PLAN.md` is the milestone plan: the order of the work (M0 to M22, R1 to R4), the full protocol, the gate, and one entry per milestone. It orders the work and overrides nothing in the spec.

## How we work: spec-driven development

Agreed with the owner on December 12, 2026. `PLAN.md` §1 to §4 hold the full protocol; this section is its summary.

- **Documents.** The spec is the source of truth for what gets built. The milestone plan only orders the work: it holds the protocol, the quality gate, a checklist of all milestones (ticked with date and commit), and one entry per milestone (goal, spec sections covered, scope checkboxes, tests, decisions needed, manual verification, exit checkboxes). `OPEN_QUESTIONS.md` is the living list of what is undecided.
- **Requirement IDs are the definition of done.** Cite them (`REQ-…`, `D-…`, `P-…`) in a code comment where a rule is enforced, in test names, and in commit messages. Values come from `docs/spec/00-parameters.md`, never from an inline literal.
- **Ask, do not guess.** A gap, a contradiction, or an open choice is recorded in `OPEN_QUESTIONS.md` and put to the owner with a recommended option. Every question stands on its own (D-105): the owner is often on a phone and may not remember the spec or the code, so say in plain words what the thing is, what it is for, and why it needs deciding now; give the technical facts with a concrete example; and explain every ID cited. An ID is never the only explanation. This applies above all to the tech stack: a row in a plan or spec that the owner never confirmed is not settled. The spec marks its own unconfirmed defaults as assumptions (`A-…`).
- **Two kinds of milestone.** A build milestone (`M<n>`) adds one increment and its tests. A review milestone (`R<n>`) follows each group of related build milestones and adds no features: it reviews the whole codebase, not the last diff, for bugs, drift from the spec, inconsistency, weak tests, style, doc comments, and security. Its findings go into a report first (location, actual, expected, how it was shown, severity, small or large). The owner approves before anything is fixed, and every fix gets a regression test.
- **Each milestone runs in this order:**
  1. Plan (`/prep`, at max effort): read the entry and the spec it cites, collect open decisions and any setup the owner must do, ask, and record the answers.
  2. The owner approves, if planning found a decision to make or setup for the owner to do. Otherwise implementation starts on its own (D-43).
  3. Implement (`/go`, at medium effort; a review runs through `/go-review` at max, D-47): build with tests, run targeted checks on what changed, then the full gate. The wrong command for an item stops and names the right one (D-104).
  4. Finish: tick the boxes, update the documents, and commit only if the gate is green.
  5. Report, with a notification: what was done and the gate output, open questions, manual checks as exact steps the owner can follow, and the next milestone.
- **The gate** is one command, `make check`, and the only definition of "green" (`docs/spec/02-architecture.md` §4). It first checks the versions of Xcode and SwiftLint (D-58), then runs its lanes in parallel: format, lint with complete doc comments, each package's tests with a coverage floor, the app build with warnings as errors, and SwiftLint's analyzer rules on a full rebuild (D-63). It runs no UI tests and needs no simulator (D-56).
- **Commits.** Commit automatically when the gate is green, on `main` (D-48). Never push until the owner confirms.
- **Subagents.** Use the latest Opus at medium effort for clearly specified work, a higher effort where planning is needed, and Fable for the hardest problems.
- **Commands.** `/prep`, `/go`, and `/go-review` run these steps, as in the LEGO project. They are skills in `.claude/skills/`, written with the milestone plan (D-45). Each starts with a power gate (`.claude/scripts/power-gate.sh`): it does not start under 25% battery when the Mac is not charging, and otherwise keeps the Mac awake with Amphetamine until the work ends (D-42). Planning notes go to `docs/prep/`, which git ignores, and a hook (`.claude/hooks/reinject-prep.sh`) puts the planning output back after a compaction.
- **Notifications.** A push notification goes out before each pause for questions and with a milestone's final report (D-44).

## Current state

M0 to M14 and the reviews R1 and R2 are done (M0 to M3 on December 12, 2026; M4 to M8 on December 13; R1 and M9 to M11 on December 15; M12 and R2 on December 16; M13 and M14 on December 18). M0 built the gate, and every later line has to pass it. M1's early checks are in `docs/early-checks.md`:
- swift-bart-g2p runs on iOS 18.
- A Mac command-line tool can call Apple's on-phone model.
- The whole dictionary schema works through GRDB on iOS 18.0.
- Audio failed its test, so version 1 has no audio and no speak button (D-70).

The VOA and Say How? snapshots are in `data/raw/` and in iCloud Drive (D-66, D-67).

M2 built `PronounceKit`'s pronunciation rules (`03` §1, §2, §4 to §6): `SpellingKeys` (search, alternate, and merge keys, and tokens), `AmericanIPA` (`normalize` and validity, in General American or, for local, own, and override pronunciations, keeping the vowel before r: `IPAForm`, REQ-IPA-10), `RespellingConverter`, and `OriginalIPA`. Readers hand `AmericanIPA(tokens:)` phonemes already split, never joined strings.

M3 added the notation readers (`03` §3.1 to §3.3): `GeneralIPAReader` (up to P-CONV-1 readings), `MisakiReader`, and `ARPAbetReader`, each rejecting with a `NotationError` that names the symbol. It also added the entry model (`Entry`, `Pronunciation`, `EntryKind`, `PronunciationLabel`, `PronunciationTag`, `SourceCode`, `LanguageTag`) and the record format (`Record`, `RecordReader`, `RecordWriter`, `RecordFile`), all in `PronounceKit` (D-84). The record reader is strict (REQ-REC-3, D-87) and is told when a line comes from the override list. The writer's layout is fixed byte for byte (REQ-REC-2, D-86).

M4 added `PronounceStore` (`04` §3, §4), on GRDB's 7.12 line (D-89), linked into the app. `DictionaryWriter` writes `DictionaryContents` (sources, `IndexedEntry`s with `sort` and keys, `SearchKeyRow`s) to a new file in a fixed order, in rollback-journal mode, optimized and vacuumed last: the same bytes for the same inputs and SQLite version (REQ-DB-7, D-94). `DictionaryReader` opens read-only, reads `meta` once into `DictionaryFacts` (REQ-READ-5, D-93), refuses a missing file, a non-dictionary, or another schema version (REQ-DB-3), and offers four async reads: entries for a key, all search keys, full-text matches in `sort` order (D-91), and sources. The full-text table holds folded words, `SpellingKeys.fullTextWords` (D-90). `pron_source.ref` keeps a source's own references, such as Wikipedia article titles, which `Pronunciation.references` carries (REQ-DB-10, D-92). There is no prefix read yet (O-26, M13).

M5 built `pronounce-pipeline` on swift-argument-parser's 1.8 line (D-95), with `fetch` and `import`; the other commands of `05` §1 say which milestone builds them. `data/sources.json` is the manifest, with its `date` (D-97): the four simple sources at their pinned commits and the 2020 Census's last-name and first-name lists (D-96). `fetch` checks each file's SHA-256 and skips a file that already matches; it is the only network code, behind the `Transport` protocol. `import <source>` writes `data/work/<source>.jsonl` and a reject log `data/work/<source>.rejects.tsv` (location, reason, symbol, row); for a name list it writes only the log, and for Misaki also A-6's list (`.flaps.tsv`, empty: no flap without a t). The importers follow `05` §3 with D-98 to D-103: sources that are not case-aware write words in small letters for the merge to decide again (D-101); AmEPD's tags map to P-ENT-3, which gained five parts of speech in `PronounceKit` (D-98), its person's-name marks make names and its place or company rows are rejected (D-99), and its rows only for other varieties of English are skipped (D-100); a Misaki gold key is a name only with a capital first and a small letter (D-102), and a tagged value that reads as `DEFAULT` adds no tag (D-103). The Census lists are Excel workbooks, read by a small zip reader on Apple's Compression framework and `XMLParser` (`Workbook/`), and become `NameList`s of names with ranks; the merge uses them in M6.

M6 built the merge (`05` §4, §5), in `PronouncePipeline`'s `Merge/`, with D-106 to D-114 from its planning. `Merger` takes `SourcedRecord`s, the Census `NameLists`, and word ranks (from wordfreq since M7, D-115), and gives `PronounceStore`'s `IndexedEntry`s and `SearchKeyRow`s (`MergeResult`), so the pipeline now links `PronounceStore`. `WordOrName` decides word or name for sources without capitals (REQ-IMP-5, D-114); names are looked up by search key, never for a possessive, clipped word, or abbreviation (D-108). `EntryBuilder` joins pronunciations that count as the same, by `PronounceKit`'s public `SameSoundKey` and `AmericanIPA.isSameSound(as:)` (REQ-MRG-2, D-112, used by the models later, REQ-FB-6), and gives order, labels, confidence, notes (`PronunciationNote`, D-110), spelling (D-106, with `NameCapitals` for D-107), and detail. `EntryKey` and `Popularity` give the keys, with the postal alias of a US place (P-KEY-4), and P-SRCH-7's figures. Every tie is broken by code points, so arrival order never matters (REQ-PIPE-2).

M7 built `build`, `fixture`, and `report` (`05` §1, §6), with D-115 to D-123 from its planning. `build` imports every manifest source that has an importer and the override list (`Importers/OverrideImporter.swift`; an invalid line fails the build, REQ-IMP-2), reads the Census lists and wordfreq's English list (`Lists/`: gzip and MessagePack readers; word popularity, D-115), merges, and writes `App/Resources/dictionary.sqlite` beside its target, checks it with `PronounceStore`'s `DictionaryCheck` (the whole-file check used only by the pipeline and tests, D-120) and P-DEV-5, then moves it into place (`Build/DictionaryBuilder.swift`, REQ-OUT-1, REQ-PIPE-3). The `source` table holds the manifest's pronunciation sources at their P-SRC ranks, then the lists the merge uses from rank 12 (D-117). It writes `data/out/report.md` (sources, merge counts, disagreements as D-118 defines them, and the coverage table on the design notes' own test lists, D-116) and `data/out/disagreements.tsv`. The manifest names three report-only test lists. `fixture` builds `data/fixtures/dictionary.sqlite` from `data/fixtures/<source>.jsonl`, three TSV lists, and its own `sources.json` (D-119, D-123). The first dictionary (256,439 entries, 41 MB) is committed through Git LFS; every milestone that rebuilds it commits it (D-122). The gate checks both dictionaries in `PronouncePipeline`'s tests (REQ-DEV-8), and `make check-faults` plants a stale fixture and a non-database dictionary. The repository goes on GitHub, private until M22; nothing is pushed until the owner says so (D-121).

M8 built the first app (`06` §1 to §4, `07` §1 step 1), with D-124 to D-130 from its planning. The logic behind the screen lives in a new package, `PronounceFlow` (D-124), linked into the app: `OpenedDictionary` opens the bundled dictionary off the main actor and reads its sources; `ExactLookup` is step 1, with the entries spelled as typed first (REQ-FLOW-4, D-127); `CardBuilder` makes `EntryCard`s, where a word and a name with the same letters and pronunciations share a card (D-125), every pronunciation shows its source names, and weak or checked ones add a `PronunciationFlag` (D-126); `SearchModel` is the screen's observable state (hint, cards, nothing found, `DictionaryProblem`), capping the field at P-FB-1 and keeping the last result while typing (D-128). The app (`App/`) holds only SwiftUI views and `Localizable.xcstrings`, whose texts come from P-ENT-2 and D-130; dictionary text is shown with `Text(verbatim:)` (REQ-SEC-4). `PronounceGate` tests that the app has no networking or logging code. Flow test 1 runs in `PronounceFlow` on the fixture dictionary.

R1 reviewed M0 to M8 (`docs/reviews/R1.md`: 62 findings, all fixed with regression tests, and the spec questions it raised as O-83 to O-94). Decisions from it: Misaki gold's capitalized keys are names only when a Census list has them, and a capital, an apostrophe, and a small letter make a word (D-131, in `MisakiImporter` and `WordOrName.confirmedKind`); Misaki and ARPAbet read hw as w (D-133); in the respelling only a primary stress keeps an ɹ out of a stressed nucleus (D-134, D-137); table 2.1 drops an ɹ after ɝ or ɚ before no vowel (D-135); four wordings (D-136); Xcode 27.3 (D-138). Since R1: text in the merge compares by scalars (`ExactText`); the report is written before the dictionary is moved into place; `import` and `build` check every raw file against the manifest's hash; records are checked against JSON's grammar first (`RecordSyntax`); the store refuses a wrongly typed value and reports a cancelled read as `.cancelled`; the screen texts live in `PronounceFlow` (`DisplayTexts`), the catalog in the app; each window has its own `SearchModel`; `make check-faults` plants a fault in every lane, in copies under `.build/`.

M9 added Wiktionary (`05` §3), with D-139 to D-153 from its planning. The input is kaikki.org's extract of the dump of October 1, 2026 (D-139, 3.1 GB, all languages): `fetch` now writes every download to disk and hashes it in chunks (`FileHash`), and `GzipLineStream` reads one gzip member as a stream through Apple's Compression, checking the trailer's size. `WiktionaryImporter` (`Importers/Wiktionary/`) makes two passes: English entries, then the source words of loanwords. It takes US or General American pronunciations, else untagged ones without a note, and skips other accents (US regions included) and qualified ones, every tag classified in `WiktionaryTags` (D-140); reads an optional (ɹ) after a vowel as ɹ and refuses British transcriptions (`BritishTranscription`, D-141); tags parts of speech only where sounds differ, and skips affixes (D-142); writes proper nouns as names, which the merge keeps when a Census list or Wiktionary's own given names and surnames have them (D-144, `ImportResult.personalNames`); and finds an original from a "borrowed from" link of the first etymology to the same word or its romanization, classical languages included (D-148, D-149). The merge keeps an original only beside an American pronunciation (D-150), notes parts of speech only beside another pronunciation (D-147), and picks capitals by evidence and the pronoun I (D-146); the merge key keeps hyphens at the ends (D-146). PronounceKit gained the General IPA rows of D-143 and D-153, D-152's stress for unmarked aɪɚ, and D-151's checks of original languages. The dictionary has 289,296 entries (49.6 MB): 9,725 originals kept and 8,253 left out; the report compares the five measured dictionaries with the design notes, within 0.3 points in every row.

M10 added Wikipedia (`05` §3), with D-154 to D-168 from its planning. `fetch wikipedia --crawl` (`Fetch/WikipediaCrawler.swift`) lists the 51,212 articles that use `{{IPAc-en}}` and asks for their leads 50 titles a request, one at a time, with `maxlag=5` and the User-Agent's contact (D-154), waiting out lag and rate limits through a `Pause`; responses wait in a work folder, so a crawl resumes, and are joined into one gzip snapshot (`GzipWriter`), `data/raw/wikipedia/wikipedia-2026-12-15.jsonl.gz`, pinned by hash; without `--crawl`, a missing snapshot is reported, never downloaded (D-155). `PronounceKit` gained `WikipediaReader` and `WikipediaSymbols` (Wikipedia's module's 95 symbols and 216 aliases; variants, partials, the six stress tokens, local ær and ʌr: D-161, D-163), the record field `ref` (`Record.reference`, D-158), the ʻokina as an apostrophe and the refusal of format characters (D-164), and `AmericanIPA`'s phonemes and syllables by word. The importer (`Importers/Wikipedia/`) reads wikitext with a small reader (`Wikitext`) and SwiftSoup for HTML inside it (2.15 line, D-156), reads `{{IPAc-en}}` and English `{{IPA}}` (D-162), finds the spelling by REQ-IMP-4 (`Importers/PronouncedPart.swift`, table 3.1, D-165, D-166), the kind by table 3.2 and the title (`WikipediaKind`, D-167), and gives each record its title as `ref` (a person's context is the title, D-157; a name has none, D-160). The merge gives each pronunciation its records' references; the report lists every infobox with its count and kind. Cards link each Wikipedia pronunciation to its article (`WikipediaArticle`, D-159), and originals show without slashes (D-168). The Wikipedia fixture is cut from the real import. The dictionary has 334,062 entries (63.1 MB), 44,766 more than M9's; Wikipedia gave 45,772 records from 51,212 articles.

M11 added Say How?, VOA, and Moby (`05` §3), with D-169 to D-180 from its planning. `PronounceKit` gained `SayHowReader` and `VOAReader` on one engine (`RespellingKey`: syllables at hyphens, capitals as a primary stress each, longest spelling first, doubled consonants as one, n before k as ŋ, hw as w; VOA's table fixed against its pages, D-173 to D-175) and `MobyReader` (slashed symbols in pairs, `//Oi//`, a phrase with no mark stresses its one-syllable words, D-179). M1's two archives are the pinned snapshots, read inside by `Lists/TarArchive.swift`, and `fetch` never downloads them (D-170). The Say How? and VOA importers clean names into "Given Surname" contexts (`RespelledName`, D-176); VOA's capitals come from `VOACapitals` (D-171) and its kinds from comma and word count (D-172), and only its detail pages are read (D-177). Moby's file is Mac Roman (D-178), from Gutenberg's mirror, and its capitalized headwords are names only when a Census list confirms them (D-180, `WordOrName`). REQ-IMP-4 changed for every source: a whole name fits only a pronunciation with at least as many words (D-169), a surname of several words is a candidate for Say How? and VOA (D-176), and w may begin with j or hu (D-175). Say How? gave 11,187 records from 11,605 items, VOA 6,212 from 6,986 pages, and Moby 172,300 from 177,267 lines. The dictionary has 448,724 entries (87.4 MB), 114,662 more than M10's, the same bytes on a second build; REQ-IMP-4's change moved 157 Wikipedia records to rejections (45,615 records).

M12 filled the override list and built the full dictionary, with D-181 to D-185 from its planning. `data/overrides.jsonl` had 71 lines approved by the owner (70 since R2 removed *Jose*, D-230): 56 Massachusetts towns whose spelling misleads, each a `place` with the context "<Town>, Massachusetts", labeled `local` and written in General American with r's sounded (D-184), and 15 fixes of words and names (the, gnocchi, Palmer, and others). Each line has one row in `data/overrides-sources.tsv`: two independent published sources, at most one of them Wikipedia or Wiktionary, with links, quotes, and the date checked (D-182); `OverrideEvidence` compares the two files, and a gate test fails when a line and its row disagree. The 29 candidates left out wait in `TODO.md`. The list has a manifest entry with no files, its version the date it last changed, which moves the manifest's date too (D-183). The dictionary has 448,736 entries (87,449,600 bytes against P-DEV-5's 150 MB), 442,630 search keys, and 489,647 `entry_key` rows; every override line is first in its entry with confidence 1.00.

R2 reviewed M9 to M12 (`docs/reviews/R2.md`: 45 findings and 31 spec problems, all decided with the owner as D-190 to D-234 and fixed with regression tests). The main changes: t then ʃ is tʃ unless the spelling has t before sh (`AmericanIPA.joiningAffricates`, D-190); Moby's stress and letters as Moby means them (D-191, D-192); a name's pronounced part must also end as its last sound can (table 3.3, D-202), with particles joined to their surname (`NameCandidates`, D-194); British-looking Wiktionary transcriptions, partial phrases, and foreign-only records are refused or ignored (D-198, D-200, D-201); same-sound forms join across word spaces and extra primaries, grouped within an entry by `SameSoundKey.keys(of:)` (D-215, `Merge/SoundGroups.swift`); capitals-only and accented spellings stand apart only when they share no sound (D-189, D-207, D-227); and a key shows its plainest spelling (D-226). The drop list `data/drops.tsv` removes named wrong pronunciations after the merge (REQ-MRG-10, D-188, D-208): 38 rows, 34 of them Moby lines of another word (D-234), and the build fails on a row that matches nothing. The manifest has a `revision` beside its date, and the data version is `date.revision` (D-212); a gate test fails when `data/sources.json`, `data/overrides.jsonl`, or `data/drops.tsv` changed without moving it, and another when the committed dictionary does not carry it (D-228). `licenses/DATA.md` lists every data file's license (REQ-LIC-6, D-205). The dictionary has 447,594 entries (86,712,320 bytes), 441,334 search keys, and data version 2026-12-16.2.

M13 built suggestions while typing (`07` §2), with D-235 to D-241 from its planning. `PronounceKit` holds the matcher: `SearchKeyList` packs every key, its popularity, and its display text where it differs (one UTF-8 buffer with offsets, in code-point order, 11.3 MB for the full dictionary), and `KeyMatcher` gives the true prefixes (one binary search, then the best by popularity, length, and code points) and, separately, the typo matches: `TypoWalk` walks the sorted keys as a trie over code points with one column of costs per step, kept only within the allowed edits of the diagonal, with a cost for each edit count, since P-SRCH-3 limits edits and P-SRCH-4's costs only rank (D-236); a key costs its cheapest beginning, a changed first letter adds 0.5, and P-SRCH-9's QWERTY neighbors are in `KitConstants`. Costs are whole half-points. `MatchPicks` keeps the best, each text once (D-237). `PronounceStore` gained REQ-READ-6, keys by prefix (D-235), and the keys in pages. In `PronounceFlow`, `KeyListLoader` loads the list once for the app, in pages, off the main actor, and every window's `SearchModel` shares it (REQ-UI-3); `SuggestionSearch` gives the true prefixes, then for two or more words the full-text matches (context, else spelling), then the typo matches, at most P-SRCH-2, with REQ-READ-6 alone until the list is loaded; `SearchModel` waits P-SRCH-1 on an injected `FlowClock` (tests use `ManualClock`), a keystroke cancels the search, a tapped suggestion fills the field cut to P-FB-1 and is looked up whole (D-241), and `SuggestionTimes` feeds the app's Debug-only line (REQ-UI-24, D-240). The pipeline puts a `name` entry's text before a possessive or clipped word that ties with it (`ShortenedSpelling`, D-238): 435 keys changed, such as *james* showing *James*; the data version stays 2026-12-16.2. On the Mac, in release, a search takes p95 8.9 ms and the list loads in 179 ms; the A12 waits for M22 (O-22).

M14 built the rest of the lookup (`07` §1 steps 2 to 5, §3), with D-242 to D-249 from its planning. `PronounceFlow`'s `Lookup` runs the steps in A-10's order (D-247), the first step with a result ending it, and gives a `LookupOutcome` (entries, a `SearchCorrection`, "Did you mean" words). Step 2 matches the full text of two or more words; if nothing matches, each word that is not a key takes its best whole-key match and the match runs once more, shown as a correction (D-249). Step 3 tries `PronounceKit`'s `InflectionBase.candidates` (a table of `InflectionRule`s in D-244's order: the base that keeps a final e first, doubled consonants undone), every `word` base before any `name` base. Step 4 is `KeyMatcher.correctionMatches` (a `TypoWalk` on whole keys) and `automaticCorrection` (P-SRCH-5 as D-245 words it: one lowest cost, at most 1.0, popularity at least 64); otherwise up to P-SRCH-6 "Did you mean" words show above what a later step gives. Step 5 builds a compound split by `CompoundSplit.ranked` (D-246) or a name of known words. `WordForms` builds each `derived` entry: D-242's stress (a one-syllable part counts as stressed; a compound's second part is secondary), the ending's sound by REQ-WF-2, the base's vowel before ɹ kept (D-243, `Pronunciation.keepsVowelsBeforeR`), the parts' notes, sources, and references, P-CONF-4 or -5, and the detail "from X" or "from X + Y" (D-248), which cards turn into `EntryCard.builtFrom` with no "Checked" mark. Steps 2's second try, 4, and 5's popularity wait for the key list (`KeyListLoader.finished()`); without it they are skipped, and compounds read REQ-READ-6. `SearchContent` gained `corrected` and "Did you mean" words on `cards` and `nothingFound`; `SearchModel.searchInstead()` reruns the typed query without correcting, leaving out the turned-down correction, and `submit(didYouMean:)` is a suggestion tap (D-249). The field keeps what was typed. Flow test 2 (*worcseter* to Worcester) runs on the fixture. O-135 (built answers before the models) waits for M19.

`PronounceFallback` does not exist yet. `PronounceGate` holds the gate's own tool. Every target uses the Swift 6 language mode with warnings as errors (D-23, REQ-DEV-7). Milestones commit on `main` (D-48).

The owner starts a milestone with `/prep <ID>`. The next one is the first unticked box in `PLAN.md` §5 (M15, recent searches, favorites, settings, and credits: `/prep M15`, then `/go M15`). Do not start a milestone or add feature code until asked.

## Commands

Run all of these from the repository root.

```sh
# The gate, and its parts
make check          # the versions, then every lane at once; the only definition of "green"
make fmt            # format every Swift file in place
make help           # every target: one for each lane (format, lint, test-<Package>, app, analyze-<Package>, analyze-app)
make check-faults   # plant a fault for each check and see its lane fail; not part of the gate

# PronounceKit (runs on the Mac; no simulator needed)
swift build --package-path Packages/PronounceKit
swift test  --package-path Packages/PronounceKit
swift test  --package-path Packages/PronounceKit --filter <SuiteOrTestName>

# PronounceStore (GRDB; runs on the Mac)
swift test --package-path Packages/PronounceStore
PRONOUNCE_STORE_SAMPLE=/path/to/sample.sqlite swift test --package-path Packages/PronounceStore --filter 'kept for a look'   # keep a sample file for sqlite3

# PronounceFlow (the logic behind the screens; runs on the Mac against data/fixtures/dictionary.sqlite)
swift test --package-path Packages/PronounceFlow
PRONOUNCE_FLOW_BENCHMARK=/tmp/bench.txt swift test -c release -Xswiftc -enable-testing --package-path Packages/PronounceFlow --filter benchmark   # suggestion times on the full dictionary, outside the gate (P-DEV-3)

# PronouncePipeline (command-line tool; also builds PronounceKit)
swift test --package-path Packages/PronouncePipeline
swift test --package-path Packages/PronouncePipeline --filter <SuiteOrTestName>
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline fetch [source]     # downloads into data/raw/, checked against data/sources.json
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline fetch wikipedia --crawl   # a new Wikipedia snapshot, about an hour (D-155); pin its hash in data/sources.json
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline import <source>    # data/work/<source>.jsonl and .rejects.tsv; wiktionary streams 3 GB, about 5 minutes in release
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline build   # App/Resources/dictionary.sqlite, data/out/report.md; about 6 minutes (Wiktionary)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline fixture   # data/fixtures/dictionary.sqlite, from the files beside it; commit both after changing a fixture record
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline report    # prints the last build's report

# PronounceGate (the gate's own tool; `make` builds it into .gate/pronounce-gate)
swift test --package-path Packages/PronounceGate
swift test --package-path Packages/PronounceGate --filter <SuiteOrTestName>
.gate/pronounce-gate docs App Packages    # the doc-comment checker

# App (also builds PronounceKit)
xcodebuild -project PronunciationDict.xcodeproj -scheme PronunciationDict \
  -destination 'generic/platform=iOS Simulator' build
```

A test is named for a requirement ID in backticks (D-52), so `--filter REQ-KEY-1` runs the tests of that requirement.

To build for a specific simulator, use `-destination 'platform=iOS Simulator,name=<device>'`; `xcrun simctl list devices available` lists the device names.

## Architecture

Data flows one way (`docs/spec/02-architecture.md`):

```
sources -> data/raw -> PronouncePipeline -> dictionary.sqlite -> App -> screen
 (fetch)               import, merge,       in the app bundle    lookup,
                       build                (Git LFS)            respelling
```

| Path | Role |
|---|---|
| `Packages/PronounceKit/` | Pure-Swift core with no dependencies: folding, IPA rules, notation readers, syllables, respelling, the entry model and the record format (D-84), word-form rules, the fuzzy matcher. Used by everything else. The only part that needs porting for Android. |
| `Packages/PronounceStore/` | GRDB code: schema and SQL for the dictionary's reader and writer (built in M4), and the phone's own data (M15). Used by the app and the pipeline. |
| `Packages/PronounceFlow/` | The lookup flow, the state behind each screen, and the result cards (D-124). Tested on the Mac against the fixture dictionary, where the flows of `06` §8 are tested below the screen (D-59). Never imports GRDB. |
| `Packages/PronounceFallback/` | The model engines (the small bundled model and Apple's on-phone model) and how their answers combine. Not created yet. |
| `Packages/PronouncePipeline/` | Swift command-line tool (`pronounce-pipeline`) run on a Mac: one importer per source, the merge, the dictionary build, bulk-generation checks, and the evaluation. Never linked into the app. |
| `Packages/PronounceGate/` | The gate's own tools, as the command-line tool `pronounce-gate`: the doc-comment checker (on swift-syntax), the coverage check, the version check, and tests of the repository's rules (D-57). Never linked into the app. |
| `App/` | SwiftUI app, target `PronunciationDict`: typo-tolerant search, results grouped by context, favorites, model guesses when the dictionary has no match. |
| `data/` | The source manifest, `overrides.jsonl`, the drop list `drops.tsv`, bulk AI answers, the evaluation set, and fixtures are in git. `raw/`, `work/`, and `out/` are not. |

Rules that span components and are easy to break by accident (all from the spec):

- **Shared logic lives once.** Folding, IPA validation, conversions, syllables, respelling, matching, the entry model, and the record format are only in `PronounceKit`; schema and SQL only in `PronounceStore`; engines only in `PronounceFallback`; the lookup and screen logic only in `PronounceFlow`. Never reimplement any of it in the app or the pipeline (REQ-ARCH-2).
- **Only IPA is stored.** Respellings are generated by `PronounceKit` at display time. No source, database, or model produces them (REQ-ENT-8).
- **One IPA symbol set.** Every importer and every model answer is converted to the American English form of `03` §2 and validated against it. Original-language pronunciations are exempt.
- **Merging happens once, at dictionary build time,** in the fixed source order of `00` §3. The app never checks layers at run time.
- **An entry is a spelling plus a context.** One spelling can have many entries, and one entry many labeled pronunciations, each with sources and a confidence. A merge discards nothing.
- **One dictionary file,** published as a whole under CC BY-SA 4.0 (D-22) and stored through Git LFS (D-30).
- **The gate's rules are part of the code.** Every rule of swift-format and SwiftLint is on unless `.swiftlint.yml` lists it as off with its reason (D-53). An exception is one line with its reason. Every declaration outside a function body has a full doc comment; a test named for a requirement ID is exempt (REQ-DEV-4). All tests use Swift Testing; there is no XCTest and no UI test target (D-56). A new package needs a `Tests/.swiftlint.yml` like the others, and a place in the `Makefile`'s `PACKAGES`.
- **Swift only.** Not used: Python, Rust, MisakiSwift, eSpeak NG (GPL), GovTrack's data.
- **No server, no cloud model, and no API key anywhere** (D-28, D-35, D-49). The app makes no network request of its own, and every model that answers a query runs on the phone. Bulk AI answers are generated in Claude Code on the owner's subscription.

## Xcode project

- The app targets iOS 18 and later, on iPhone and iPad only.
- `PronunciationDict.xcodeproj/project.xcproj` is Xcode 27's JSON project format, which is meant to be read and edited directly. Keep its trailing commas and key order, and run the app build command after any edit. Schema: https://github.com/apple/xcode-project-format
- When the `xcode` MCP server is connected, use its tools to change target build settings or add targets instead of editing the file.
- `App/` is a synchronized folder: a file created on disk joins the app target automatically. Do not edit the project file to add sources.
- `PronounceKit` is linked into the app as a local package. Run its tests with `swift test`, not through the app scheme.
- `PronouncePipeline` and `PronounceGate` are not part of the Xcode project. Keep them out, so their dependencies never reach the app (REQ-ARCH-3; a test in `PronounceGate` checks it).
- The app target uses the Swift 6 language mode with main-actor isolation by default, and warnings are errors (D-23, REQ-DEV-7).

## Naming

- Top-level folders that hold Swift are UpperCamelCase (`App/`, `Packages/`). All others are lowercase.
- The app target and module are `PronunciationDict`. The repository on GitHub is `pronunciation-dict`; its folder on this Mac is `PronunciationDict`.
- Packages and their modules are `PronounceKit`, `PronounceStore`, `PronounceFlow`, `PronounceFallback`, `PronouncePipeline`, and `PronounceGate`. The executables are `pronounce-pipeline` and `pronounce-gate`.
- A test is named for the requirement it checks: a name in backticks that starts with the ID, such as `` `REQ-KEY-1 the search key ignores case` `` (D-52).
- Third-party license texts are in `licenses/`, one file for each package or source (D-62).
- Spec files are `NN-kebab-case.md` in `docs/spec/`. IDs are never reused or renumbered.
- Swift naming rules and pipeline rules are in `.claude/rules/` and load when matching files are touched.
