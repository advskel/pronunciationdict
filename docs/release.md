# Release record: version 1.0

What M22 checked and decided for the release of Say Me 1.0, and the text entered in App Store
Connect. The spec's rules are in `docs/spec/`; the decisions cited are in
`docs/spec/01-requirements.md` §2.

## The build

| | |
|---|---|
| App version | 1.0 (build 25), uploaded December 30, 2026, and build 12, uploaded December 23, neither submitted for review; the rest of this table is build 12's. Uploaded before it: builds 1 and 2; App Review rejected build 2. Builds 3 to 11 were test builds on the iPhone only |
| Bundle identifier | `io.github.advskel.pronunciationdict` (P-VER-10) |
| Name on the home screen | Say Me (P-VER-13, D-327) |
| Name in the App Store | Say Me: Pronunciation Guide (P-VER-13, D-382) |
| Minimum | iOS 18.0, iPhone and iPad |
| Dictionary data version | 2026-12-23.7 |
| Apple's on-phone model | off in every build (P-FB-4, D-303) |
| Export compliance | `ITSAppUsesNonExemptEncryption` = NO: the app encrypts nothing and makes no network request of its own (REQ-PRIV-3) |

## Budgets (REQ-DEV-9)

Measured on the final dictionary. With no A12 iPhone at hand, the times are measured on the
owner's iPhone 16 Pro Max against stand-in limits, the A12's divided by 3.125 (D-368), with the
Debug-only Timing check in a Debug build compiled with the Release build's optimization
(REQ-UI-32, D-369).

| Budget | Limit | Measured | Where |
|---|---|---|---|
| P-DEV-3 suggestions, p95 | 50 ms on an A12; 16 ms on the 16 Pro Max | 12.49, 12.88, and 13.25 ms in three rounds over 6,310 queries (p99 14.21 to 15.11, worst 17.65) at data version 2026-12-23.3, with 551,348 listed keys: met; in the first round two words 12.94, long names the dictionary lacks 12.47 (13.90 from letter 8). R7's 555,996 keys (0.8% more) were timed on the Mac only, where they take p95 11.99 ms, as M31's do. M32's 555,692 take p95 12.21 ms on the Mac, 12.32 before it by the same check; M33's, as many, take 12.79 ms on the iPhone (worst 15.86, build 14), and a dictionary of full size 15.91 (build 19, M34). R8's 555,766 take 12.60 ms on the Mac, as M34's did (12.5). M35's 846,358, with 6.5 million entries, take 3.96 ms there (worst 11.07), since its walk is new; the iPhone's figure is build 23's. It was 15.44 ms at 2026-12-22 and 20.46 ms at 2026-12-20.6 (D-392), before the key list lost the rare AI-only names (D-404) | iPhone 16 Pro Max, Timing check |
| P-DEV-4 exact lookup to results | 100 ms on an A12; 32 ms on the 16 Pro Max | at 2026-12-22: lookup alone 0.24 ms (p95 of 128); submit to first card, the median of three tries for each of ten searches: 25.1 to 44.7 ms (*Massachusetts* 25.1, *Smith* 26.1, *Pikachu* 26.2, *photosynthesis* 27.9, *Colorado* 33.9, *bass* 36.3, *Lima* 36.7, *Koch* 43.5, *gnocchi* 44.0, *Worcester* 44.7): four of the ten meet the stand-in, and all but *Worcester* are faster than the version before M26 measured the same way (30.4 to 53.6 ms; `docs/reviews/R6.md`). At 2026-12-20.2: 28.0 to 37.4 ms on other searches (D-380) | iPhone 16 Pro Max, the Debug line |
| P-DEV-5 dictionary file | 150 MB until D-471, none since | version 1.0 (build 12): 143,425,536 bytes, 779,833 entries, 797,197 search keys (data version 2026-12-23.7); the first update, as R8 left it: 171,343,872 bytes, 1,274,623 entries, 668,289 search keys, and 611,487 rare names in a table of their own (2026-12-29); M35's, without 573,385 names still to ask: 548,474,880 bytes, 6,535,616 entries, 1,122,046 search keys, and 5,461,152 rare names (2026-12-30); 256,282,624 bytes with M32's names before that table (2026-12-24) | Mac |
| P-DEV-6 key list in memory | 30 MB | 18,415,456 bytes (18.4 MB) for 551,348 keys at data version 2026-12-23.3, loaded in 289 to 352 ms; 18,431,840 bytes for R7's 555,996, M32's 555,692, and R8's 555,766, on the Mac; 25,050,976 bytes (25.1 MB) for M35's 846,027, loaded in 479 ms | iPhone 16 Pro Max, Timing check |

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

