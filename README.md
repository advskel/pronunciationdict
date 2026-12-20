# Say Me

Say Me (repository `pronunciation-dict`) is an iOS app that shows how
to say a word or name, as IPA and as a plain-letter respelling. For example, *Peabody* is /ˈpibədi/, or
PEE-buh-dee. American English first.

**Status:** M0 to M21, M24, M25, and the reviews R1 to R3 are done: the
evaluation set and its scores (M18, M19), bulk AI answers for the words
and places the sources lack (M20), accessibility, iPad, the name, and
the icon (M21), and speech (M25): a Listen button says each American
English pronunciation in the system's US English voice, from its IPA
written in Apple's style. Next is R4, the final review.
Built so far: the
quality gate, the early checks (results in
[docs/early-checks.md](docs/early-checks.md)), the core logic, the
dictionary file, the pipeline with a dictionary from ten sources
(Wikipedia, with places, people, and organizations in their contexts;
Say How? and the VOA Pronunciation Guide; Misaki's two dictionaries;
Wiktionary, with the original pronunciations of loanwords; AmEPD;
CMUdict; Moby Pronunciator II; and a hand-checked override list) and
three lists that carry no pronunciations (the 2020 Census's last names
and first names, and wordfreq's word frequencies), and an app that
suggests words and names while you type, forgiving typos, looks a word
up, shows its cards, and links each Wikipedia pronunciation to its
article. When a word is missing, the app matches the words of a longer
query, builds plurals, pasts, and -ing forms from their base, corrects
a typo or offers "Did you mean", and builds compounds and names from
their parts. When the dictionary has nothing, it guesses with models on
the phone (a small bundled model, and Apple's on-phone model where the
phone has it), marks the guess "May be wrong", and saves it. It keeps
recent searches, favorites, and saved guesses on the phone, copies or
shares a card's pronunciation, and credits every source and license in
Settings.
What version 1 is lives in [docs/spec/](docs/spec/README.md).
The order of the work is in [PLAN.md](PLAN.md). What is still undecided
is in [OPEN_QUESTIONS.md](OPEN_QUESTIONS.md), and loose tasks are in
[TODO.md](TODO.md).

## Layout

| Path | What it holds |
|---|---|
| `docs/spec/` | The spec: the source of truth for version 1 |
| `PLAN.md` | The milestone plan: the order of the work and how each milestone runs |
| `docs/design-notes.md` | The archived plan the spec was written from; background only |
| `docs/early-checks.md` | What M1 checked before code depended on it, and the results |
| `App/` | SwiftUI app (target `PronunciationDict`), iOS 18 and later |
| `Packages/PronounceKit/` | Core logic, as a pure-Swift package with no dependencies |
| `Packages/PronounceStore/` | The dictionary file (its schema, writer, and read-only reader) and the phone's own data (`user.sqlite`: recent searches, favorites, saved guesses), on GRDB |
| `Packages/PronouncePipeline/` | Swift command-line tool that builds the dictionary: `fetch`, `import`, `build`, `fixture`, and `report` so far |
| `Packages/PronounceFlow/` | The logic behind the app's screens: the lookup, the screen's state, and the result cards (D-124) |
| `Packages/PronounceFallback/` | The model engines that guess a word the dictionary lacks: the small on-phone model (swift-bart-g2p) and Apple's on-phone model |
| `Packages/PronounceGate/` | The gate's own tool: the doc-comment, coverage, and version checks |
| `Makefile` | `make check`, the gate; `make help` lists the rest |
| `licenses/` | Third-party license texts, and `DATA.md`: the license of each data file in git |
| `data/` | The source manifest (`sources.json`), the override list, the fixture records and the fixture dictionary (`fixtures/`), and other inputs; downloads, importer output, and build output are not in git |

## Tools

Xcode 27.3 (Swift 6.4, with swift-format inside), SwiftLint 0.65.1, and
Git LFS. Nothing else. `make check` refuses to run with another Xcode or
SwiftLint. Its first run downloads the pinned packages: GRDB and
swift-bart-g2p for the app, swift-argument-parser and SwiftSoup for the pipeline, and swift-syntax
for the gate's tool. Run it from a folder that is not under `/tmp` or `/var`:
the analyzer lane cannot read the app's build log there, and fails. The project file uses Xcode 27's JSON format.

## Licenses

The code is under the MIT license ([LICENSE](LICENSE)). The app's name,
Say Me, and its icon are not: they are reserved, all rights reserved
(D-332). The data is not under the MIT license either:

- The dictionary (`App/Resources/dictionary.sqlite`), the fixture
  dictionary, the override list, and the drop list are under CC BY-SA
  4.0 (https://creativecommons.org/licenses/by-sa/4.0/), as one work
  built from the sources that `data/sources.json` credits.
- The project's own data files are under CC BY-SA 4.0 too: the
  manifest (`data/sources.json`), the override list's evidence
  (`data/overrides-sources.tsv`), and the fixture files written by hand
  (`data/fixtures/sources.json`, `override.jsonl`, `drops.tsv`,
  `generated.jsonl`).
- The other fixture records and the pipeline's test fixtures are
  excerpts of the sources, under each source's own license: CC BY-SA
  4.0 (Wikipedia, Wiktionary, wordfreq), Apache 2.0 (Misaki), BSD
  2-clause (AmEPD, CMUdict), or the public domain (Say How?, VOA, Moby,
  the Census lists). A few of the pipeline's test files are written for
  the tests and are under the MIT license, as code.

[licenses/DATA.md](licenses/DATA.md) lists every data file in git with
its license, its credit, and how it was changed from its source; a gate
test fails when one is missing (REQ-LIC-6). The license texts of the
sources and packages are in [licenses/](licenses/).

Build and test commands are in [CLAUDE.md](CLAUDE.md).
