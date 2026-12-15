# pronunciation-dict

An iOS app that shows how to say a word or name, as IPA and as a
plain-letter respelling. For example, *Peabody* is /ˈpibədi/, or
PEE-buh-dee. American English first.

**Status:** M0 to M10 and the first review (R1) are done: the quality
gate, the early checks (results in
[docs/early-checks.md](docs/early-checks.md)), the core logic, the
dictionary file, the pipeline with a dictionary from six sources
(Wiktionary among them, with the original pronunciations of
loanwords, and Wikipedia, with places, people, and organizations in
their contexts), and a first app that looks a word up, shows its cards,
and links each Wikipedia pronunciation to its article.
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
| `Packages/PronounceStore/` | The dictionary file: its schema, writer, and read-only reader, on GRDB |
| `Packages/PronouncePipeline/` | Swift command-line tool that builds the dictionary: `fetch`, `import`, `build`, `fixture`, and `report` so far |
| `Packages/PronounceFlow/` | The logic behind the app's screens: the lookup, the screen's state, and the result cards (D-124) |
| `Packages/PronounceGate/` | The gate's own tool: the doc-comment, coverage, and version checks |
| `Makefile` | `make check`, the gate; `make help` lists the rest |
| `licenses/` | Third-party license texts |
| `data/` | The source manifest (`sources.json`), the override list, the fixture records and the fixture dictionary (`fixtures/`), and other inputs; downloads, importer output, and build output are not in git |

One more package is specified and not created yet: `PronounceFallback`
(the on-phone models).

## Tools

Xcode 27.3 (Swift 6.4, with swift-format inside), SwiftLint 0.65.1, and
Git LFS. Nothing else. `make check` refuses to run with another Xcode or
SwiftLint. Its first run downloads the pinned packages: GRDB,
swift-argument-parser, and swift-syntax for the gate's tool. Run it from a folder that is not under `/tmp` or `/var`:
the analyzer lane cannot read the app's build log there, and fails. The project file uses Xcode 27's JSON format.

The code is under the MIT license ([LICENSE](LICENSE)).

Build and test commands are in [CLAUDE.md](CLAUDE.md).
