# The data in this repository and its licenses

The code is under the MIT license (`LICENSE`, REQ-LIC-1). The data is not: this file maps every
data file in git to its license and credit, and says how each was changed from its source
(REQ-LIC-6, D-205; CC BY-SA 4.0 §3(a)(1)(B), Apache 2.0 §4(b)). A gate test fails when a data
file tracked in git has no row here (`DataLicensesTests` in `Packages/PronounceGate`).

The license texts are in this folder: `Wikipedia.txt`, `Wiktionary.txt`, `wordfreq.txt`
(CC BY-SA 4.0), `Misaki.txt` (Apache 2.0), `AmEPD.txt` and `CMUdict.txt` (BSD 2-clause). Say
How?, VOA, Moby, and the Census lists are in the public domain and need no license text
(`docs/spec/09-licensing-privacy.md` §2); they are credited anyway. The Census Bureau's city
and town population estimates (Vintage 2025, `sub-est2025.csv`), US government data, are not in
git: `gaps` reads them from `data/raw/` to choose what to generate, and the build reads them
to order places of one name by population (D-362), so the dictionary holds none of their
figures, only that order and the list's credit in its `source` table. The FDA's Drugs@FDA files
(public domain) and Wikidata's brands and businesses (CC0 1.0) are not in git either: only `gaps`
reads them, from `data/raw/`, to choose what to generate (D-386). Nor are Wikidata's US natural
features and counties, food and drink, fiction and myth, and people's names (CC0 1.0), four
queries answered by QLever, which only `gaps` reads in the same way (D-389). Nor are Wikidata's items with a
narrative universe and its Pokémon species (CC0 1.0) and MTGJSON's card types (MIT), from which
`gaps` and the category step take fictional names and their series (D-403). Wikidata's descriptions of
brands and businesses (CC0 1.0), not in git either, are in the dictionary: a brand's card shows one
(D-399). So are Wikidata's native spellings of given names and family names (CC0 1.0), which a name's card
shows (D-475); its answers about people's names only choose what to generate (D-470). So do the names of
Wikidata's people and of OpenAlex's authors (CC0 1.0), counted without anything about any one of them
(D-494, D-496). Its descriptions of well-known people (CC0 1.0) are on their cards (D-495), and
JMnedict's characters (CC BY-SA 4.0, the Electronic Dictionary Research and Development Group, whose
license page is www.edrdg.org/edrdg/licence.html) on those of Japanese names (D-496); neither is in
git by itself. The full credit lines are in `data/sources.json`.

"Converted" below means changed into the dictionary's American English IPA
(`docs/spec/03-pronunciation.md`); "cut" means a few entries or lines kept out of many.

## The dictionaries

| Path | License | Credit | How it was changed |
|---|---|---|---|
| `App/Resources/dictionary.sqlite` | CC BY-SA 4.0, as a whole (REQ-LIC-2, D-22) | Every source of `data/sources.json`, by its credit line, which the file's `source` table repeats | Built from the sources: pronunciations converted, merged, and labeled (`docs/spec/05-pipeline.md`) |
| `data/fixtures/dictionary.sqlite` | CC BY-SA 4.0, as a whole | The sources of `data/fixtures/sources.json`, as for the records below | Built from the fixture records below (D-119, D-123) |

## Our own lists

