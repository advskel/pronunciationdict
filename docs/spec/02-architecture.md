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
| `PronounceKit` | `Packages/PronounceKit/` | Foundation only | Folding, IPA rules, conversions, syllables, respelling (`03`); word-form rules and the fuzzy matcher (`07` §2–3). The only part a later Android port must rewrite |
| `PronounceStore` | `Packages/PronounceStore/` | `PronounceKit`, GRDB | The dictionary's schema, reader, and writer; the phone's own data (`04`) |
| `PronounceFallback` | `Packages/PronounceFallback/` | `PronounceKit`, swift-bart-g2p, Apple's Foundation Models framework where the system has it | The model engines and how their answers combine (`07` §4) |
| `PronouncePipeline` | `Packages/PronouncePipeline/` | the three packages above, swift-argument-parser, SwiftSoup | The command-line tool `pronounce-pipeline` (`05`, `08`) |
| App | `App/` | `PronounceKit`, `PronounceStore`, `PronounceFallback` | The SwiftUI app, target `PronunciationDict` (`06`) |

Version 1 has no server (D-28).

## 2. Rules (REQ-ARCH)

| ID | Rule |
|---|---|
| REQ-ARCH-1 | `PronounceKit` has no package dependencies and imports only Foundation: no UI, database, or network code. |
| REQ-ARCH-2 | Shared logic exists once. Folding, IPA validation, notation conversion, syllables, respelling, and matching are only in `PronounceKit`; schema and SQL only in `PronounceStore`; engines only in `PronounceFallback`. The app and the pipeline never reimplement them. |
| REQ-ARCH-3 | Dependencies point only as the table shows. A package never imports the app, and `PronouncePipeline` is never linked into the app or added to the Xcode project. |
| REQ-ARCH-4 | The app has no networking code of its own (REQ-PRIV-3). |
| REQ-ARCH-5 | Every target uses the Swift 6 language mode. The app target keeps main-actor isolation by default (D-23). Database reads, matching, and model calls run off the main actor. |
| REQ-ARCH-6 | Each package has one constants file for the values of `00`, each cited by ID. |
| REQ-ARCH-7 | An API newer than iOS 18 is used only behind an availability check, with a working path for iOS 18. |

## 3. Repository layout

```
CLAUDE.md, README.md, TODO.md, OPEN_QUESTIONS.md, LICENSE
PLAN.md                      the milestone plan (not written yet)
docs/spec/                   this spec
docs/design-notes.md         the archived plan: background only
PronunciationDict.xcodeproj
App/                         the app; a synchronized folder
  Resources/dictionary.sqlite    the dictionary (Git LFS)
Packages/
  PronounceKit/
  PronounceStore/
  PronounceFallback/
  PronouncePipeline/
    Sources/PronouncePipeline/Importers/   one file per source
data/
  sources.json               the source manifest
  overrides.jsonl            hand-written entries
  generated/                 bulk AI answers and their instructions
  eval/                      the test set and results
  fixtures/                  fixture records and the fixture dictionary
  raw/, work/, out/          downloads, importer output, reports (not in git)
```

## 4. The quality gate (REQ-DEV)

| ID | Rule |
|---|---|
| REQ-DEV-1 | One command, `make check`, is the only definition of "green". It runs every check below and fails if any one fails. |
| REQ-DEV-2 | The checks run in parallel lanes: format, lint, package tests, and the app build with its UI smoke tests. Package tests themselves run in parallel. |
| REQ-DEV-3 | Style is checked by swift-format and SwiftLint (D-37), configured so that they do not contradict each other. An exception is a single line with its reason; nothing is switched off wholesale. |
| REQ-DEV-4 | Every declaration has a doc comment: a one-line summary, each parameter, the return value, and each thrown error. This includes private declarations and test helpers. A test named for a requirement ID is exempt (D-38). The linters enforce this; a small tested script checks what they cannot. |
| REQ-DEV-5 | Tests use Swift Testing. Where possible there is one test per requirement, named for its ID. Tests are deterministic: no network, no real clock, no waiting, and stub engines in place of models. Every bug fixed gets a regression test. |
| REQ-DEV-6 | Each package's tests cover at least P-DEV-1 of its lines. SwiftUI view code is checked by the UI smoke tests instead (`06` §8). |
| REQ-DEV-7 | Compiler warnings are errors in every target. |
| REQ-DEV-8 | The gate uses the fixture dictionary. It also checks that `App/Resources/dictionary.sqlite` is a real database of the supported schema version, once one has been committed. |
| REQ-DEV-9 | The speed and size budgets (P-DEV-3 to P-DEV-6) are measured against the full dictionary before each release, not in every gate run. |
| REQ-DEV-10 | A developer's Mac needs Xcode (P-VER-5), SwiftLint, and Git LFS. Nothing else. |
