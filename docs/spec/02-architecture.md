# 02 — Architecture

## 1. Components

Data flows one way:

```
sources -> data/raw -> PronouncePipeline -> dictionary.sqlite -> App -> screen
 (fetch)               import, merge,       in the app bundle    lookup,
                       build                (Git LFS)            respelling
```

| Component | Path | Depends on | What it holds |
|---|---|---|---|
| `PronounceKit` | `Packages/PronounceKit/` | Foundation only | Folding, IPA rules, conversions, syllables, respelling, and the speech form (`03`); the entry model and the record format (`04` §1, §2), the comparison of REQ-MRG-2, and the checks of a valid answer (`08` §1) (D-84); word-form rules and the fuzzy matcher (`07` §2–3). The only part a later Android port must rewrite |
| `PronounceStore` | `Packages/PronounceStore/` | `PronounceKit`, GRDB | The dictionary's schema, reader, and writer; the phone's own data (`04` §3 to §5) |
| `PronounceFallback` | `Packages/PronounceFallback/` | `PronounceKit`, swift-bart-g2p, Apple's Foundation Models framework where the system has it | The model engines and how their answers combine (`07` §4) |
| `PronounceFlow` | `Packages/PronounceFlow/` | `PronounceKit`, `PronounceStore`, `PronounceFallback` (from M16), Apple's AVFoundation for speech (from M25, D-340) | The lookup flow (`07` §1, §5), the state behind each screen, the result cards built from entries (`06`), and the speech player (`06` §6, D-340). The flows of `06` §8 are tested here, on the Mac, below the screen (D-59, D-124) |
| `PronouncePipeline` | `Packages/PronouncePipeline/` | `PronounceKit`, `PronounceStore`, `PronounceFallback` (from M18, D-136), `PronounceFlow` (from M31, for the review's lines: a reviewer sees the cards the app shows, REQ-REV-5), swift-argument-parser, SwiftSoup | The command-line tool `pronounce-pipeline` (`05`, `08`) |
| `PronounceGate` | `Packages/PronounceGate/` | swift-syntax | The gate's own tools (§4), as the command-line tool `pronounce-gate`: the doc-comment checker, the coverage check, and tests of the repository's rules (D-57) |
| App | `App/` | `PronounceFlow`, `PronounceKit`, `PronounceStore`, `PronounceFallback` | The SwiftUI app, target `PronunciationDict` (`06`): its views and its String Catalog (D-124) |

Version 1 has no server (D-28).

## 2. Rules (REQ-ARCH)

| ID | Rule |
|---|---|
| REQ-ARCH-1 | `PronounceKit` has no package dependencies and imports only Foundation: no UI, database, or network code. |
| REQ-ARCH-2 | Shared logic exists once. Folding, IPA validation, notation conversion, syllables, respelling, the speech form, and matching are only in `PronounceKit`, with the three decisions of the lookup that `gaps` makes too, step 3's choice of a base, step 4's automatic correction (D-354), and which unknown word is clearly pinyin (REQ-CONV-7, D-488); schema and SQL only in `PronounceStore`; engines only in `PronounceFallback`; the lookup flow, the state behind each screen, and the speech player only in `PronounceFlow` (D-124, D-340). The app and the pipeline never reimplement them. |
| REQ-ARCH-3 | Dependencies point only as the table shows. A package never imports the app, and neither `PronouncePipeline` nor `PronounceGate` is ever linked into the app or added to the Xcode project. |
| REQ-ARCH-4 | The app has no networking code of its own (REQ-PRIV-3). |
| REQ-ARCH-5 | Every target uses the Swift 6 language mode. The app target keeps main-actor isolation by default (D-23). Database reads, matching, and model calls run off the main actor. |
| REQ-ARCH-6 | Each package has one constants file for the values of `00`, each cited by ID; one constants type may be split by topic into `Type+Topic.swift` files. A value is written once, in the package whose rule it is, and other packages read it from there (D-276); a value both the app and the pipeline use, such as P-SRCH-6 or a source code both read, lives in the lowest package both depend on, `PronounceKit` (D-354). |
| REQ-ARCH-7 | An API newer than iOS 18 is used only behind an availability check, with a working path for iOS 18. |

## 3. Repository layout

```
CLAUDE.md, README.md, TODO.md, OPEN_QUESTIONS.md, LICENSE
PLAN.md                      the milestone plan
Makefile                     the gate: `make check`, and `make fmt`
.swift-format, .swiftlint.yml    the two linters' rules
licenses/                    third-party license texts (D-62)
docs/spec/                   this spec
docs/design-notes.md         the archived plan: background only
PronunciationDict.xcodeproj
App/                         the app; a synchronized folder
  Resources/dictionary.sqlite    the dictionary (Git LFS)
Packages/
  PronounceKit/
  PronounceStore/
  PronounceFallback/
  PronounceFlow/             the lookup flow and the logic behind each screen (D-124)
  PronouncePipeline/
    Sources/PronouncePipeline/Importers/   one file per source
  PronounceGate/             the gate's own tools (D-57)
data/
  sources.json               the source manifest
  overrides.jsonl            hand-written entries
  overrides-sources.tsv      the two sources each override pronunciation was checked against (D-182)
  drops.tsv                  hand-checked pronunciations the merge removes from their source (D-188)
  pinyin.tsv                 hand-checked Chinese names that nothing marks as such (REQ-MRG-14, D-485)
  generated/                 bulk AI answers and their instructions
  direct/                    answers of the direct calls, in the short form (REQ-GEN-12)
  categories/                the AI pass's kinds, its instructions, and the series' names (REQ-CAT)
  review/                    the AI review's answers and instructions (REQ-REV)
  fictional-names.tsv        fictional names listed by hand (D-403)
  fictional-series.tsv       the series of each of Wikidata's universes (D-403)
  eval/                      the test set and results
  fixtures/                  fixture records, lists, and manifest, and the fixture dictionary (D-119, D-123)
  raw/, work/, out/          downloads, importer output, reports (not in git)
.gate/                       each lane's log from the last gate run (not in git)
```

## 4. The quality gate (REQ-DEV)

| ID | Rule |
|---|---|
| REQ-DEV-1 | One command, `make check`, is the only definition of "green". It runs every check below and fails if any one fails. |
| REQ-DEV-2 | The checks run in parallel lanes (D-60): format, lint with the doc-comment check, package tests, the app build in Debug and Release (D-276), and SwiftLint's analyzer rules, which get a full rebuild of every package and of the app on each run (D-63). Package tests themselves run in parallel. The gate runs no UI tests and needs no simulator (D-56). |
| REQ-DEV-3 | Style is checked by swift-format and SwiftLint (D-37), configured so that they do not contradict each other. Every rule of both is on unless it contradicts the other tool, the spec, or another rule; each rule left off is listed in the configuration with its reason, and layout is swift-format's job, at P-DEV-7 (D-53, D-54). An exception is a single line with its reason; nothing is switched off wholesale. |
| REQ-DEV-4 | Every declaration outside a function body has a doc comment: a one-line summary, each parameter, the return value, and each thrown error. This covers every type, extension, protocol requirement, function, initializer, property, enum case, and type alias, at every access level, with test helpers, overrides, and a SwiftUI view's `body` included. Nothing declared inside a function body needs one (D-55). A test named for a requirement ID is exempt (D-38, D-52). The linters enforce what they can; `pronounce-gate`, a small tested tool that reads Swift with swift-syntax, checks what they cannot (D-51). |
| REQ-DEV-5 | Tests use Swift Testing, with no exception: the project has no XCTest and no UI test target (D-56). Where possible there is one test per requirement, named for its ID: the name is written in backticks and starts with the ID as the spec writes it, such as `` `REQ-KEY-1 the search key ignores case` ``, and an ID of any kind counts (D-52). Tests are deterministic: no network, no real clock, no waiting, and stub engines in place of models. Every bug fixed gets a regression test. |
| REQ-DEV-6 | Each package's tests cover at least P-DEV-1 of its lines. SwiftUI view code is outside the floor: the flows of `06` §8 are tested one level below the screen, in `PronounceFlow` (D-124), and the screens themselves are checked by hand (D-59). |
| REQ-DEV-7 | Compiler warnings are errors in every target, and nothing turns a Swift 6 isolation error into a warning: no declaration carries `@preconcurrency` (D-276). |
| REQ-DEV-8 | The gate uses the fixture dictionary. It also checks that `App/Resources/dictionary.sqlite` is a real database of the supported schema version, once one has been committed, and ties it to its inputs (D-228): its data version and its `source` rows equal the manifest's (REQ-SRC-1, REQ-OUT-4), each line of the override list is first in its entry, no pronunciation that the drop list names (REQ-MRG-10) is in it, and each row of the list of Chinese names (REQ-MRG-14) names one of its entries. So a change to the manifest's version, the override list, the drop list, or the list of Chinese names without a rebuild fails the gate, and so does a changed dictionary under the last commit's data version (D-282). The gate also checks that the data version moved (D-212): when `data/sources.json`, `data/overrides.jsonl`, `data/drops.tsv`, or `data/pinyin.tsv` differs from its copy in the last commit, read with `git show`, the manifest's date and revision must be later than that commit's. The check fails, and never passes silently, when git cannot read the last commit. |
| REQ-DEV-9 | The speed and memory budgets (P-DEV-3, P-DEV-4, P-DEV-6) are measured, and the size of the dictionary file noted (D-471), against the full dictionary before each release, not in every gate run. |
| REQ-DEV-10 | A developer's Mac needs Xcode (P-VER-5), SwiftLint (P-VER-9), and Git LFS. Nothing else. The gate first checks the versions of Xcode, the `swift` on the path, and SwiftLint against `00`, and stops on a mismatch (D-58, D-283). |
