# 09 — Licensing, privacy, and security

None of this is legal advice.

## 1. Our own work (REQ-LIC)

| ID | Rule |
|---|---|
| REQ-LIC-1 | The repository's code is under the MIT license (D-41), stated in a `LICENSE` file at the root. The app's name and icon are not: `README.md` and `LICENSE` say that they are reserved, all rights reserved (D-332). |
| REQ-LIC-2 | The dictionary file is published as a whole under CC BY-SA 4.0 (D-22). The override list and the AI answers are part of it. |
| REQ-LIC-3 | Anyone can get the dictionary without restriction: it is in the public repository, through Git LFS, and from the release (M22) on, each release of the app on GitHub has the dictionary file attached, which the data sources screen links to (D-250). This keeps the share-alike data available outside the App Store's copy protection (A-17). |
| REQ-LIC-4 | The app's Licenses screen shows the full license text of every bundled item that requires it. The data sources screen shows each source's credit line from the manifest (REQ-OUT-4). |
| REQ-LIC-5 | A source or a package is added only with the owner's approval, a stated license, and a row in §2. Nothing is imported while its license is unconfirmed (REQ-SRC-3). |
| REQ-LIC-6 | The repository marks the licenses of its data (D-205). README has a section on them, and `licenses/DATA.md` maps every data file in git (the two dictionaries, the override and drop lists and the override list's sources file, the list of Chinese names `data/pinyin.tsv`, the AI answers in `data/generated/`, `data/direct/`, `data/categories/`, and `data/review/`, the two tables of fictional names, the evaluation set and its results, `data/fixtures/`, and the packages' test fixtures) to its license and credit, and says how each excerpt was changed (CC BY-SA 4.0 §3(a)(1)(B), Apache 2.0 §4(b)). A gate test fails when a data file tracked in git has no row there. |

## 2. What each source and package requires

