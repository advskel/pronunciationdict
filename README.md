# pronunciation-dict

An iOS app that shows how to say a word or name, as IPA and as a
plain-letter respelling. For example, *Peabody* is /ˈpibədi/, or
PEE-buh-dee. American English first.

**Status:** the spec is written; nothing is built yet. What version 1 is
lives in [docs/spec/](docs/spec/README.md). What is still undecided is in
[OPEN_QUESTIONS.md](OPEN_QUESTIONS.md), and loose tasks are in
[TODO.md](TODO.md).

## Layout

| Path | What it holds |
|---|---|
| `docs/spec/` | The spec: the source of truth for version 1 |
| `docs/design-notes.md` | The archived plan the spec was written from; background only |
| `App/` | SwiftUI app (target `PronunciationDict`), iOS 18 and later |
| `Packages/PronounceKit/` | Core logic, as a pure-Swift package with no dependencies |
| `Packages/PronouncePipeline/` | Swift command-line tool that builds the dictionary |
| `data/` | The override list and other inputs; downloads and build output are not in git |

Two more packages are specified and not created yet: `PronounceStore`
(database code) and `PronounceFallback` (the on-phone models).

## Tools

Xcode 27.2 (Swift 6.4). The spec also calls for SwiftLint and Git LFS.
The project file uses Xcode 27's JSON format.

Build and test commands are in [CLAUDE.md](CLAUDE.md).
