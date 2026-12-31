# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

An iOS app: the user types a word or name and sees how to say it, as IPA (/ˈpibədi/) and as a plain-letter respelling (PEE-buh-dee). American English first.

These documents steer the work:

- `docs/spec/` is the source of truth for what version 1 is. Start with `docs/spec/README.md` (reading order, ID rules, glossary), then `01-requirements.md` (requirements, the decision log, assumptions). Read the file for an area before designing or changing anything in it. Only the owner changes the spec: if work has to depart from it, stop and ask.
- `OPEN_QUESTIONS.md` lists what is still undecided or unverified. Do not settle those on your own. When one is answered, record the answer in the spec and delete the entry.
- `TODO.md` lists tasks that are not build steps. Delete a task when it is done.
- `docs/design-notes.md` is the archived plan the spec was written from: the source survey, measurements, and reasoning. It is background only. Where it differs from the spec, the spec is right.
- `PLAN.md` is the milestone plan: the order of the work (M0 to M35, R1 to R8), the full protocol, the gate, and one entry per milestone. It orders the work and overrides nothing in the spec.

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
- **Commits.** Commit automatically when the gate is green, on `main` (D-48). Never push until the owner confirms. A commit message ends with the `Co-Authored-By` line and has no `Claude-Session` line (D-373); this overrides any default that adds one. A chunk of AI answers that `check-generated` accepts is committed alone, once the tests of `data/generated/` pass (`swift test --package-path Packages/PronouncePipeline --filter GeneratedData`), without the full gate (D-322); chunks of the category pass and the review are committed the same way, a group together, with `--filter CategoryData` or `--filter ReviewData` (D-469); `/generate <count>` runs chunks end to end, and `/generate all` runs until no gaps are left or the weekly limit stops it.
- **Subagents.** Use the latest Opus at medium effort for clearly specified work, a higher effort where planning is needed, and Fable for the hardest problems.
- **Commands.** `/prep`, `/go`, and `/go-review` run these steps, as in the LEGO project. They are skills in `.claude/skills/`, written with the milestone plan (D-45). Each starts with a power gate (`.claude/scripts/power-gate.sh`): it does not start under 25% battery when the Mac is not charging, and otherwise keeps the Mac awake with Amphetamine until the work ends (D-42). Planning notes go to `docs/prep/`, which git ignores, and a hook (`.claude/hooks/reinject-prep.sh`) puts the planning output back after a compaction.
- **Mistakes.** Whenever you find that you made a mistake, in a milestone or not, add it to `docs/mistakes.md` at once: what happened, why, and what to do instead (D-493). If it is there already, make its rule stronger. Read that file before planning or beginning a milestone or review, and before a long run.
- **Notifications.** A push notification goes out before each pause for questions and with a milestone's final report (D-44).

## Current state

M0 to M21, M24 to M35, and the reviews R1 to R4 and R6 to R8 are done. Open are the rest of M22, the release, of which the push, the upload of build 12, and the dictionary in release `v1.0` are done (December 23, 2026); new screenshots, the reply to App Review, and the submission wait for the owner. M35 was the large run of M34's names (D-494 to D-505, D-523 to D-541): 291,000 well-known people and 5.5 million names (December 30, 2026). M32 (names from around the world with their native forms, D-478), M33 (how Chinese names, full names, and rare names are said and found, D-485 to D-492), M34 (what every missing name needs, and a pilot), R8, their review, and M35 were planned as the first update after version 1.0. They are pushed, and build 25, uploaded as version 1.0 beside build 12, has them (December 30, 2026): which of the two goes to App Review is the owner's choice. A fix that version 1.0 needs is built from the tag `v1.0`. `docs/history.md` says what each milestone built and why: read the paragraph of an area before changing it.