On the Mac (release build, the benchmark of `CLAUDE.md`), for comparison: suggestions p95 11.99 ms
over 6,283 queries (worst 15.79 ms), exact lookups p95 0.34 ms over 129, at data version 2026-12-23.6.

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
> Say Me's dictionary covers more than 700,000 words, names, and places, merged from
> Wikipedia, Wiktionary, the Library of Congress's Say How?, the VOA Pronunciation Guide, CMUdict,
> and other open sources, with the US places, surnames, and given names the others miss.
>
> • Suggestions while you type, forgiving typos.
> • One card for each way to say a word, with what it names: a noun or a verb, a place, a person,
>   a brand, or a character from a book, film, or game.
> • Where a pronunciation comes from, with a link to its Wikipedia article: tap the book on its card.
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

**Notes for App Review** (written again on December 22, 2026, for the build that follows build 2,
and brought up to date in R7; 3,836 of the field's 4,000 characters). Before the upload, every number and example is
checked against that build (M22). The version for build 2 answered App Review's Guideline 2.1
"Information Needed" request item by item; this one keeps its order, and serves as the reply in App
Store Connect with a new screen recording attached. It names neither Anthropic nor its models
(D-312).

> 1. Screen recording: attached. It was made on an iPhone 16 Pro Max running the latest iOS, with this build from TestFlight, and starts at the Home Screen.
>
> 2. Purpose and audience: Say Me shows how to say a word or a name in American English. You type it and see the pronunciation in IPA and in a plain-letter respelling (gnocchi is NYOH-kee), and you can hear it in the device's voice. It is for anyone who has to say a name or word they have only seen written: teachers reading class lists, students, people meeting colleagues, readers, travelers in the US, and English learners. Names and places are where spelling misleads most (Worcester, Siobhan, Peabody), and general dictionaries often lack them. The dictionary has about 780,000 entries and works fully offline.
>
> 3. How to use it: no account, sign-in, setup, or sample files.
> - Type in the search field; suggestions show while you type, typos forgiven. Tap one, or tap Search.
> - Each result card is one way to say it: what it names (type "affect": the verb, then the noun), the respelling, the IPA, a speaker button, and under "Also said" other ways.
> - The book at a card's top right shows where each pronunciation comes from. A Wikipedia source links to its article in the browser.
> - A misspelling is corrected: try "worcseter".
> - Plurals and compounds are built from their parts.
> - A made-up word, such as "blorpington", gets a guess from a small model bundled in the app, marked "On-phone guess, may be wrong".
> - Star a card to keep it in Favorites (star button at the top of the screen). Touch and hold a card to copy or share it.
> - Recent searches show when the field is empty.
> - Settings (gear): Data Sources, Licenses, About (with the privacy policy), and Clear History.
>
> 4. External services: none. The app makes no network requests of its own, has no server, analytics, ads, or accounts, and sends nothing the user types anywhere. Everything runs on the device:
> - The dictionary is a file in the app bundle.
> - The guesser is a small open-source model bundled in the app (swift-bart-g2p); it downloads nothing.
> - Speech uses Apple's AVSpeechSynthesizer.
> The dictionary was built before release from open sources. For names and words those sources lack, and for about 11,000 that they get wrong, 347,000 entries in all, the developer had a cloud AI model write the pronunciations during development. They ship as fixed data, marked "AI answer, may be wrong". The model also sorted entries into kinds, chose which meaning comes first, and wrote short descriptions of some, none of a person; those that no open source confirmed are marked "(AI)". No AI service is called while the app runs. No user data is shared with anyone (privacy label: Data Not Collected).
>
> 5. Regions: the app works the same wherever it is offered. It is not offered in China mainland, which needs an ICP filing, nor in the EU, because the developer has not made the Digital Services Act trader declaration.
>
> 6. Third-party material: apart from the AI answers, the dictionary is built from openly licensed or public-domain sources, credited in the app (Settings > Data Sources and Licenses):
> - Wikipedia, Wiktionary, and wordfreq: CC BY-SA 4.0
> - Library of Congress "Say How?", VOA Pronunciation Guide, US Census lists, Moby Pronunciator: public domain; Wikidata: CC0
> - CMU Pronouncing Dictionary and AmEPD: BSD; Misaki: Apache 2.0
> The dictionary is published under CC BY-SA 4.0 with the app's open-source code at github.com/advskel/pronunciationdict. Entries for public figures hold the name, its pronunciation, and at most the short description from their Wikipedia article, some with years of birth and death. Names from books, films, and games are listed as words to pronounce, with the title they come from.
>
> 7. In-App Purchase: none. The app is free, with no purchases, subscriptions, or ads.

**For build 25** (December 30, 2026), which has M32 to M35, the description and the notes above are no longer right: they
are build 12's. These take their place when build 25 is chosen. Every number was counted in the dictionary of 2026-12-30.3,
and every example but the made-up word looked up in it. "About 11,000 that they get wrong" is left out, not counted again.

Description:

> Type a word or a name and see how to say it, in IPA and in a plain-letter respelling: gnocchi is NYOH-kee. American English.
>
> Say Me knows more than 7 million words, names, and places. Most are names from around the world, many of them too rare for most dictionaries, along with more than 300,000 well-known people. It is merged from Wikipedia, Wiktionary, the Library of Congress's Say How?, the VOA Pronunciation Guide, CMUdict, and other open sources. An AI model filled in what they lack, which is most of the rare names, and those answers are marked "AI answer, may be wrong".
>
> • Suggestions while you type, forgiving typos.
> • One card for each way to say a word, with what it names: a noun or a verb, a place, a person, a brand, or a character from a book, film, or game.
> • Words that Americans say in more than one way, such as caramel, pecan, and garage, show every common one.
> • Many names also show how they are written and said in their own language.
> • Full names, plurals, past tenses, and compounds built from their parts.
> • Listen to any American pronunciation in your device's voice, at the speed you choose.
> • Where a pronunciation comes from, with a link to its Wikipedia article: tap the book on its card.
> • For a word the dictionary lacks, a guess from a model that runs on your device, clearly marked as a guess.
> • Favorites and recent searches, kept on your device.
>
> Works offline. No account, no ads, no tracking: nothing you type leaves your device. The app is open source, and its dictionary is free to download under CC BY-SA 4.0.

Notes for App Review, which need a new screen recording:

> 1. Screen recording: attached. Made on an iPhone 16 Pro Max running the latest iOS, with this build from TestFlight, starting at the Home Screen.
>
> 2. Purpose and audience: Say Me shows how to say a word or a name in American English. You type it and see the pronunciation in IPA and in a plain-letter respelling (gnocchi is NYOH-kee), and can hear it in the device's voice. It is for anyone who has to say a name or word they have only seen written: teachers reading class lists, students, people meeting colleagues, readers, travelers, and English learners. General dictionaries lack most names. This one has about 7 million entries, mostly names from around the world, and works fully offline.
>
> 3. How to use it: no account, sign-in, setup, or sample files.
> - Type in the search field; suggestions forgive typos. Tap one, or tap Search.
> - Each card is one way to say it: what it names (type "affect": the verb, then the noun), the respelling, the IPA, a speaker button, and under "Also said" other ways.
> - Words said in several equally common ways show each one large: try "caramel" or "pecan".
> - Names can show their own language: try "Takahashi".
> - Full names are built from their parts: try "henry viii".
> - The book at a card's top right shows each pronunciation's sources. Wikipedia links to its article in the browser.
> - A misspelling is corrected: try "worcseter".
> - A made-up word, such as "blorpington", gets a guess from a small model in the app, marked "Not in the dictionary. This pronunciation is an AI guess and may be wrong."
> - Star a card to keep it in Favorites. Touch and hold a card to copy or share it.
> - Settings (gear): Speaking speed, Data Sources, Licenses, About (with the privacy policy), Clear History.
>
> 4. External services: none. The app makes no network requests of its own and has no server, analytics, ads, or accounts. Everything runs on the device:
> - The dictionary is a file in the app bundle, which is why the app is large.
> - The guesser is a small bundled open-source model (swift-bart-g2p).
> - Speech uses Apple's AVSpeechSynthesizer.
> The dictionary was built before release. For what open sources lack, about 6.6 million entries, nearly all rare names, the developer had a cloud AI model write the pronunciations. They ship as fixed data, marked "AI answer, may be wrong". The model also sorted entries into kinds and wrote a few short descriptions, none of a person. No AI service is called while the app runs, and no user data is shared (privacy label: Data Not Collected).
>
> 5. Regions: the app works the same everywhere it is offered. It is not offered in China mainland, which needs an ICP filing, nor in the EU, as the developer has not made the Digital Services Act trader declaration.
>
> 6. Third-party material: openly licensed or public-domain sources, credited in Settings:
> - Wikipedia, Wiktionary, wordfreq, JMnedict: CC BY-SA 4.0
> - Say How?, VOA Pronunciation Guide, US Census lists, Moby: public domain; Wikidata, OpenAlex: CC0
> - CMUdict, AmEPD: BSD; Misaki: Apache 2.0
> Rare names are single given names and surnames, not linked to any person. Entries for public figures hold the name, its pronunciation, and at most a short description from Wikipedia or Wikidata, some with birth and death years. The dictionary (CC BY-SA 4.0) and code are at github.com/advskel/pronunciationdict.
>
> 7. In-App Purchase: none. The app is free, with no purchases, subscriptions, or ads.

Notes for TestFlight's beta review:

> 1. Purpose and audience: Say Me shows how to say a word or a name in American English. You type it and see the pronunciation in IPA and in a plain-letter respelling (gnocchi is NYOH-kee), and you can hear it in the device's voice. It is for anyone who has to say a name or word they have only seen written: teachers reading class lists, students, people meeting colleagues, readers, travelers in the US, and English learners. The dictionary has about 7 million entries, mostly names from around the world, and works fully offline.
>
> 2. How to use it: no account, sign-in, setup, or sample files.
> - Type in the search field; suggestions show while you type, typos forgiven. Tap one, or tap Search.
> - Each result card is one way to say it: what it names (type "affect": the verb, then the noun), the respelling, the IPA, a speaker button, and under "Also said" other ways.
> - A word with several equally common ways shows each one large: try "caramel" or "pecan".
> - Many names also show how they are written in their own language: try "Takahashi".
> - The book at a card's top right shows where each pronunciation comes from. A Wikipedia source links to its article in the browser.
> - A misspelling is corrected: try "worcseter".
> - Full names, plurals, and compounds are built from their parts: try "henry viii".
> - A made-up word, such as "blorpington", gets a guess from a small model bundled in the app, marked "Not in the dictionary. This pronunciation is an AI guess and may be wrong."
> - Star a card to keep it in Favorites (star button at the top of the screen). Touch and hold a card to copy or share it.
> - Recent searches show when the field is empty.
> - Settings (gear): Speaking speed, Data Sources, Licenses, About (with the privacy policy), and Clear History.
>
> 3. What to test: search for names, places, and everyday words, play the speaker button at different speaking speeds, and add a favorite.
>
> 4. External services: none. The app makes no network requests of its own, has no server, analytics, ads, or accounts, and sends nothing the user types anywhere. Everything runs on the device:
> - The dictionary is a file in the app bundle, which is why the app is large.
> - The guesser is a small open-source model bundled in the app (swift-bart-g2p); it downloads nothing.
> - Speech uses Apple's AVSpeechSynthesizer.
> The dictionary was built before release from open sources. For names and words those sources lack, and for some that they get wrong, about 6.6 million entries in all, nearly all of them rare names, the developer had a cloud AI model write the pronunciations during development. They ship as fixed data, marked "AI answer, may be wrong". The model also sorted entries into kinds, chose which meaning comes first, and wrote short descriptions of some, none of a person; those that no open source confirmed are marked "(AI)". No AI service is called while the app runs. No user data is shared with anyone.
>
> 5. Third-party material: apart from the AI answers, the dictionary is built from openly licensed or public-domain sources, credited in the app (Settings > Data Sources and Licenses):
> - Wikipedia, Wiktionary, wordfreq, and JMnedict: CC BY-SA 4.0
> - Library of Congress "Say How?", VOA Pronunciation Guide, US Census lists, Moby Pronunciator: public domain; Wikidata and OpenAlex: CC0
> - CMU Pronouncing Dictionary and AmEPD: BSD; Misaki: Apache 2.0
> The dictionary is published under CC BY-SA 4.0 with the app's open-source code at github.com/advskel/pronunciationdict. Names from books, films, and games are listed as words to pronounce, with the title they come from.
>
> 6. In-App Purchase: none. The app is free, with no purchases, subscriptions, or ads.

The notes of build 1 and 2 were five sentences: no sign-in, three example words, the corrected
misspelling, the made-up word, and the links in Settings.

**The screen recording** (owner): the uploaded build from TestFlight, never a Debug build, which shows
the Debug-only rows and line; on the iPhone, updated to the latest iOS first; Control Center's
Screen Recording, from the Home Screen, about two minutes. Avoid typing two-letter prefixes such as
"fu", whose suggestions can show a vulgar word. In order:

1. Tap Say Me on the Home Screen; recent searches or the hint show.
2. Type *Worc* slowly so the suggestions show, then tap *Worcester*; tap the speaker button.
3. Tap the book on the card, tap Wikipedia, let Safari open, and come back; tap Done.
4. Type *worcseter* and press Search: the correction line shows.
5. Type *Siobhan*, then *Peabody*, and tap Search.
6. Type *blorpington* and press Search: the guess shows, marked "On-phone guess, may be wrong" (if a correction
   shows instead, use another made-up word).
7. Star a card, open Favorites with the star at the top, then go back.
8. Touch and hold a card: Copy, Share, and Sources.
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
| 1.1.6 | No false information | Every AI answer and guess is marked "may be wrong"; the notes say so |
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
| Review R6 of M26 to M29: 39 findings fixed; dictionary rebuilt, data version 2026-12-22.2; build 1.0 (6) installed on the owner's iPhone, nothing uploaded or pushed | agent | 2026-12-22 |
| M30: clear cards, in the look the owner asked for on seeing them; dictionary rebuilt, data version 2026-12-22.3; build 1.0 (7) installed on the owner's iPhone, nothing uploaded or pushed | agent | 2026-12-22 |
| M31: the full AI review; dictionary rebuilt, data version 2026-12-23.2, 142,753,792 bytes; build 1.0 (8) installed on the owner's iPhone, nothing uploaded or pushed | agent | 2026-12-23 |
| M31, at the owner's word: doubtful pronunciations put right, more descriptions checked; dictionary rebuilt, data version 2026-12-23.3; build 1.0 (9), nothing uploaded or pushed | agent | 2026-12-23 |
| M31 done: the last descriptions searched for, the times measured on the owner's iPhone; dictionary rebuilt, data version 2026-12-23.4; build 1.0 (10), nothing uploaded or pushed | agent | 2026-12-23 |
| Review R7 of M30 and M31: 47 findings, 46 of them fixed; dictionary rebuilt, data version 2026-12-23.6, 143,429,632 bytes; build 1.0 (11), nothing uploaded or pushed | agent | 2026-12-23 |
| O-275 and O-276 answered (D-466, D-467): 886 phrases of Moby's put right, two sounds of CMUdict dropped; dictionary rebuilt, data version 2026-12-23.7, 143,425,536 bytes; build 1.0 (12), nothing uploaded or pushed | agent | 2026-12-23 |
| At the owner's word: `main` pushed (`13af8e5..9441e4f`, 11 LFS objects, 1.5 GB); build 1.0 (12) uploaded to App Store Connect from `9441e4f`, data version 2026-12-23.7; release v1.0's tag moved to `9441e4f`, its dictionary replaced (779,833 entries) and its notes updated, the download checked byte for byte | agent | 2026-12-23 |
| M32, names from around the world, for the first update (D-478): dictionary rebuilt, data version 2026-12-24, 256,282,624 bytes; build 1.0 (13), a Debug build with the Release build's optimization whose number was given on the command line (the project still says 12), installed on the owner's iPhone over build 12; nothing uploaded or pushed | agent | 2026-12-24 |
| M33, Chinese names, full names, and corrections: dictionary rebuilt, data version 2026-12-25, 256,512,000 bytes; build 1.0 (14), a Debug build with the Release build's optimization whose number was given on the command line (the project still says 12), installed on the owner's iPhone over build 13 from `9acaf38d`; opened by the owner, whose timing check gave suggestions p95 12.79 ms and exact lookups p95 0.80 ms; nothing uploaded or pushed | agent | 2026-12-25 |
| M34, every missing name, the code and a pilot: dictionary rebuilt, data version 2026-12-25.4, 168,382,464 bytes; build 1.0 (20), made by `.claude/scripts/phone-build.sh`, installed on the owner's iPhone after the test builds 15 to 19; the timing check of build 19, with a dictionary of full size, gave suggestions p95 15.91 ms; nothing uploaded or pushed | agent | 2026-12-26 |
| R8, the review of M32 to M34: dictionary rebuilt, data version 2026-12-29, 171,343,872 bytes; build 1.0 (21), made by `.claude/scripts/phone-build.sh` from `0e4ff00e`, installed on the owner's iPhone over build 20; its timing check and the searches of the report wait for the owner; nothing uploaded or pushed | agent | 2026-12-29 |
| M35, parts 1 and 2: dictionary rebuilt, data version 2026-12-29.2, 497,184,768 bytes; build 1.0 (22), made by `.claude/scripts/phone-build.sh` from `88fca531`; installed on the owner's iPhone on December 30; its timing check and searches wait for the owner; nothing uploaded or pushed | agent | 2026-12-29 |
| M35, part 3: dictionary rebuilt, data version 2026-12-30, 548,474,880 bytes; build 1.0 (23), made by `.claude/scripts/phone-build.sh` from the tree of this commit, installed on the owner's iPhone over build 22; its timing check and searches wait for the owner; nothing uploaded or pushed | agent | 2026-12-30 |
| M35, part 4: the last rare names, misspellings out, several main sounds, slower speech; dictionary rebuilt, data version 2026-12-30.3, 576,479,232 bytes; build 1.0 (24) with the dictionary 2026-12-30.2 installed on the owner's iPhone on the way, then build 1.0 (25), made by `.claude/scripts/phone-build.sh` from the tree of this commit; the owner tried it and found all good, without the timing check's figures; nothing uploaded or pushed | agent | 2026-12-30 |
| At the owner's word: `main` pushed (`a06354a7..5a950f90`, 9 LFS objects, 2.8 GB); build 1.0 (25) uploaded to App Store Connect, archived from `5a950f90` with the build number set to 25, data version 2026-12-30.3; nothing submitted; release v1.0's tag moved to `bd476c26`, its dictionary replaced (7,074,121 entries) and its notes updated, the download checked byte for byte; the owner wants the release moved with every such upload | agent | 2026-12-30 |
| TestFlight check of build 12 or 25, new screenshots, a new screen recording, the notes and reply to App Review, build 12 chosen, and submission | owner and agent | |
