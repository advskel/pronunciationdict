# Release record: version 1.0

What M22 checked and decided for the release of Say Me 1.0, and the text entered in App Store
Connect. The spec's rules are in `docs/spec/`; the decisions cited are in
`docs/spec/01-requirements.md` §2.

## The build

| | |
|---|---|
| App version | 1.0 (build 2; build 1 is replaced in review, D-387) |
| Bundle identifier | `io.github.advskel.pronunciationdict` (P-VER-10) |
| Name on the home screen | Say Me (P-VER-13, D-327) |
| Name in the App Store | Say Me: Pronunciation Guide (P-VER-13, D-382) |
| Minimum | iOS 18.0, iPhone and iPad |
| Dictionary data version | 2026-12-20 |
| Apple's on-phone model | off in every build (P-FB-4, D-303) |
| Export compliance | `ITSAppUsesNonExemptEncryption` = NO: the app encrypts nothing and makes no network request of its own (REQ-PRIV-3) |

## Budgets (REQ-DEV-9)

Measured on the final dictionary. With no A12 iPhone at hand, the times are measured on the
owner's iPhone 16 Pro Max against stand-in limits, the A12's divided by 3.125 (D-368), with the
Debug-only Timing check in a Debug build compiled with the Release build's optimization
(REQ-UI-32, D-369).

| Budget | Limit | Measured | Where |
|---|---|---|---|
| P-DEV-3 suggestions, p95 | 50 ms on an A12; 16 ms on the 16 Pro Max | 20.46 ms over 6,345 queries (p99 23.51, worst 26.71) at data version 2026-12-20.6: fails, accepted for 1.0 (D-392); two words 20.90, long names the dictionary lacks 20.67 (22.75 from letter 8). It was 15.89 ms over 6,010 queries at 2026-12-20.2 (p99 18.28, worst 21.12) | iPhone 16 Pro Max, Timing check |
| P-DEV-4 exact lookup to results | 100 ms on an A12; 32 ms on the 16 Pro Max | at 2026-12-20.6: lookup alone 0.22 ms (p95 of 128); submit to first card 35.9 and 28.9 ms. At 2026-12-20.2: lookup alone 0.72 ms (p95 of 128); submit to first card, typed: 31.0 and 32.4 ms (Worcester, Peabody), tapped recent searches: 37.4 (first after launch), 28.5, 28.0, 30.0 ms; met within the spread between tries (D-380). At first: 76, 42.5, 34.8, 44.4 ms | iPhone 16 Pro Max, Timing check and the Debug line |
| P-DEV-5 dictionary file | 150 MB | 126,607,360 bytes (126.6 MB): 700,580 entries, 716,918 search keys (data version 2026-12-20.6) | Mac |
| P-DEV-6 key list in memory | 30 MB | 19,775,328 bytes (19.8 MB), loaded in 294 ms (data version 2026-12-20.6; 19.0 MB at 2026-12-20.4) | Mac, release build |

## Apple's standard license (D-356)

