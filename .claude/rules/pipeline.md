---
paths:
  - "Packages/PronouncePipeline/**"
---

# Pipeline conventions

The pipeline's spec is `docs/spec/05-pipeline.md` and `08-ai-answers-evaluation.md`. Read them before changing anything here.

- One importer per source in `Sources/PronouncePipeline/Importers/`, named after the source: `CMUdictImporter.swift`, `MisakiImporter.swift`, `WikipediaImporter.swift`.
- Use `PronounceKit` for folding, IPA validation, and notation conversion, `PronounceStore` for the schema and SQL, `PronounceFallback` for the model engines and the evaluation's loop (`EvaluationRun`), and `PronounceFlow` for the cards the review's lines are made from (REQ-REV-5). Never reimplement them here: the app must fold, validate, and ask the engines exactly as the pipeline does (REQ-PIPE-4, REQ-FB-10).
- Importers emit records whose American English IPA is already valid (`docs/spec/03-pronunciation.md` §2). They never emit respellings, and they reject a row rather than guess (REQ-IMP-1, REQ-IMP-2).
- Only `fetch` uses the network. Inputs are read from `data/raw/`; importer output goes to `data/work/` and reports to `data/out/`. None of the three is in git.
- The approved third-party packages are swift-argument-parser and SwiftSoup (D-26), and swift-bart-g2p, which comes through `PronounceFallback` (D-258). Adding another needs the owner's approval. `PronounceKit` takes none.
- Nothing here is ever linked into the app, and the package stays out of the Xcode project.
- Read Misaki's `us_gold.json` and `us_silver.json` directly. Do not call the Misaki library: its fallback is eSpeak NG (GPL).
- There is no API key in this project (D-35). Bulk AI answers are made in Claude Code and only checked here.
