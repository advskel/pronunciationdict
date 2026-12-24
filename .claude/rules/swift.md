---
paths:
  - "App/**/*.swift"
  - "Packages/**/*.swift"
---

# Swift conventions

- Follow the Swift API Design Guidelines. Types and protocols are UpperCamelCase; everything else is lowerCamelCase.
- Acronyms keep one case throughout: `IPAValidator`, `ipaString`, never `Ipa` or `iPA`.
- One primary type per file, and the file is named after it (`RespellingConverter.swift`). Extensions of another type go in `Type+Topic.swift`.
- Tests use Swift Testing (`import Testing`, `@Test`, `#expect`). There is no XCTest and no UI test target (D-56). A test file mirrors its source file: `RespellingConverter.swift` is covered by `RespellingConverterTests.swift`.
- Name a test for the requirement it checks: a name in backticks that starts with the ID as the spec writes it, with `@Test` on the line above, such as ``internal func `REQ-KEY-1 the search key ignores case`()``. An ID of any kind counts: `REQ-`, `D-`, `P-`, or `A-` (REQ-DEV-5, D-52). Cite requirement IDs in a comment where a rule is enforced.
- Every declaration outside a function body has a `///` doc comment: a one-sentence summary, then `- Parameter name:` (or a `- Parameters:` list) for each parameter by the name the body uses, `- Returns:` for a value, and `- Throws:` for a thrown error, each with text on its own line. This covers private declarations, test helpers, suites, overrides, `deinit`, a view's `body`, and the `package` constant of a manifest. Nothing inside a function body needs one. A test named for a requirement ID is exempt (REQ-DEV-4, D-55). `make lint` checks it.
- Layout is swift-format's: 4 spaces, at most 100 columns (P-DEV-7). Run `make fmt`. Every SwiftLint rule is on unless `.swiftlint.yml` lists it with a reason (D-53), so write the access level on every declaration (`internal`, `private`), keep one type to a file, and name numbers other than 0 and 1. An exception is one `// swiftlint:disable:this <rule>` line with its reason in a comment.
- Warnings are errors in every target (REQ-DEV-7). A new package sets `.treatAllWarnings(as: .error)` on each target.
- Values from `docs/spec/00-parameters.md` live in one constants type per package, cited by ID, which may be split by topic into `Type+Topic.swift` files. Never inline one (REQ-ARCH-6).
- Never declare a type named `PronounceKit`, `PronounceStore`, `PronounceFallback`, `PronounceFlow`, `PronouncePipeline`, `PronounceGate`, or `PronunciationDict`. A type that shares its module's name makes module-qualified references ambiguous.
- `PronounceKit` has no package dependencies and imports only Foundation. Database code belongs in `PronounceStore`, model engines in `PronounceFallback`, the lookup and the state behind each screen in `PronounceFlow` (D-124), and SwiftUI views in `App/` (REQ-ARCH-1, REQ-ARCH-2).
- The app's minimum is iOS 18. Guard anything newer with `#available`, with a working path for iOS 18; Apple's on-phone model needs iOS 26 (REQ-ARCH-7).
- Every target is to use the Swift 6 language mode (D-23). The app target keeps `MainActor` default isolation; the packages have no default isolation, so code moved between them may need isolation annotations.