| Item | License | What we must do |
|---|---|---|
| The override list, our own (D-117, D-183) | CC BY-SA 4.0, as part of the dictionary (REQ-LIC-2) | Nothing more; credited on the data sources screen like every source |
| The drop list, our own (D-188) | CC BY-SA 4.0, as part of the dictionary's making (REQ-LIC-2); it adds no data | Nothing: it only removes pronunciations, so it has no credit line or `source` row of its own |
| Wikipedia | CC BY-SA 4.0 (also GFDL) | Credit Wikipedia's contributors, link each entry to its article (in the card's Sources, REQ-UI-14), say in the credit line how the data was changed, keep derived data under CC BY-SA; license file `licenses/Wikipedia.txt` (D-62, D-205) |
| Wiktionary, through kaikki.org | CC BY-SA 4.0 (also GFDL) | Credit Wiktionary's contributors and kaikki.org, say in the credit line how the data was changed (R2-4), keep derived data under CC BY-SA |
| Say How? | Public domain (US government work, Library of Congress; D-211) | Credit |
| VOA Pronunciation Guide | Public domain where VOA produced it | Credit; leave out any third-party material: only the entry pages, with VOA's own respellings, are read (D-177) |
| Misaki dictionaries | Apache 2.0 | Include the license and notice; the changed copies in the test fixtures carry a notice that they were changed (Apache 2.0 §4(b), `licenses/DATA.md`) |
| AmEPD | BSD 2-clause | Include the license with its copyright lines |
| CMUdict | BSD 2-clause | Include the license with its copyright lines |
| Moby Pronunciator II | Public domain | Nothing; credited anyway |
| The 2020 Census's last names and first names (D-96) | US government data | Nothing; credited anyway |
| The Census Bureau's city and town population estimates, Vintage 2025, the list of US places (D-315) | US government data | Nothing; credited anyway: `gaps` reads it to choose what to generate, and the build reads it to order places of one name, so it has a row on Data Sources (D-362) |
| Wikidata's native spellings of given names and family names, and what it says of people's names, through QLever (D-470, D-475) | CC0 1.0 | Nothing; credited anyway: the native spellings are on the cards, so `wikidata` has a row on Data Sources; what `gaps` reads of people only chooses the names to ask |
| Wikidata's descriptions of brands and businesses (D-399), and its fictional names by universe and Pokémon species (D-403) | CC0 1.0 | Nothing; credited anyway: a brand's card shows its description, so the first has a row on Data Sources; the others only choose what is generated and give a series |
| Wikidata's descriptions of well-known people (D-495) and the names its people bear (D-494), and the names of OpenAlex's authors (D-496) | CC0 1.0 | Nothing; credited anyway: the descriptions are on cards, so `wikidata_known` has a row on Data Sources; so has `openalex`, which only shows that a name exists and where. Only counts are kept, nothing about any one author |
| JMnedict (D-496) | CC BY-SA 4.0, by the Electronic Dictionary Research and Development Group | As its license page asks (read on December 28, 2026): acknowledge the file and the Group on a screen reached from a menu (Data Sources), with links to its documentation (the row's link) and to its license (in the credit line); and have "a procedure for regular updating of the data from the most recent versions available": every update of the app takes the newest file. Keep derived data under CC BY-SA. Its characters are on cards, so `jmnedict` has a row on Data Sources |
| Wikipedia, as evidence for the descriptions of the AI (D-444) | CC BY-SA 4.0 | Its text is read to confirm or correct a description and is not shown; a corrected description may follow it closely, so the credit line of Wikipedia covers it, and the link is kept in `data/review/` |
| The owner's private reference dictionaries (D-434, D-445) | Published works, all rights reserved | Used only to measure, outside the repository: none of their text, no pronunciation, no symbol table, and no name of theirs is committed or published, and no entry is changed to match them. A word that an open source also has may stand in a list that is committed, even where it was picked because a reference has it too, as the batches of D-446 were (D-462) |
| MTGJSON's card types (D-403) | MIT | No part of its data is shipped as such: `gaps` and the category step read the names of planes, planeswalkers, and creature types from `data/raw/`, and the dictionary has entries for some of those names. The manifest names it, and `licenses/MTGJSON.txt` holds its license |
| wordfreq's English list, the word frequency list (D-115) | CC BY-SA 4.0 for its data; its code, which is not used, is Apache 2.0 | Credit wordfreq (Robyn Speer), the SUBTLEX authors (Brysbaert et al.), saying that SUBTLEX is freely available data, and OpenSubtitles; acknowledge Google Books Ngrams; say in the credit line how the data was changed (R2-4); keep derived data under CC BY-SA |
| The report's test lists (D-116): FiveThirtyEight's copy of the 2000 Census surnames, Hadley Wickham's copy of the Social Security baby names, and the US Cities Database by kelvins | CC BY 4.0; public domain (US government data); MIT | Nothing: they are used only for the coverage table of the report, which is not published, and never reach the dictionary or the app |
| Pinyin rules: the table of pinyin syllables (`03` §3.7) and the list of Chinese names `data/pinyin.tsv` (D-485) | The project's own work, published with the dictionary under CC BY-SA 4.0 | Nothing; the cards name the source, so `pinyin` has a row on Data Sources |
| AI answers | The owner's outputs: Anthropic's Consumer Terms assign its rights in them, if any, to the owner, and neither they nor its Usage Policy limit publishing them (D-312) | Mark them as AI answers, as the app does (REQ-UI-12); name neither Anthropic nor its models in the app or the credit line without Anthropic's written permission (Consumer Terms §12, D-312) |
| swift-bart-g2p (in the app), which bundles four resources (D-366): the weights `bart_g2p.safetensors`, with their settings `bart_g2p_config.json`, from Hugging Face's `PeterReid/graphemes_to_phonemes_en_us`; a second model, `reranker.safetensors`, trained by the package's author on CMUdict, per the package's notes (`program.md`); a table of phoneme trigrams, `phoneme_trigram.tsv`, which looks drawn from CMUdict; and the package author's list of 239 overrides for technical terms, `tech_overrides.tsv`. All four ship under the package's Apache 2.0. The weights' license rests on the Hugging Face repository's "apache-2.0" tag alone: its model card is empty, and it has no LICENSE or NOTICE file and names no training data | Apache 2.0 | Include the license and notice; the Licenses entry names the weights and their source (D-281); CMUdict's license is already shown |
| GRDB (in the app) | MIT | Include the license |
| swift-argument-parser, SwiftSoup (pipeline only) | Apache 2.0, MIT | Not shipped in the app; licenses kept in `licenses/` (D-62) |
| swift-syntax (the gate's tools only, D-51) | Apache 2.0 | Not shipped in the app; license kept in `licenses/` (D-62) |

Not used: GovTrack (D-25), WikiPron's tables, eSpeak NG (GPL), and
MisakiSwift.

## 3. Privacy (REQ-PRIV)

| ID | Rule |
|---|---|
| REQ-PRIV-1 | The app has no account, no analytics, no advertising, and no server (D-28). |
| REQ-PRIV-2 | What the user types stays on the phone. Every model that answers it runs on the phone (D-49), and speech is made on the phone, by the system's voice (D-342). |
| REQ-PRIV-3 | The app makes no network request of its own. Links to a Wikipedia article, the repository, the dictionary download and its license, the privacy policy, and each data source's site open in the browser. |
| REQ-PRIV-4 | The App Store privacy label is "Data Not Collected". A short privacy policy that says the above is published with the repository, as `PRIVACY.md` at its root, and linked from About (D-250); it names the repository's issues as the way to reach the owner (D-374). The app carries Apple's privacy manifest, `App/PrivacyInfo.xcprivacy`, which says the same: no tracking, no tracking domains, no data collected, and of Apple's "required reason" categories only `UserDefaults`, for the app's own setting (reason CA92.1, REQ-USR-5, D-528); a gate test checks that it is in the app and says so (D-357). |
| REQ-PRIV-5 | The user can delete what the app keeps: recent searches (REQ-UI-7), favorites (REQ-UI-17), and, from Settings, all history and saved answers at once (REQ-UI-18). Deleted text does not stay in the file: `user.sqlite` uses SQLite's `secure_delete` (D-276). Clearing the history also deletes every damaged copy of the file that REQ-USR-7 set aside, `user-damaged.sqlite`, `user-damaged-2.sqlite`, and so on, with the files SQLite kept beside them (D-358). |
| REQ-PRIV-6 | Query text is not written to logs. |

## 4. Security (REQ-SEC)

| ID | Rule |
|---|---|
| REQ-SEC-1 | The repository and the app hold no secret: no API key and no token (D-35). |
| REQ-SEC-2 | Package versions are pinned and the resolved-versions files are in git. |
| REQ-SEC-3 | The dictionary is opened read-only. The phone's own data stays in the app's sandbox. |
| REQ-SEC-4 | Text from a source or a model is data. It is validated (REQ-REC-1, REQ-ANS-2), passed to SQL only as a bound value, and shown only as plain text. |
| REQ-SEC-5 | The pipeline checks each download against the manifest's hash (REQ-SRC-1) and never runs downloaded content. |
