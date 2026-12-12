---
paths:
  - "App/**/*.swift"
  - "Packages/**/*.swift"
---

# Swift conventions

- Follow the Swift API Design Guidelines. Types and protocols are UpperCamelCase; everything else is lowerCamelCase.
- Acronyms keep one case throughout: `IPAValidator`, `ipaString`, never `Ipa` or `iPA`.
- One primary type per file, and the file is named after it (`RespellingConverter.swift`). Extensions of another type go in `Type+Topic.swift`.
- Tests use Swift Testing (`import Testing`, `@Test`, `#expect`), not XCTest. A test file mirrors its source file: `RespellingConverter.swift` is covered by `RespellingConverterTests.swift`.
- Never declare a type named `PronounceKit`, `PronouncePipeline`, or `PronunciationDict`. A type that shares its module's name makes module-qualified references ambiguous.
- `PronounceKit` has no package dependencies and imports no UI framework. Anything that needs SwiftUI, GRDB, or the network belongs in `App/` or `PronouncePipeline`.
- The app's minimum is iOS 18. Guard anything newer with `#available`; the Apple LLM path needs iOS 26.
- The app target uses Swift 5 language mode with `MainActor` default isolation. The packages use Swift 6 language mode with no default isolation. Code moved between them may need isolation annotations.