| Path | License | Credit | How it was changed |
|---|---|---|---|
| `data/sources.json` | CC BY-SA 4.0 | This project; the credit lines quote each source's own terms | Written for this project |
| `data/overrides.jsonl` | CC BY-SA 4.0, as part of the dictionary (REQ-LIC-2) | This project ("Override list") | Written and checked by hand (D-182) |
| `data/overrides-sources.tsv` | CC BY-SA 4.0 | This project; its short quotes are from the published sources each row names and links | Written by hand; each quote is a pronunciation copied as the source prints it |
| `data/drops.tsv` | CC BY-SA 4.0, as part of the dictionary's making | This project ("Drop list") | Written by hand (D-188); it only removes pronunciations |
| `data/pinyin.tsv` | CC BY-SA 4.0, as part of the dictionary's making | This project ("Pinyin rules") | Written by hand (D-485): the names that nothing marks as Chinese, or that are shared with other languages, which the table of pinyin syllables says (REQ-MRG-14); it holds no pronunciation |
| `data/main-sounds.tsv` | CC BY-SA 4.0, as part of the dictionary's making | This project | Written by hand (D-541): the words that Americans say in several ways about as often, and *almond*, each with the survey, panel, or dictionary that says so, named and linked; none of their figures is copied |
| `data/eval/testset.jsonl` | CC BY-SA 4.0 | This project; its short quotes are from the published sources each item names and links | Written for the evaluation and checked against two published sources an item (D-287); each quote is a pronunciation copied as the source prints it |
| `data/eval/foreign-names.jsonl` | CC BY-SA 4.0 | Say How? (Library of Congress), the VOA Pronunciation Guide, and Wikipedia, by its contributors | 283 names of foreign people that two of the three say alike, each with their pronunciations converted (REQ-GEN-11, D-477) |
| `data/eval/foreign-people.jsonl` | Public domain | VOA Pronunciation Guide, Voice of America | 600 foreign people whose whole name the guide says, its respellings converted to IPA (REQ-GEN-13, D-495) |
| `data/eval/results/` | CC BY-SA 4.0 | This project; the answers are the engines' and the generator's (the small model's weights are credited in Licenses); the reports and score tables are ours | Written by `evaluate` (REQ-EVAL-4); the files of each dictionary source written by `evaluate --source` (D-296) have rows of their own below |
| `data/eval/results/2026-12-19/misaki_gold.jsonl` | Apache 2.0 | Misaki pronunciation dictionaries by hexgrad | The source's records for the test items, cut from the import of `us_gold.json`: pronunciations converted; this is a changed file (Apache 2.0 §4(b)), with our scores beside them |
| `data/eval/results/2026-12-19/misaki_gold.tsv` | Apache 2.0 | Misaki pronunciation dictionaries by hexgrad | The source's records for the test items, cut from the import of `us_gold.json`: pronunciations converted; this is a changed file (Apache 2.0 §4(b)), with our scores beside them |
| `data/eval/results/2026-12-19/misaki_silver.jsonl` | Apache 2.0 | Misaki pronunciation dictionaries by hexgrad | The source's records for the test items, cut from the import of `us_silver.json`: pronunciations converted; this is a changed file (Apache 2.0 §4(b)), with our scores beside them |
| `data/eval/results/2026-12-19/misaki_silver.tsv` | Apache 2.0 | Misaki pronunciation dictionaries by hexgrad | The source's records for the test items, cut from the import of `us_silver.json`: pronunciations converted; this is a changed file (Apache 2.0 §4(b)), with our scores beside them |
| `data/eval/results/2026-12-19/amepd.jsonl` | BSD 2-clause | American English Pronunciation Dictionary by Reece H. Dunn, based on CMUdict (Carnegie Mellon University) | The source's records for the test items, cut from the import: ARPAbet converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/amepd.tsv` | BSD 2-clause | American English Pronunciation Dictionary by Reece H. Dunn, based on CMUdict (Carnegie Mellon University) | The source's records for the test items, cut from the import: ARPAbet converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/cmudict.jsonl` | BSD 2-clause | The CMU Pronouncing Dictionary, Carnegie Mellon University | The source's records for the test items, cut from the import: ARPAbet converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/cmudict.tsv` | BSD 2-clause | The CMU Pronouncing Dictionary, Carnegie Mellon University | The source's records for the test items, cut from the import: ARPAbet converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/wikipedia.jsonl` | CC BY-SA 4.0 | Wikipedia (en.wikipedia.org), by its contributors | The source's records for the test items, cut from the import: pronunciations converted, each with its article's title, with our scores beside them |
| `data/eval/results/2026-12-19/wikipedia.tsv` | CC BY-SA 4.0 | Wikipedia (en.wikipedia.org), by its contributors | The source's records for the test items, cut from the import: pronunciations converted, each with its article's title, with our scores beside them |
| `data/eval/results/2026-12-19/wiktionary.jsonl` | CC BY-SA 4.0 | Wiktionary (wiktionary.org), by its contributors, as extracted by kaikki.org with Wiktextract (Tatu Ylonen) | The source's records for the test items, cut from the import: pronunciations converted, with our scores beside them |
| `data/eval/results/2026-12-19/wiktionary.tsv` | CC BY-SA 4.0 | Wiktionary (wiktionary.org), by its contributors, as extracted by kaikki.org with Wiktextract (Tatu Ylonen) | The source's records for the test items, cut from the import: pronunciations converted, with our scores beside them |
| `data/eval/results/2026-12-19/sayhow.jsonl` | Public domain | Say How?, National Library Service for the Blind and Print Disabled, Library of Congress | The source's records for the test items, cut from the import: respellings converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/sayhow.tsv` | Public domain | Say How?, National Library Service for the Blind and Print Disabled, Library of Congress | The source's records for the test items, cut from the import: respellings converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/voa.jsonl` | Public domain | VOA Pronunciation Guide, Voice of America | The source's records for the test items, cut from the import: respellings converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/voa.tsv` | Public domain | VOA Pronunciation Guide, Voice of America | The source's records for the test items, cut from the import: respellings converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/moby.jsonl` | Public domain | Moby Pronunciator II by Grady Ward, Project Gutenberg ebook 3205 | The source's records for the test items, cut from the import: Moby's symbols converted to IPA, with our scores beside them |
| `data/eval/results/2026-12-19/moby.tsv` | Public domain | Moby Pronunciator II by Grady Ward, Project Gutenberg ebook 3205 | The source's records for the test items, cut from the import: Moby's symbols converted to IPA, with our scores beside them |
| `data/generated/INSTRUCTIONS.md` | CC BY-SA 4.0 | This project | Written for the bulk generator (REQ-GEN-3, D-295) |
| `data/generated/` | CC BY-SA 4.0, as part of the dictionary (REQ-LIC-2) | This project ("AI answers": made by an AI model for this dictionary, not checked by a person, D-312) | Generated in bulk, checked by `check-generated`, and saved not reviewed (REQ-GEN-4, REQ-GEN-5); the log records how each chunk was made |
| `data/direct/` | CC BY-SA 4.0, as part of the dictionary (REQ-LIC-2) | This project ("AI answers": made by an AI model for this dictionary, not checked by a person, D-312) | Answers of the direct calls in their short form, with the instructions and the logs (REQ-GEN-12); the rows below are the files that are no answers |
| `data/direct/missing-names-hidden.tsv` | CC BY-SA 4.0 | Say How? (Library of Congress), the VOA Pronunciation Guide, Wikipedia, and Wiktionary, by their contributors, and the dictionaries of `data/sources.json` | Names whose sound is known, cut from the dictionary, each with its pronunciations converted (REQ-GEN-12) |
| `data/direct/known-people-hidden.tsv` | CC BY-SA 4.0 | Say How? (Library of Congress), the VOA Pronunciation Guide, and Wikipedia, by its contributors | Full names whose sound is known, cut from the dictionary, each with its pronunciations converted (REQ-GEN-12) |
| `data/direct/same-people.tsv` | CC BY-SA 4.0 | This project, from Wikidata's names (CC0) and the names of the VOA Pronunciation Guide and Say How? (Library of Congress) | People whom the app has under another spelling than Wikidata, each pair read by hand (REQ-MRG-15, D-523) |
| `data/direct/west.tsv` | CC BY-SA 4.0 | This project | The countries of the West and Latin America, whose names are asked last (D-494), written by hand |
| `data/categories/INSTRUCTIONS.md` | CC BY-SA 4.0 | This project | Written for the category pass (REQ-CAT-6, D-399) |
| `data/categories/` | CC BY-SA 4.0, as part of the dictionary (REQ-LIC-2) | This project: made by an AI model for this dictionary, not checked by a person (D-399, D-406) | Which kind of thing each spelling is, its capitals, and short descriptions, checked by `check-categories`; the pronunciations it quotes are the dictionary's own |
| `data/review/INSTRUCTIONS.md` | CC BY-SA 4.0 | This project | Written for the review (REQ-REV-2, D-432) |
| `data/review/INSTRUCTIONS-contexts.md` | CC BY-SA 4.0 | This project | Written for the check of the AI's descriptions (REQ-REV-9, D-444) |
| `data/review/INSTRUCTIONS-search.md` | CC BY-SA 4.0 | This project | Written for the web search about the AI's descriptions (REQ-REV-9, D-444) |
| `data/review/INSTRUCTIONS-order.md` | CC BY-SA 4.0 | This project | Written for the question of what comes first (REQ-REV-5, REQ-REV-6, D-433) |
| `data/review/INSTRUCTIONS-say.md` | CC BY-SA 4.0 | This project | Written for the question of how a spelling is said (REQ-REV-7, D-433) |
| `data/review/INSTRUCTIONS-natives.md` | CC BY-SA 4.0 | This project | Written for the check of Wikidata's native spellings (REQ-REV-16, D-475) |
| `data/review/INSTRUCTIONS-looks.md` | CC BY-SA 4.0 | This project | Written for the second look at each proposed change (REQ-REV-10, D-433) |
| `data/review/INSTRUCTIONS-sounds.md` | CC BY-SA 4.0 | This project | Written for the second look at the doubtful pronunciations (REQ-REV-15, D-454) |
| `data/review/` | CC BY-SA 4.0, as part of the dictionary (REQ-LIC-2) | This project: made by an AI model for this dictionary, not checked by a person (D-432) | Which sounds of a word go with which parts of speech, checked by `check-review`; the pronunciations and the hint words it quotes are the dictionary's own. In `order-<n>.jsonl`, `say-<n>.jsonl`, and `sounds-<n>.jsonl` a pronunciation may be the reviewer's own (REQ-REV-15). In `contexts-<n>.jsonl` and `search-<n>.jsonl`, whether a source confirms a description, with a link to it; the lines of a corrected one quote a sentence or two of Wikipedia (`Wikipedia.txt`) or Wiktionary (`Wiktionary.txt`), by their contributors, under CC BY-SA 4.0 (D-444) |
| `data/fictional-names.tsv` | CC BY-SA 4.0 | This project | Names of characters, places, and things of about 180 series, listed by an AI model and checked by a second pass of it, only to choose what to generate (D-403) |
| `data/fictional-series.tsv` | CC BY-SA 4.0 | This project | The series each of Wikidata's narrative universes is shown as, written by hand (D-403) |

## The fixture records (`data/fixtures/`)

Each records file holds entries cut from one source's import, as `pronounce-pipeline import`
writes them, some trimmed or written by hand for a test.

| Path | License | Credit | How it was changed |
|---|---|---|---|
| `data/fixtures/sources.json` | CC BY-SA 4.0 | This project | Written for the fixture (D-123) |
| `data/fixtures/override.jsonl` | CC BY-SA 4.0 | This project | Written by hand for the tests |
| `data/fixtures/drops.tsv` | CC BY-SA 4.0 | This project | Written by hand for the tests: the fixture's drop list (D-119, D-188) |
| `data/fixtures/pinyin.tsv` | CC BY-SA 4.0 | This project | The fixture's list of Chinese names, which has no row (D-485) |
| `data/fixtures/generated.jsonl` | CC BY-SA 4.0 | This project | Written by hand to stand for an AI answer |
| `data/fixtures/categories/` | CC BY-SA 4.0 | This project | Written by hand to stand for accepted answers of the category pass (REQ-CAT-2) |
| `data/fixtures/review/` | CC BY-SA 4.0 | This project | Written by hand to stand for accepted answers of the review (REQ-REV-3) |
| `data/fixtures/wikipedia.jsonl` | CC BY-SA 4.0 | Wikipedia (en.wikipedia.org), by its contributors | Cut from the import: pronunciations converted, each with its article's title and short description |
| `data/fixtures/wiktionary.jsonl` | CC BY-SA 4.0 | Wiktionary (wiktionary.org), by its contributors, as extracted by kaikki.org with Wiktextract (Tatu Ylonen) | Cut from the import: pronunciations converted |
| `data/fixtures/sayhow.jsonl` | Public domain | Say How?, National Library Service for the Blind and Print Disabled, Library of Congress | Cut from the import: respellings converted to IPA |
| `data/fixtures/voa.jsonl` | Public domain | VOA Pronunciation Guide, Voice of America | Cut from the import: respellings converted to IPA |
| `data/fixtures/misaki_gold.jsonl` | Apache 2.0 | Misaki pronunciation dictionaries by hexgrad | Cut from the import of `us_gold.json`: pronunciations converted; this is a changed file (Apache 2.0 §4(b)) |
| `data/fixtures/misaki_silver.jsonl` | Apache 2.0 | Misaki pronunciation dictionaries by hexgrad | Cut from the import of `us_silver.json`: pronunciations converted; this is a changed file (Apache 2.0 §4(b)) |
| `data/fixtures/amepd.jsonl` | BSD 2-clause | American English Pronunciation Dictionary by Reece H. Dunn, based on CMUdict (Carnegie Mellon University) | Cut from the import: ARPAbet converted to IPA |
| `data/fixtures/cmudict.jsonl` | BSD 2-clause | The CMU Pronouncing Dictionary, Carnegie Mellon University | Cut from the import: ARPAbet converted to IPA |
| `data/fixtures/moby.jsonl` | Public domain | Moby Pronunciator II by Grady Ward, Project Gutenberg ebook 3205 | Cut from the import: Moby's symbols converted to IPA |
| `data/fixtures/census_first_names.tsv` | Public domain | Frequently Occurring First Names in the 2020 Census, U.S. Census Bureau | A few names with their ranks, written in the list's form |
| `data/fixtures/census_last_names.tsv` | Public domain | Frequently Occurring Last Names in the 2020 Census, U.S. Census Bureau | A few names with their ranks, written in the list's form |
| `data/fixtures/wikidata.jsonl` | CC0 1.0 | Wikidata | Cut from the import: native spellings of a few names |
| `data/fixtures/word_frequency.tsv` | CC BY-SA 4.0 | wordfreq by Robyn Speer, with the data sources its credit line names | A few words with made-up ranks in place of wordfreq's frequencies |

## The pipeline's test fixtures

All in `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/`. They are read only by
the tests and never reach the dictionary.

| Path | License | Credit | How it was changed |
|---|---|---|---|
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/wikipedia.jsonl.gz` | CC BY-SA 4.0 | Wikipedia (en.wikipedia.org), by its contributors (`Wikipedia.txt`) | Cut from the crawl of 2026-12-15: the lead wikitext of a few articles, unchanged within each |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/wiktionary.jsonl.gz` | CC BY-SA 4.0 | Wiktionary (wiktionary.org), by its contributors, as extracted by kaikki.org with Wiktextract (Tatu Ylonen) (`Wiktionary.txt`) | Cut from kaikki.org's extract: a few entries out of millions |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/us_gold.json` | Apache 2.0 | Misaki by hexgrad (`Misaki.txt`) | A changed file (Apache 2.0 §4(b)): a few keys cut from Misaki's `us_gold.json` at commit fba1236, their values unchanged |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/us_silver.json` | Apache 2.0 | Misaki by hexgrad (`Misaki.txt`) | A changed file (Apache 2.0 §4(b)): a few keys cut from Misaki's `us_silver.json` at commit fba1236, their values unchanged |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/amepd-cmudict` | BSD 2-clause | AmEPD by Reece H. Dunn, based on CMUdict (`AmEPD.txt`) | Cut: the header and a few lines |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/cmudict.dict` | BSD 2-clause | The CMU Pronouncing Dictionary, Carnegie Mellon University (`CMUdict.txt`) | Cut: a few lines |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/mpron.txt` | Public domain | Moby Pronunciator II by Grady Ward | Cut: a few lines |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/sayhow-snapshot.tar.gz` | Public domain | Say How?, Library of Congress | Cut from M1's snapshot: the page with a few entries |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/voa-snapshot.tar.gz` | Public domain | VOA Pronunciation Guide, Voice of America | Cut from M1's snapshot: the key page and a few entry pages |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/first-names.xlsx` | Public domain | 2020 Census first names, U.S. Census Bureau | Written in the Census workbook's form, with a few names |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/last-names.xlsx` | Public domain | 2020 Census last names, U.S. Census Bureau | Written in the Census workbook's form, with a few names |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/bad-column.xlsx` | MIT, as code | This project | A broken workbook written for a test |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/bad-index.xlsx` | MIT, as code | This project | A broken workbook written for a test |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/stored.xlsx` | MIT, as code | This project | A workbook written for a test |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/drugsatfda.zip` | Public domain | Drugs@FDA Data Files, U.S. Food and Drug Administration | Six rows of `Products.txt`, zipped again |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/large_en.msgpack.gz` | MIT, as code | This project | Written in wordfreq's file format, with two words in made-up bands; none of wordfreq's figures |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/lines.gz` | MIT, as code | This project | Written for a test |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/two-members.gz` | MIT, as code | This project | Written for a test |
| `Packages/PronouncePipeline/Tests/PronouncePipelineTests/Fixtures/cut-off.gz` | MIT, as code | This project | Written for a test |
