# 06 — The app

The SwiftUI app, target `PronunciationDict`: iOS 18 or later, iPhone and
iPad, Swift 6 language mode (D-23). It links `PronounceKit`,
`PronounceStore`, and `PronounceFallback`.

## 1. Screens (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-1 | The app has three screens. **Search** is the root: a search field with one content area below it. **Favorites** and **Settings** open from buttons on Search. Settings leads to Data sources, Licenses, and About. |
| REQ-UI-2 | The content area shows one thing at a time: recent searches (empty field), suggestions (while typing), or a result (after a submit). |
| REQ-UI-3 | On iPad the same screens are used, with the content kept to a readable width. Every orientation is supported. |
| REQ-UI-4 | Version 1 is in English. Every string is in a String Catalog. |

## 2. Searching (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-5 | The search field has autocorrection and autocapitalization off, a clear button, and a return key labeled Search. |
| REQ-UI-6 | While the user types, the area shows suggestions (REQ-SRCH-2), computed after the pause of P-SRCH-1. Tapping one submits it. |
| REQ-UI-7 | With an empty field, the area shows recent searches (REQ-USR-1). Tapping one submits it. A swipe deletes one, and a Clear button deletes all. |
| REQ-UI-8 | A submit runs the lookup flow (`07` §1) and meets P-DEV-4 when the dictionary has the word. |

## 3. Results (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-9 | A result is a list of entry cards. Every matching entry is shown, in the order of REQ-FLOW-4: generic entries (`word`, `name`) before specific ones. A `word` and a `name` entry with the same pronunciations are shown as one card. |
| REQ-UI-10 | A card shows the spelling; a line with the kind and the context ("Place · Peabody, Massachusetts") and the detail if there is one; then each pronunciation in order. |
| REQ-UI-11 | An American English pronunciation shows its label (P-ENT-2), its IPA between slashes, its respelling (`03` §5), and its note. An original-language pronunciation shows its label and its IPA only. |
| REQ-UI-12 | **Weak answers are flagged, and only they are** (D-36). A pronunciation labeled `ai` or `guess` carries a clear warning in words, with an icon. A pronunciation that has the override list among its sources carries a small "Checked" mark. Every other pronunciation shows its source names and nothing more. |
| REQ-UI-13 | Tapping a source name opens the data sources screen. A pronunciation from Wikipedia links to its article. |
| REQ-UI-14 | Each card has a favorite button, and Copy and Share actions (D-14). The copied text is one line: `Peabody (Peabody, Massachusetts): /ˈpibədi/, PEE-buh-dee`. |
| REQ-UI-15 | A derived result names what it was built from ("from *delulu*"). A corrected result has a line above it: "Showing results for *Worcester*. Search instead for *worcseter*." A "Did you mean" list shows its words as buttons. |

## 4. States (REQ-UI)

| State | The area shows |
|---|---|
| Empty field | Recent searches, or a one-line hint when there are none |
| Typing | Suggestions |
| Found, derived, or saved | Entry cards |
| Corrected | The correction line, then entry cards |
| Guessing | The small model's card at once, and a quiet progress mark while Apple's on-phone model answers. Cards update in place (REQ-FB-6) |
| Nothing | "No pronunciation found", with any "Did you mean" words. Only when no step gave a result |
| Dictionary problem | A plain message that the dictionary is missing or too new for this version (REQ-DB-3). Search is disabled |

REQ-UI-16: the app shows no error from a model or from Apple's services
(REQ-FB-1). The only error the user can see is the dictionary problem.

## 5. Favorites, settings, and credits (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-17 | Favorites lists saved entries, newest first, each with its first pronunciation. Tapping one runs a lookup of its spelling. A swipe removes one (REQ-USR-2). |
| REQ-UI-18 | Settings has a Clear History button, which deletes all recent searches and saved answers after a confirmation. It has no switch: Apple's on-phone model answers whenever it is available (D-50). |
| REQ-UI-19 | Data sources lists every source from the dictionary's `source` table, with its license and credit and a link. It says that the dictionary is CC BY-SA 4.0 and where to download it (`09` §2). |
| REQ-UI-20 | About shows the app version, the dictionary's data version, and links to the repository and the privacy policy. Licenses shows the license text of each bundled package and data source. |

## 6. Audio (REQ-UI), conditional

Audio ships only if the test of REQ-UI-21 passes (D-15).

| ID | Rule |
|---|---|
| REQ-UI-21 | **The test.** On iOS 18.0 and on the current iOS, the system speech engine speaks 20 chosen words from their IPA, and the owner judges each by ear against the IPA. Audio ships if at least 18 are right on both. Otherwise REQ-UI-22 is removed and nothing else changes. |
| REQ-UI-22 | Each American English pronunciation has a speak button. It speaks that pronunciation's IPA with the system's US English voice. Original-language pronunciations are not spoken. The button respects the silent switch only as the system does, and stops when another starts. |

## 7. Accessibility (REQ-A11Y)

| ID | Rule |
|---|---|
| REQ-A11Y-1 | Every control and card works with VoiceOver. A pronunciation is read as its label, then its respelling; its IPA is a separate element, so VoiceOver does not read symbols in the middle of a sentence. |
| REQ-A11Y-2 | Text follows Dynamic Type through the largest accessibility sizes without being cut off. |
| REQ-A11Y-3 | No meaning is carried by color alone: a weak-answer flag has words and an icon. Light and dark appearance both meet system contrast. |
| REQ-A11Y-4 | Reduce Motion is honored. |

## 8. Flow tests (REQ-UITEST)

The gate runs no UI tests (D-56). Each flow below is tested one level
below the screen instead: a Swift Testing test of the logic behind the
screen, run on the Mac against the fixture dictionary and stub engines
(D-59). The screen itself is checked by hand, as exact steps in the
report of the milestone that builds the flow.

1. Type a word, submit, and see its card with IPA and respelling.
2. Submit a word with one typo and see the correction line.
3. Submit a word the dictionary lacks and see a flagged guess.
4. Add a favorite, relaunch, and find it in Favorites.
5. Submit a word the dictionary lacks while a stub of Apple's on-phone
   model answers, and see its answer join the small model's guess
   (D-50).
