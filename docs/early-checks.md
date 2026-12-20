# Early checks (M1)

What M1 checked on December 12, 2026, before any code depended on it
(`PLAN.md` M1). Each answer is also recorded in the spec. The harnesses
for the small model, Apple's model, and the schema were thrown away.
Each section says how its check was run, so it can be run again.

**Machine:** MacBook Pro, M4 Pro, 24 GB; macOS 27.2.1 (26B131); Xcode
27.2 (27B52). Simulator runtimes: iOS 18.0 (22A3351) and iOS 27.2
(24B8117).

## 1. Audio: does IPA speech work? (REQ-UI-21, D-15)

**Answer: no.** The system voice said almost every word wrong from its
IPA, on both iOS versions and by both methods, so audio leaves version 1
(D-70). REQ-UI-22 is removed and the test screen deleted.

- **What:** a debug-only screen spoke each of the 20 words of
  `docs/spec/06-app.md` table 6.1 (D-64, D-69). D-69 swapped in names
  that a voice reading the spelling gets wrong, so a right answer would
  show that the IPA was used.
  - **Text:** the spelling, with the stored IPA, unchanged, over the
    whole string.
  - **Voice:** `AVSpeechSynthesisVoice(language: "en-US")`, the system's
    default US English voice (D-65).
  - **Contrast:** a "Spelling only" button spoke the plain spelling.
- **Two methods, both iOS 16 and later:**
  1. `AVSpeechSynthesisIPANotationAttribute` on an attributed string.
  2. SSML, `<speak><phoneme alphabet="ipa" ph="…">spelling</phoneme></speak>`
     through `AVSpeechUtterance(ssmlRepresentation:)`. The owner asked to
     try it after the first method failed.
- **Where:** iOS 18.0 on the iPhone 16 simulator, and iOS 27.2.1 on the
  owner's iPhone 16 Pro Max (D-64).

| Method | iOS 18.0, simulator | iOS 27.2.1, iPhone |
|---|---|---|
| IPA attribute | almost all wrong | "IPA reading completely wrong", the same as the simulator |
| SSML phoneme | still basically all wrong | still basically all wrong |

The pass mark was 18 of 20 on both (D-65). With the IPA, the plain
spelling was closer than the IPA reading, though not always right.

- **What the engine shows.** On the Mac, the same engine (voice
  Samantha, `com.apple.voice.compact.en-US.Samantha`) was asked for its
  phoneme markers while rendering to buffers.
  - It reports none for this voice, so it does not say how it read our
    symbols.
  - The IPA renderings do run longer than the spellings: Billerica 102
    buffers against 66, Baton Rouge 103 against 85, Peabody 89 against
    70. So the engine applies the IPA, but misreads it.
  - With no phoneme output to learn from, a symbol mapping could only be
    guessed, so none was tried.
- **Also seen:** nothing plays when the iPhone's silent switch is on.
  The utterances used the app's default audio session, which obeys the
  switch.
- **Not yet tried:** IPA rewritten in the style Apple's voice expects. Our
  symbols may be what it misreads, since both methods failed alike and
  the IPA renderings ran long. That check is O-31. A voice from a
  service the user holds a key for is O-30. Table 6.1 stays in the spec
  for either rerun. *Tried in M21, and it passed: §6 (D-333).*

## 2. The small model on iOS 18 (O-9, REQ-FB-2)

**Answer: yes.** swift-bart-g2p 0.4.0 builds for iOS 18 without any
change, loads its weights, and answers on the iOS 18.0 simulator.

- **Package:** `github.com/Jud/swift-bart-g2p`, tag 0.4.0 (`1ed781e`),
  Apache-2.0. Its manifest lists only `.macOS(.v14)`. That does not stop
  iOS: SwiftPM gives a platform that isn't listed its default minimum.
  The code imports only Accelerate and Foundation. Its resources come to
  about 3.3 MB (weights 3.0 MB). The weights come from Hugging Face
  `PeterReid/graphemes_to_phonemes_en_us`, also apache-2.0.