- App Review rejected build 2 (`docs/release.md`). Nothing is pushed, uploaded, or sent to App Review until the owner says so, and the owner tests each build on the iPhone first (D-377, D-405, D-435).
- The dictionary: 7,074,121 entries (576 MB; no size limit, D-471), 1,134,939 search keys and 5,990,821 rare names in a table of their own (`rare_name`, M34), 846,221 keys in the key list, data version 2026-12-30.3, schema version 5. The first card begins with a right sound for 383 of the evaluation set's 430 by R8's count (380 before R8, 374 by M32's count).
- The review's accepted answers hold only for the line they were given to. A change to a card, an order, or a native form needs its older form for the review (`CardBuilder(isForReview:)`, `NativeForms.View.review`): after it, "covered before their entries changed" in the build's report has to stay as it was (34; it was 12 before the misspellings went, D-538).
- The phone's limits (P-DEV-3, -4): suggestions p95 12.79 ms of 16 on the owner's iPhone 16 Pro Max with M33's dictionary (555,692 listed keys), worst 15.86 ms (build 14, December 25, 2026); 12.13 ms on the Mac. A dictionary of full size took 15.91 ms there before M35 (build 19). With M35's new walk its 7.1 million entries take 3.98 ms on the Mac (13.3 before); the owner found build 25 good on the iPhone, but sent no figures. A build for the iPhone is made only with `.claude/scripts/phone-build.sh <number>`: other settings gave figures that misled.
- The data version moves whenever `data/sources.json`, `data/overrides.jsonl`, `data/drops.tsv`, `data/pinyin.tsv`, `data/main-sounds.tsv`, or the committed dictionary changes (D-212, D-282).
- Two private reference dictionaries measure our pronunciations (D-434, D-445). They stay outside this repository. Never commit a line of them, name them in a public document, show them to a subagent that answers, or change an entry to match one.
- Accepted AI answers live in `data/generated/`, `data/categories/`, and `data/review/`, each with its `INSTRUCTIONS.md` and `log.jsonl`, and those of the direct calls in `data/direct/`, one line a name. The app credits neither the AI's maker nor its model (D-312).

Do not start a milestone or add feature code until asked.

## Commands

Run all of these from the repository root.

```sh
# The gate, and its parts
make check          # the versions, then every lane at once; the only definition of "green"
make fmt            # format every Swift file in place
make help           # every target: one for each lane (format, lint, test-<Package>, app, analyze-<Package>, analyze-app)
make check-faults   # plant a fault for each check, the data checks included (check-faults-inputs), and see its lane fail; not part of the gate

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
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline fetch openalex --crawl   # new counts of name words from 74 GB of OpenAlex's files, about half an hour; goes on where it stopped; also `fetch wikidata_everyone --crawl` (REQ-SRC-5)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline import <source>    # data/work/<source>.jsonl and .rejects.tsv; wiktionary streams 3 GB, about 5 minutes in release
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline build   # App/Resources/dictionary.sqlite, data/out/report.md; about 22 minutes and 18 GB of memory; the missing names in batches
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline fixture   # data/fixtures/dictionary.sqlite, from the files beside it; commit both after changing a fixture record
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline report    # prints the last build's report
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline evaluate --engine small-model   # scores the small model on data/eval/testset.jsonl into data/eval/results/<date>/
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline evaluate --answers <file> [--name <name>]   # scores answers made elsewhere (Apple's model's, from an iPhone)
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline evaluate --source <code>   # scores one dictionary source from data/work/<code>.jsonl (D-296)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline evaluate --records <file> --name generator   # scores the generator's record lines (D-295)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline evaluate --records <file> --foreign --name <name>   # scores record lines against the names from around the world, data/eval/foreign-names.jsonl (P-GEN-11)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline evaluate --records <file> --people --name <name>   # scores record lines against the 600 full names of data/eval/foreign-people.jsonl (REQ-GEN-13)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline gaps --count <n>   # lists waiting chunks, then writes n new ones under data/work/gaps/ (0 lists only)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline gaps --headwords <file> --count <n>   # with the missing headwords that compare wrote, the last list (D-446)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline gaps --unanswered <chunk>   # a waiting chunk's lines no part answers yet, after a cut-off (D-314)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline check-generated <chunk>   # judges a chunk's parts (P-GEN-4); accepted: data/generated/<chunk>.jsonl and log.jsonl
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline list-names <list>   # after a build: missing-names or known-people, what the direct calls still have to ask, under data/work/direct/ (REQ-GEN-14, -15)
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline ask <list>   # asks the AI for a list in direct calls, checks and keeps the answers in data/direct/ (REQ-GEN-12); --help for the share of the week it may use, --unanswered for a last asking
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline ask-batch <list> --budget <dollars>   # the same through batches paid with API credits, at half price, after `ant auth login` or with `--key-item <keychain item>` (REQ-GEN-16); --estimate sends nothing
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline categories --count <n>   # after a build: chunks of what it left to sort into kinds, under data/work/categories/ (REQ-CAT-6); --unanswered <chunk> for a waiting one
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline check-categories <chunk>   # judges a chunk's kinds (P-CAT-4); accepted: data/categories/<chunk>.jsonl and log.jsonl
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline review senses --count <n>   # after a build: chunks of words whose sounds to sort by part of speech, under data/work/review/ (REQ-REV-2)
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline review <list> --count <n>   # the review's other lists: contexts, search, order, say, sounds, looks, natives (REQ-REV-5 to -10, -15, -16); --lines <n>, --unanswered <chunk>
swift run  --package-path Packages/PronouncePipeline pronounce-pipeline check-review <chunk>   # judges a review chunk (P-REV-4, P-REV-11); accepted: data/review/<chunk>.jsonl and log.jsonl
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline fetch evidence   # asks Wikipedia about the AI's descriptions no snapshot answers yet, one request at a time (REQ-REV-8)
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline review-evidence   # after a build: what Wikipedia and Wiktionary say of those descriptions, and the split words' definitions; about 4 minutes
swift run -c release --package-path Packages/PronouncePipeline pronounce-pipeline compare --reference <folder> [--save]   # our pronunciations against the owner's private references, totals only (REQ-EVAL-7); about 3 minutes

# PronounceFallback (the model engines; tests use stand-ins, never the real model)
swift test --package-path Packages/PronounceFallback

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
| `Packages/PronounceStore/` | GRDB code: schema and SQL for the dictionary's reader and writer (built in M4), and the phone's own data, `UserStore` (M15). Used by the app and the pipeline. |
| `Packages/PronounceFlow/` | The lookup flow, the state behind each screen, the result cards (D-124), and the speech player (D-340). Tested on the Mac against the fixture dictionary, where the flows of `06` §8 are tested below the screen (D-59). Never imports GRDB. |
| `Packages/PronounceFallback/` | The model engines (the small bundled model, swift-bart-g2p, since M16; Apple's on-phone model since M17, through Foundation Models, weak-linked) and how their answers combine. Depends on `PronounceKit` and swift-bart-g2p. |
| `Packages/PronouncePipeline/` | Swift command-line tool (`pronounce-pipeline`) run on a Mac: one importer per source, the merge, the dictionary build, bulk-generation checks, and the evaluation. Never linked into the app. |
| `Packages/PronounceGate/` | The gate's own tools, as the command-line tool `pronounce-gate`: the doc-comment checker (on swift-syntax), the coverage check, the version check, and tests of the repository's rules (D-57). Never linked into the app. |
| `App/` | SwiftUI app, target `PronunciationDict`: typo-tolerant search, one card for each way of saying a word with what it names, favorites, model guesses when the dictionary has no match. |
| `data/` | The source manifest, `overrides.jsonl`, the drop list `drops.tsv`, the Chinese names `pinyin.tsv`, the main sounds `main-sounds.tsv`, bulk AI answers (`generated/`: accepted chunks, `log.jsonl`, the generator's `INSTRUCTIONS.md`; `direct/`: the direct calls' short answers), the AI's kinds (`categories/`, the same way), the AI review's answers (`review/`), the fictional names' two tables, the evaluation set, and fixtures are in git. `raw/`, `work/`, and `out/` are not. |

Rules that span components and are easy to break by accident (all from the spec):

- **Shared logic lives once.** Folding, IPA validation, conversions, syllables, respelling, matching, the entry model, and the record format are only in `PronounceKit`; schema and SQL only in `PronounceStore`; engines only in `PronounceFallback`; the lookup and screen logic only in `PronounceFlow`. Never reimplement any of it in the app or the pipeline (REQ-ARCH-2).
- **Only IPA is stored.** Respellings are generated by `PronounceKit` at display time. No source, database, or model produces them (REQ-ENT-8).
- **One IPA symbol set.** Every importer and every model answer is converted to the American English form of `03` §2 and validated against it. Original-language pronunciations are exempt.
- **Merging happens once, at dictionary build time,** in the fixed source order of `00` §3. The app never checks layers at run time.
- **An entry is a spelling, a kind, and a context.** One spelling can have many entries, and one entry many labeled pronunciations, each with sources and a confidence. A merge discards nothing but what the drop list names, the possessives the lookup builds (REQ-MRG-11), and misspellings (REQ-MRG-17). The AI never writes a pronunciation in the category pass, and a card's sounds always come from a source or the bulk answers, but for a doubtful one, which the review leaves out or replaces when two reviewers agree (REQ-REV-15).
- **One dictionary file,** published as a whole under CC BY-SA 4.0 (D-22) and stored through Git LFS (D-30).
- **The gate's rules are part of the code.** Every rule of swift-format and SwiftLint is on unless `.swiftlint.yml` lists it as off with its reason (D-53). An exception is one line with its reason. Every declaration outside a function body has a full doc comment; a test named for a requirement ID is exempt (REQ-DEV-4). All tests use Swift Testing; there is no XCTest and no UI test target (D-56). A new package needs a `Tests/.swiftlint.yml` like the others, and a place in the `Makefile`'s `PACKAGES`.
- **Swift only.** Not used: Python, Rust, MisakiSwift, eSpeak NG (GPL), GovTrack's data.
- **No server, no cloud model, and no API key anywhere** (D-28, D-35, D-49). The app makes no network request of its own, and every model that answers a query runs on the phone. Bulk AI answers are generated in Claude Code on the owner's subscription, but for missing names that up to $200 of API credits may pay for, opened by a browser sign-in or a key in the owner's keychain, never in the project (D-532, D-533).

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
- The app target and module are `PronunciationDict`. The repository on GitHub is `pronunciationdict`, matching the bundle identifier (D-381); its folder on this Mac is `PronunciationDict`.
- Packages and their modules are `PronounceKit`, `PronounceStore`, `PronounceFlow`, `PronounceFallback`, `PronouncePipeline`, and `PronounceGate`. The executables are `pronounce-pipeline` and `pronounce-gate`.
- A test is named for the requirement it checks: a name in backticks that starts with the ID, such as `` `REQ-KEY-1 the search key ignores case` `` (D-52).
- Third-party license texts are in `licenses/`, one file for each package or source (D-62).
- Spec files are `NN-kebab-case.md` in `docs/spec/`. IDs are never reused or renumbered.
- Swift naming rules and pipeline rules are in `.claude/rules/` and load when matching files are touched.