Read on December 20, 2026 (https://www.apple.com/legal/internet-services/itunes/dev/stdeula/).
Section a's restriction on copying, reverse engineering, modifying, and making derivative works
of the app applies "except as and only to the extent" that the licensing terms of "any
open-sourced components included with the Licensed Application" permit. The standard license
therefore gives way to the licenses of the app's open-source parts, the dictionary's CC BY-SA 4.0
included, so no custom license is added in App Store Connect, and A-17 stays. Its separate
sentence against redistributing the app concerns the app as a whole; the dictionary itself can be
had without restriction from the repository and each release (REQ-LIC-3).

First launch of a fresh install of the Release build on the iPhone 16 Pro Max: the first frame 0.43 s after iOS starts the app (most of it iOS's own start-up), the search field usable at once, and the key list loaded at 1.14 s. No launch screen is added (the owner, December 20, 2026).

On the Mac (release build, the benchmark of `CLAUDE.md`), for comparison: suggestions p95 12.01 ms
over 6,010 queries (worst 16.59 ms), exact lookups p95 0.19 ms over 128.

## The listing

Nothing in the listing or the release notes names Anthropic or its models (D-312).

| Field | Text |
|---|---|
| Name (30 characters at most) | Say Me: Pronunciation Guide |
| Subtitle (30 characters at most) | How to say words and names |
| Category | Reference; secondary: Education |
| Price | Free (D-375) |
| Availability | Every region except China mainland and the 27 EU countries (D-375, D-383) |
| Support URL | https://github.com/advskel/pronunciationdict/issues (D-374) |
| Marketing URL | https://github.com/advskel/pronunciationdict |
| Privacy policy URL | https://github.com/advskel/pronunciationdict/blob/main/PRIVACY.md (D-250) |
| Copyright | 2026 Adam Xu |
| Keywords (100 characters at most) | pronounce,IPA,say,names,dictionary,phonetic,respelling,accent,American,English,places,how to say |

**Description:**

> Type a word or a name and see how to say it, in IPA and in a plain-letter respelling: gnocchi is
> NYOH-kee. American English.
>
> Say Me's dictionary covers more than half a million words, names, and places, merged from
> Wikipedia, Wiktionary, the Library of Congress's Say How?, the VOA Pronunciation Guide, CMUdict,
> and other open sources, with the US places, surnames, and given names the others miss.
>
> • Suggestions while you type, forgiving typos.
> • Places, people, and organizations in their context, linked to their Wikipedia article.
> • Plurals, past tenses, and compounds built from their parts.
> • Listen to any American pronunciation in your device's voice.
> • For a word the dictionary lacks, a guess from a model that runs on your device, marked "May be
>   wrong", like every pronunciation not taken from a source.
> • Favorites and recent searches, kept on your device.
>
> No account, no ads, no tracking: nothing you type leaves your device. The app is open source, and
> its dictionary is free to download under CC BY-SA 4.0.

App Store Connect refuses IPA symbols such as ˈ and ə in the description, so it gives only the
respelling.

**What's new (1.0):** First release.

**Notes for App Review** (since December 21, 2026; 3,713 of the field's 4,000 characters). The
same text answers App Review's Guideline 2.1 "Information Needed" request of build 2, item by item,
as a reply in App Store Connect with the screen recording attached, and stays in the Notes field
for later submissions. It names neither Anthropic nor its models (D-312).

> 1. Screen recording: attached. It was made on an iPhone 16 Pro Max running the latest iOS, with build 1.0 (2) from TestFlight, and starts at the Home Screen.
>
> 2. Purpose and audience: Say Me shows how to say a word or a name in American English. You type it and see the pronunciation in IPA and in a plain-letter respelling (gnocchi is NYOH-kee), and you can hear it in the device's voice. It is for anyone who has to say a name or word they have only seen written: teachers reading class lists, students, people meeting colleagues, readers, travelers in the US, and English learners. Names and places are where spelling misleads most (Worcester, Siobhan, Peabody), and general dictionaries often lack them. The dictionary has about 700,000 entries and works fully offline.
>
> 3. How to use it: no account, sign-in, setup, or sample files.
> - Type in the search field; suggestions show while you type, typos forgiven. Tap one, or tap Search.
> - Each result card shows the IPA, the respelling, the source, and a speaker button that says it.
> - Places and people show their context (for example "Worcester, Massachusetts"), and a Wikipedia source links to its article in the browser.
> - A misspelling is corrected: try "worcseter".
> - Plurals and compounds are built from their parts.
> - A made-up word, such as "blorpington", gets a guess from a small model bundled in the app, marked "May be wrong".
> - Star a card to keep it in Favorites (star button at the top). Touch and hold a card to copy or share it.
> - Recent searches show when the field is empty.
> - Settings (gear): Data Sources, Licenses, About (with the privacy policy), and Clear History.
>
> 4. External services: none. The app makes no network requests of its own, has no server, analytics, ads, or accounts, and sends nothing the user types anywhere. Everything runs on the device:
> - The dictionary is a file in the app bundle.
> - The guesser is a small grapheme-to-phoneme model bundled in the app (open source, swift-bart-g2p); it runs on the device and downloads nothing.
> - Speech uses Apple's AVSpeechSynthesizer.
> - Links open in the browser.
> The dictionary was built before release from open sources. For words and names those sources lack, about 253,000 of the 700,000 entries, the developer had a cloud AI model write the pronunciations during development. They ship as fixed data, with the source shown as "AI answers" and the mark "May be wrong", like the guesses. No AI service is called while the app runs. No user data is shared with anyone (privacy label: Data Not Collected).
>
> 5. Regions: the app works the same in every region where it is offered, with the same features and content. It is not offered in China mainland, which needs an ICP filing, nor in the EU, because the developer has not made the Digital Services Act trader declaration. A later version may add the EU.
>
> 6. Third-party material: apart from the AI answers above, the dictionary is built from openly licensed or public-domain sources, credited in the app (Settings > Data Sources; license texts in Settings > Licenses):
> - Wikipedia, Wiktionary, and wordfreq: CC BY-SA 4.0
> - Library of Congress "Say How?", VOA Pronunciation Guide, US Census name and place lists, Moby Pronunciator: public domain
> - CMU Pronouncing Dictionary and AmEPD: BSD
> - Misaki: Apache 2.0
> The whole dictionary is published under CC BY-SA 4.0 with the app's open-source code at github.com/advskel/pronunciationdict, which is linked from Settings > About. Entries for public figures hold the name, its pronunciation, and at most the short description from their Wikipedia article. The app is not in a regulated industry.
>
> 7. In-App Purchase: none. The app is free, with no purchases, subscriptions, or ads.

The notes of build 1 and 2 were five sentences: no sign-in, three example words, the corrected
misspelling, the made-up word, and the links in Settings.

**The screen recording** (owner): build 1.0 (2) from TestFlight, never a Debug build, which shows
the Debug-only rows and line; on the iPhone, updated to the latest iOS first; Control Center's
Screen Recording, from the Home Screen, about two minutes. Avoid typing two-letter prefixes such as
"fu", whose suggestions can show a vulgar word. In order:

1. Tap Say Me on the Home Screen; recent searches or the hint show.
2. Type *Worc* slowly so the suggestions show, then tap *Worcester*; tap the speaker button.
3. Tap the Wikipedia source link, let Safari open, and come back.
4. Type *worcseter* and press Search: the correction line shows.
5. Type *Siobhan*, then *Peabody*, and tap Search.
6. Type *blorpington* and press Search: the guess shows, marked "May be wrong" (if a correction
   shows instead, use another made-up word).
7. Star a card, open Favorites with the star at the top, then go back.
8. Touch and hold a card: Copy and Share.
9. Clear the field: recent searches show.
10. Open Settings: Data Sources, Licenses, About (tap the privacy policy link), then Clear History.

## App Review Guidelines, as read

Read on December 21, 2026, after the 2.1 request (https://developer.apple.com/app-store/review/guidelines/,
last updated October 16, 2026). M22's planning had read Apple's pages on age ratings and the
standard license, and cited guidelines 1.5, 2.3.6, and 5.1.1 from memory, but never read this
document nor checked what App Review asks of a new app, so the notes it wrote were generic, which
2.3.1(a) says will be rejected. The 2.1 "Information Needed" request with its seven items is a
form App Review sends to many first submissions; answering its items in the Notes before the first
submission is the usual way to avoid it.

What applies to Say Me, and the answer:

| Guideline | What it asks | Say Me |
|---|---|---|
| 2.1(a), Before You Submit | Tested on a device; full access; non-obvious features explained in the notes | TestFlight build on the iPhone; no account; the notes above |
| 2.3.1(a) | New features described "with specificity" in the notes; "generic descriptions will be rejected" | The notes above |
| 2.3.3, 2.3.8 | Screenshots show the app in use and fit a 4+ rating even when the app is rated higher | `data/out/screenshots/` (D-376); not checked again for this reading |
| 2.3.6 | Honest age-rating answers | 9+, infrequent profanity (D-371) |
| 4.2, 4.2.2 | More than a repackaged website, web clippings, or a collection of links; catalogs are allowed | An offline dictionary with search, typo correction, built forms, guesses, and speech; links are secondary |
| 4.3(b) | Not indistinguishable from what is widely available | The notes say what sets it apart: names and places, offline, sources shown |
| 1.1, 1.1.1 | No offensive or mean-spirited content | The dictionary holds vulgar words and slurs as entries, as any dictionary does; suggestions can show a vulgar word for a short prefix; whether one can suggest a slur is not checked. A risk if a reviewer meets one; not raised in the notes |
| 1.1.6 | No false information | Every AI answer and guess is marked "May be wrong"; the notes say so |
| 5.1.1(i) | A privacy policy link in the metadata and in the app | `PRIVACY.md`, linked from About |
| 5.1.1(viii) | No compiling of personal information from public databases | Only pronunciations of names, with Wikipedia's titles as context; short descriptions, some with birth and death years; the notes say so |
| 5.1.2(i) | Disclose and ask before sharing personal data with third-party AI | Nothing is shared; the models run on the phone |
| 5.2, 5.2.2 | Only content you made or may use; authorization given on request | Every source's license in Licenses and `licenses/DATA.md` |
| 2.5.2 | No downloaded code that changes features | The model and dictionary ship in the bundle |
| 3.2.2(v) | No arbitrary restriction by location | The notes give the reasons for China mainland and the EU |
| 1.5 | An easy way to contact the developer | The support URL, the repository's issues (D-374) |

## App Store Connect's questionnaires

**App privacy:** "Data Not Collected" (REQ-PRIV-4). The app carries a privacy manifest that
declares nothing (`App/PrivacyInfo.xcprivacy`, D-357).

**Age rating (D-371), which gives 9+:**

| Item | Answer |
|---|---|
| Profanity or crude humor | Infrequent: the dictionary holds vulgar words, and a short prefix can suggest one |
| Every other content item (violence, sexual content, horror, drugs, gambling, medical, mature themes, and so on) | None |
| Unrestricted web access | No: links open in the browser, outside the app |
| User-generated content, messaging, social features | No |
| Advertising | No |
| In-app purchases, contests | No |
| Parental controls, age assurance | No |

**Content rights:** the app shows third-party content (Wikipedia, Wiktionary, and the other
sources), which it has the right to use under their licenses (`09` §2, `licenses/`).

**Accessibility (optional labels):** VoiceOver, Larger Text, Dark Interface, Sufficient Contrast,
and Reduced Motion are supported (M21).

**EU Digital Services Act:** no trader answer; the EU storefronts are left out (D-383).

## Steps and dates

| Step | Who | Date |
|---|---|---|
| Dictionary rebuilt with every accepted chunk, data version 2026-12-20.2; `gaps` lists none | agent | 2026-12-20 |
| Drug and brand answers generated (130 chunks, D-386, D-388); dictionary rebuilt with all 851 chunks, data version 2026-12-20.4; `gaps` lists none | agent | 2026-12-20 |
| Feature, food, fiction, and notable-name answers generated (430 chunks, D-389, D-390); the last 142 names left out (D-391); dictionary rebuilt with all 1,281 chunks, data version 2026-12-20.6 | agent | 2026-12-21 |
| Budgets measured | agent and owner | 2026-12-20 |
| Commit "M22: Release, local part" | agent | 2026-12-20 |
| Backup of the history, rewrite (D-372, D-373), cited IDs updated | agent | 2026-12-20 |
| Repository created, private, and pushed; a fresh clone checked (D-377) | agent | 2026-12-20 |
| Build uploaded to App Store Connect, 1.0 (1), from `d8ba5cf` (D-377) | agent | 2026-12-20 |
| Screenshots (D-376): six for the 6.9-inch iPhone, four for the 13-inch iPad, in `data/out/screenshots/` | agent | 2026-12-20 |
| TestFlight check | owner | |
| Repository public (owner), release v1.0 with the dictionary (agent), every link checked | owner and agent | 2026-12-20 |
| Submitted for review, release set to manual | owner | 2026-12-20 |
| `main` pushed with D-389's lists and D-393 (`6160f09..fedb9b1`, 4 LFS objects, 464 MB) | agent | 2026-12-21 |
| Build uploaded to App Store Connect, 1.0 (2), from `fedb9b1`, data version 2026-12-20.6 (D-387) | agent | 2026-12-21 |
| Release v1.0's tag moved to `fedb9b1`, its dictionary replaced (700,580 entries, 2026-12-20.6) and its notes updated; the download checked byte for byte | agent | 2026-12-21 |
| Build 1 removed from review, build 2 chosen, submitted again; TestFlight check of build 2 | owner | |
| App Review asks for information on build 2 (Guideline 2.1, Information Needed); the guidelines read, the notes written again | agent | 2026-12-21 |
| Screen recording on the iPhone, reply in App Store Connect, Notes field replaced | owner | |
| App Review rejects build 2 | | 2026-12-21 |
| Categories, one card for each sound, fictional names, and faster suggestions decided for 1.0 (D-394 to D-405, M26 to M29, R6); the next build goes to the owner's iPhone first, and nothing is uploaded until the owner has tested it | owner | 2026-12-21 |