- **How:** a throwaway package (iOS 18, macOS 15) depending on
  `exact: "0.4.0"`, with one Swift Testing test. It was built with
  `xcodebuild -scheme BartProbe-Package -destination 'generic/platform=iOS' build`
  (exit 0), then tested with
  `-destination 'platform=iOS Simulator,OS=18.0,name=iPhone 16'`.
  Each word was lowercased and predicted on its own (REQ-FB-2), five
  times each.
- **Time on the iOS 18.0 simulator, optimized build** (Release with
  testability). The simulator runs at the Mac's CPU speed, so a phone
  will be slower:

  | Step | Time |
  |---|---|
  | Loading the model (`BARTG2P.fromBundle()`) | 1.5 ms |
  | First word, which loads the model's lazy parts | 13.8 ms |
  | Each word after that (120 runs) | median 2.7 ms, max 5.4 ms |

  An unoptimized Debug build is about nine times slower (median 24.5 ms).
- **Its answers** (Misaki notation, read later per `03` §3.2): peabody
  `pˈibˌɑdi`, worcester `wˈɜɹstəɹ`, leominster `lˈiəmˌɪnstəɹ`, billerica
  `bəlˈɛɹəkə`, koch `kˈOʧ`, drawing `dɹˈɔɪŋ`, courtship `kˈɔɹtʃɪp`, pho
  `fˈO`, houston `hˈWstᵊn`, yarmouth `jˈɑɹməθ`, cairo `kˈIɹO`, saoirse
  `sˈWˌɜɹs`, missouri `məzˈʊɹi`, versailles `vˈɜɹsAlz`, southwark
  `sˈWθwˌɔɹk`, la `lɑ`, jolla `ʤˈɑlə`, mount `mˈWnt`, desert `dəzˈɜɹt`,
  baton `bˈætᵊn`, rouge `ɹˈuʒ`, guyana `ɡIˈɑnə`, beijing `bˌAʤˈɪŋ`,
  martha's `mˈɑɹθˌAz`. An apostrophe in the input is accepted.
- **For M16:** `BARTG2P` is a `final class` that is not `Sendable`. Its
  lazy state (the overrides, the trigram model, the reranker) changes on
  first use, so `PronounceFallback` must keep it in one isolation domain.
- D-68 did not come into play.

## 3. Apple's on-phone model from the Mac (O-13, REQ-EVAL-4, REQ-FB-3)

**Answer: yes.** A compiled command-line tool on macOS 27.2.1 calls
Apple's on-device model, with guided generation.

- **How:** a throwaway executable package (macOS 26), built with
  `swift build -c release` and run from the shell. Apple Intelligence
  was on. It used `SystemLanguageModel.default.availability`, then for
  each word a new `LanguageModelSession(instructions:)` with
  `respond(to:generating:)`. The `@Generable` answer had REQ-FB-3's shape:
  `ipa`, and optionally `kind`, `context`, `originalLanguage`, and
  `originalIPA`. The instructions gave the symbol set of `03` §2 and
  three examples (Peabody, Worcester, Koch).
- **Result:** availability `available`. 18 of 18 queries answered with
  no error: median 1.27 s a word, max 2.53 s (the first call).
- **What the answers look like.** Accuracy is M19's job, but the form
  matters for REQ-FB-3 and REQ-CONV-1:
  - The answers often leave the instructed symbol set: `ː`, `r`, `e`,
    `ɜr`, and a dot inside a word.
  - `kind` sometimes holds a value outside P-ENT-1, such as "street" or
    "courtship".
  - Examples: Leominster `ˈliːmɪnster`, pho `ˈfɔː`, La Jolla `ˈloʊdʒə`,
    Baton Rouge `ˈbɑtən ˈruːʒ`, Beijing `ˈbeɪdʒɪŋ`, Saoirse `ˈsoʊrʃə`.
  - REQ-FB-9's validation and the general IPA reader of `03` §3.1 will
    do real work here.
