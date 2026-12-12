---
paths:
  - "App/**/*.swift"
  - "Packages/**/*.swift"
---

# Swift conventions

- Follow the Swift API Design Guidelines. Types and protocols are UpperCamelCase; everything else is lowerCamelCase.
- Acronyms keep one case throughout: `IPAValidator`, `ipaString`, never `Ipa` or `iPA`.
- One primary type per file, and the file is named after it (`RespellingConverter.swift`). Extensions of another type go in `Type+Topic.swift`.
- Tests use Swift Testing (`import Testing`, `@Test`, `#expect`), not XCTest. A test file mirrors its source file: `RespellingConverter.swift` is covered by `RespellingConverterTests.swift`. Name a test for the requirement it checks, and cite requirement IDs where a rule is enforced (REQ-DEV-5).
- Every declaration has a `///` doc comment with a one-line summary, each parameter, the return value, and each thrown error, private declarations and test helpers included. A test named for a requirement ID is exempt (REQ-DEV-4).
- Values from `docs/spec/00-parameters.md` live in one constants file per package, cited by ID. Never inline one (REQ-ARCH-6).
- Never declare a type named `PronounceKit`, `PronounceStore`, `PronounceFallback`, `PronouncePipeline`, or `PronunciationDict`. A type that shares its module's name makes module-qualified references ambiguous.
- `PronounceKit` has no package dependencies and imports only Foundation. Database code belongs in `PronounceStore`, model engines in `PronounceFallback`, and UI in `App/` (REQ-ARCH-1, REQ-ARCH-2).
- The app's minimum is iOS 18. Guard anything newer with `#available`, with a working path for iOS 18; Apple's on-phone model needs iOS 26 and its cloud model iOS 27 (REQ-ARCH-7).
- Every target is to use the Swift 6 language mode (D-23). The app target keeps `MainActor` default isolation; the packages have no default isolation, so code moved between them may need isolation annotations. Until the first milestone changes it, the Xcode project still sets Swift 5 for the app.
