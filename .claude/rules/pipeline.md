---
paths:
  - "Packages/PronouncePipeline/**"
---

# Pipeline conventions

- One importer per source in `Sources/PronouncePipeline/Importers/`, named after the source: `CMUdictImporter.swift`, `MisakiImporter.swift`, `WikiPronImporter.swift`.
- Use `PronounceKit` for key folding, IPA validation, and Misaki-to-IPA conversion. Never reimplement them here: the app must fold and validate exactly as the pipeline does.
- Importers emit IPA only, already converted to the target symbol set in PLAN.md section 6. They never emit respellings.
- Read inputs from `data/raw/` and write outputs to `data/out/`, relative to the repository root. Neither folder is in git.
- This package may take package dependencies; `PronounceKit` may not. Which parsing packages to use is an open question (`OPEN_QUESTIONS.md`).
- Nothing here is ever linked into the app, and the package stays out of the Xcode project.
- Read Misaki's `us_gold.json` and `us_silver.json` directly. Do not call the Misaki library: its fallback is eSpeak NG (GPL).
