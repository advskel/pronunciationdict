# pronunciation-dict

An iOS app that shows how to say a word or name, as IPA and as a
plain-letter respelling. For example, *Peabody* is /ˈpibədi/, or
PEE-buh-dee. American English first.

**Status:** project scaffolding. Nothing is built yet. The design is in
[PLAN.md](PLAN.md), what is still undecided is in
[OPEN_QUESTIONS.md](OPEN_QUESTIONS.md), and loose tasks are in
[TODO.md](TODO.md).

## Layout

| Path | What it holds |
|---|---|
| `App/` | SwiftUI app (target `PronunciationDict`), iOS 18 and later |
| `Packages/PronounceKit/` | Core logic, as a pure-Swift package with no dependencies |
| `Packages/PronouncePipeline/` | Swift command-line tool that builds the pronunciation database |
| `data/` | Hand-written overrides; downloaded sources and built databases (not in git) |
| `server/` | Online fallback server |
| `specs/` | One spec per milestone |

## Tools

Xcode 27.2 (Swift 6.4), and nothing else. The project file uses Xcode
27's JSON format.

Build and test commands are in [CLAUDE.md](CLAUDE.md).