- O-28 (whether the Mac runs the same model version as a phone) stays
  open, for M17 and M19.

## 4. The dictionary schema on iOS 18.0 (`04` §3)

**Answer: it works.**

- **How:** GRDB 7.12.1, the latest 7.x, as P-VER-7 allows, in a
  throwaway package with one Swift Testing test. It ran on the iOS 18.0
  iPhone 16 simulator, and on the iOS 27.2 iPhone 17 simulator for
  comparison. The test:
  - ran the `04` §3 DDL word for word;
  - inserted entries for Peabody (name and place), São Paulo, and Łódź;
  - ran `VACUUM`, which must run outside a transaction
    (`writeWithoutTransaction`);
  - reopened the file read-only (`Configuration.readonly`) and ran the
    four reads of `04` §4.
- **SQLite:** 3.43.2 on iOS 18.0 and 3.54.0 on iOS 27.2. FTS5 is
  compiled in on both.
- **Results**, the same on both versions:
  - **REQ-READ-1:** the entries for `peabody`, with their pronunciations
    and sources, come back in `sort` and `position` order.
  - **REQ-READ-2:** every search key.
  - **REQ-READ-3:** a prefix `MATCH` joined to `entry` by rowid.
    `"sao"* "pau"*` finds São Paulo (accents ignored), `"peab"* "mass"*`
    finds Peabody, Massachusetts, and `"brazil"*` finds São Paulo by its
    context.
  - **REQ-READ-4:** every source.
  - **The contentless table** returns NULL for its columns, so the full-
    text read must join `entry`, as expected for `content=''`.
  - **The read-only file** refuses a write ("attempt to write a readonly
    database"), as REQ-DB-1 and REQ-SEC-3 want.
- **Found:** `"lod"*` does not find Łódź. The tokenizer removes accents
  but keeps ł (and the other letters of P-KEY-1), while the search key
  folds them. Recorded as O-29, for M4.

## 5. Snapshots (D-66, D-67, REQ-SRC-2, REQ-SRC-4)

**Done.** Both snapshots are in `data/raw/` and, as archives, in iCloud
Drive.

- **VOA Pronunciation Guide** (`https://pronounce.voanews.com/`). The
  site still works, and its newest entry is from March 2025. Its
  robots.txt (updated 2022-04-19) disallows only `/admin` and `/classes`.
  - **The download:** 7,067 requests from 19:31 to 22:01 UTC on
    2026-12-12, one at a time, one second apart, with the User-Agent
    `pronunciation-dict snapshot (one-off)`. Every request returned
    HTTP 200, with no retries and no failures.
  - **Saved under `data/raw/voa/2026-12-12/`** (48 MB on disk):
    - `detail/<id>.html`: all 6,986 entries the listings name. Every
      page holds its respelling ("How do you say …?").
    - `pages/`: 80 pages. They are every listing page of `browse-all.php`
      for its five tabs (A–D, E–J, K–N, O–S, T–Z), plus the home, help,
      pronunciation key, languages, correctness, about, region, and
      "what's hot" pages.
    - `robots.txt`, `ids.txt`, `index.tsv` (URL, file, status, bytes,
      SHA-256, time), and `crawl.log`.
  - Audio is not saved (D-67).
- **Say How?** has moved. `https://www.loc.gov/nls/other/sayhow.html`
  now redirects to the page's new address:
  - first, 302 to `…/guidelines-and-specifications/nls-other-writings-say-how/`;
  - then, 301 to `https://www.loc.gov/nls/who-we-are/guidelines-and-specifications/say-how/`.

  M11's manifest should use the final address. The page is 576,016
  bytes, "Updated January 2025", with about 11,000 entry lines. It is
  saved under `data/raw/sayhow/2026-12-12/` as `say-how.html` (SHA-256
  `45c89047fe1372070f47b33b63c06225f2960b9b81665a20e306ae554b07e2e7`),
  with `headers.txt` and `fetch.txt`.
- **Archives,** in iCloud Drive at `pronunciation-dict/snapshots`
  (D-66). A copy of each is also in `data/raw/snapshots/`. Each iCloud
  copy matches its original byte for byte.

  | File | Bytes | SHA-256 |
  |---|---|---|
  | `voa-2026-12-12.tar.gz` | 2,847,449 | `dfc38748429ab82b370444c358db5220823c53193a2a61b167d05a59b966bdf1` |
  | `sayhow-2026-12-12.tar.gz` | 181,223 | `102948fe0e0357bd941e61d6f63045b812fbebd34792d37e47a46a0617157df6` |

- **Found:** macOS does not let the terminal write into iCloud Drive
  ("Operation not permitted", even outside the agent's sandbox). So the
  owner copies each archive there in Finder, and the agent checks the
  hashes.

## 6. Audio again, with the IPA in Apple's style (O-31, D-330, M21)

**Answer: yes.** On December 19, 2026 the owner judged the 20 words of table 6.1 spoken from
IPA in Apple's style and found that they pass (D-65's 18 of 20) on the iPhone 16 simulator with
iOS 18.0 and on the owner's iPhone 16 Pro Max. Speech comes back in a milestone of its own
before R4 (D-333, reversing D-70).

- **What changed from §1:** each word's IPA was given to its own word of the spelling, not
  over the whole string, and written with a dot between syllables and a tie bar in each
  two-letter sound (eɪ aɪ aʊ oʊ ɔɪ tʃ dʒ as e͡ɪ a͡ɪ a͡ʊ o͡ʊ ɔ͡ɪ t͡ʃ d͡ʒ), the stress marks where
  our IPA has them. Example: *Mount Desert* ˌmaʊnt dɪˈzɝt became ˌma͡ʊnt on *Mount* and
  dɪ.ˈzɝt on *Desert*. The style came from a published example (*iPhone* ˈa͡ɪ.ˈfo͡ʊn) and Apple's
  forum's advice to mark each word.
- **Method:** `AVSpeechSynthesisIPANotationAttribute` on each word's range of an attributed
  string, `AVSpeechSynthesisVoice(language: "en-US")`, the audio session in the playback
  category (so the silent switch does not mute it).
- **Variants:** A as above; B the same with r for ɹ and g for ɡ; C our stored IPA, word by
  word, unchanged. The owner heard A and B as "basically the same". The plain spelling also got
  most words right, except where the word has a variant pronunciation, such as *Peabody*.
- **Harness:** a throwaway screen in a separate worktree, never committed, deleted after.

## 7. Speech as built (M25, D-338, D-339, REQ-UI-21)

- **Date:** December 19, 2026, by the owner, by ear.
- **Devices:** the iPhone 16 simulator on iOS 18.0, and the owner's iPhone on the current iOS.
- **How:** a Debug build's Settings › Speech check (REQ-UI-31), which speaks each row through
  the app's own converter (`SpeechForm`, `03` §8) and player (`SpeechPlayer`,
  `SystemSpeechVoice`): the 20 words of table 6.1 and the 5 examples of table 8.2.
- **Result: passed.** At least 18 of the 20 words were right on both devices. *Worcester*
  ˈwʊ.stɚ, *Cairo* ˈkɛɹ.o͡ʊ, and *Missouri* mɪ.ˈzʊɹ.ə, which our syllables split unlike M21's
  hand-written strings, sounded right, so D-338's fallback is not used. *Fond du Lac* and
  *Grand Prix*, with the whole speech form on the whole spelling, followed the IPA, so D-339's
  fallback is not used. *Wilkes-Barre* and *Aix-en-Provence* were right. On the iPhone, a word
  played on silent and lowered music that came back after it; a second tap started the word
  over; VoiceOver read the respelling, "IPA, …", then "Listen, button".
- **Repeat:** after each iOS update (`TODO.md`, D-341).

