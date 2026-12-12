# Pronunciation App: Design notes

> **Background only.** This is the project plan as it stood on December
> 12, 2026, when the spec was written from it. It is kept for its source
> survey, measurements, and reasoning. It is no longer updated and decides
> nothing. The spec in `docs/spec/` is the source of truth; where the two
> differ, the spec is right. This file was `PLAN.md` until that date, so
> "this plan" and `PLAN.md` below mean this file.

Last updated: December 11, 2026

This file was the working plan for the app. It replaced the earlier "Data
Stack Design" draft. Numbers marked "measured" come from scripts run on
December 11, 2026 against downloaded copies of the dictionaries.

## 1. Goal and scope

An iOS app: the user types a word or name, and the app shows how to say it
in two forms:

- **IPA**, e.g. /ˈpibədi/
- **Plain-letter respelling** with the stressed syllable in capitals, e.g.
  PEE-buh-dee

Coverage targets:

1. Ordinary English words, including words whose pronunciation depends on
   meaning (*lead* the metal vs. *lead* to guide)
2. Slang (rizz, delulu, situationship)
3. Place names, with context (Peabody vs. Peabody, MA)
4. People's names, with context (Ed Koch "kotch" vs. Charles Koch "coke")
5. Loanwords (Einspänner, gnocchi), shown **both** as Americans say them
   and as the original language says them, each labeled

## 2. Decisions (settled)

| Topic | Decision |
|---|---|
| Accent | American English first; other accents later |
| Platform | iOS now; Android possibly later |
| Minimum iOS | iOS 18. The Apple LLM path is active only on iOS 26 and later |
| Cost | Free and open source wherever possible |
| Paid piece | Only the online LLM fallback |
| Language | Swift only, for the app and the data pipeline. No Python, no Rust, no MisakiSwift, no eSpeak NG |
| Respelling | All plain letters; schwa is "uh"; stress in capitals |
| Dictionaries | Keep all sources; fixed merge order (section 4) |
| Fallback, online | Claude Haiku 5.5 through a small server |
| Fallback, offline | Small pronunciation model on every phone, plus Apple's built-in LLM when the phone has it |
| LLM in version 1 | Yes |

## 3. Core design: an entry is a spelling plus a context

The same spelling can be said differently depending on what it refers to.
The basic unit is "a spelling in a context." Each entry holds one or more
labeled pronunciations.

### Entry kinds

| Kind | Context field holds | Example |
|---|---|---|
| `word` | Part of speech or meaning | lead (noun, the metal) |
| `place` | Place, state, country | Peabody, Massachusetts |
| `person` | The specific person | Ed Koch (NYC mayor) |
| `surname` / `given_name` | Generic name, no person | Koch (surname) |
| `organization` | The organization | Peabody Essex Museum |
| `loanword` | Source language | Einspänner (German) |

### Example entry

```json
{
  "spelling": "Peabody",
  "kind": "place",
  "context": "Peabody, Massachusetts",
  "pronunciations": [
    {
      "label": "local",
      "ipa": "ˈpibədi",
      "sources": ["wikipedia"],
      "confidence": 0.95
    }
  ]
}
```

The respelling (PEE-buh-dee) is not stored. The app generates it from the
IPA at display time (section 8), so a style change needs no data rebuild.

### Labels

"local", "common US", "also heard", "self" (the person's own
pronunciation), "American English", "<Language> (original)", "AI answer",
"offline guess".

### Rules

- **One spelling, many entries.** "Peabody" has separate entries for the
  surname, Peabody MA, and Peabody Essex Museum.
- **One entry, many pronunciations**, each labeled.
- **Every pronunciation records its sources and a confidence value**, so
  the app can show where an answer came from and flag guesses.
- **When a search matches several entries, show them all**, grouped by
  context.
- **Loanwords always show both** the American English and the
  original-language pronunciation. Respelling is shown only for the
  American English one; the original is IPA only.

## 4. Dictionary sources and merge order

All sources are merged **once, when the database is built**. The app does
not check layers at run time.

| # | Source | Mainly covers | License | Measured |
|---|---|---|---|---|
| 1 | Override list (ours) | Local names, slang, fixes | Ours | n/a |
| 2 | Wikipedia lead pronunciations | Places, people, organizations | CC BY-SA | No |
| 3 | GovTrack `pronunciation` | Members of Congress | Not stated; confirm | No |
| 4 | Say How? (Library of Congress) | Public figures | Likely public domain; confirm | No |
| 5 | VOA Pronunciation Guide | Names in the news | US government work | No |
| 6 | Misaki (gold, then silver) | Ordinary and modern words | Apache 2.0 | Yes |
| 7 | Wiktionary | Slang, loanwords, rare words, original-language forms | CC BY-SA | Partly |
| 8 | AmEPD | Surnames; meaning labels | 2-clause BSD | Yes |
| 9 | CMUdict | Surnames, given names | BSD | Yes |
| 10 | Moby Pronunciator II | Filler | Public domain | No |

### Merge rules

- **The merge key is (folded spelling, kind, context).**
- **Rows 1–5 describe specific things.** They sit beside the generic
  entry and never replace it. "Peabody" still shows the surname next to
  Peabody, MA.
- **Same pronunciation from several sources:** stored once, all sources
  listed, confidence raised.
- **Different pronunciations:** the source highest in the order is shown
  first; the others are kept as labeled variants. Nothing is discarded.
- **Confidence (proposed, to tune):** hand-checked override = highest;
  two or more sources agree = high; single source = medium; Misaki silver
  and Moby alone = lower; AI answer = lower; offline guess = lowest.

### Why this order

- Gold and silver are one layer: they share 4,321 spellings and differ on
  only 5 pronunciations (measured).
- Where Misaki gold and CMUdict differ, Wiktionary sides with gold 1,790
  times and CMUdict 1,227 times (measured).
- Where Misaki silver and Wiktionary differ, CMUdict sides with silver
  281 times and Wiktionary 168 times (measured). This check is crude:
  some of the gap is notation, and Misaki and CMUdict may share ancestry.
- AmEPD and CMUdict are a near tie (478 to 446); AmEPD goes first because
  it carries meaning labels such as lead "metal".
- Wiktionary above CMUdict is provisional. The same check leaned toward
  CMUdict (1,664 to 1,195), but CMUdict is wrong on local names such as
  Leominster and Billerica. Settle it with the evaluation (section 11).

### Source notes

**1. Override list.** A hand-written file in the repo. Grows from our own
research, user fixes, and reviewed fallback answers. Seed it with
Massachusetts towns and current slang.

**2. Wikipedia.** Articles on places and people usually open with a
pronunciation in the `{{IPAc-en}}` template, often followed by a
`{{respell}}` template.
- Get it by fetching only the pages that use the template (through the
  API), or from the full dump at dumps.wikimedia.org.
- Article titles give the context ("Peabody, Massachusetts"); categories
  give the kind.
- The template is accent-neutral. Convert to American English (section 6).
- "List of irregularly spelled places in the United States" is a ready
  seed and test list with IPA and respelling.
- Gap: many small towns have no pronunciation.

**3. GovTrack.** `legislators.yaml` on GitHub: IPA and respelling for
current and recent members of Congress. Uses its own IPA subset with tie
bars. Confirm the license before bundling.

**4. Say How?** The Library of Congress guide to names of public figures.
Page says "Updated January 2025". Uses its own key (Ā as in "able");
convert to IPA on import. Confirm it is public domain.

**5. VOA Pronunciation Guide.** pronounce.voanews.com. Respelling plus
audio for names in international news. The respelling is informal, so the
conversion to IPA is lossy; give it lower confidence. Take a snapshot.

**6. Misaki.** Read `us_gold.json` (90,201 entries) and `us_silver.json`
(93,361 entries) directly from the Misaki repo. Do not run Python Misaki:
its documented fallback is eSpeak NG.
- Keys are case-sensitive; capitalized keys are proper nouns.
- 671 gold entries have different pronunciations by part of speech
  (read, live, wind). *Lead* is not one of them.
- Notation is not standard IPA (section 6).

**7. Wiktionary.** Full English data from kaikki.org (Wiktextract JSON).
WikiPron's ready-made tables are a shortcut for the first build
(`eng_latn_us_broad.tsv`, 106,931 rows). Use other-language editions, or
WikiPron's per-language tables, for original-language pronunciations.
Rizz, delulu, skibidi, gyatt and bussin all have IPA here now.

**8. AmEPD.** `rhdunn/amepd`: a cleaned CMUdict with part-of-speech and
usage tags (LEAD noun "metal"; BASS "fish" vs. "sound"). Use the tags to
fill the context field for same-spelling words.

**9. CMUdict.** `cmusphinx/cmudict`, 135,166 lines in ARPAbet. It is the
main source for surnames (section 5), not leftovers.

**10. Moby Pronunciator II.** 177,267 entries, public domain, old. Own
phone set. Lowest rank; fills gaps only.

**Not bundled.** Texas Almanac and Ohio University place-name guides
carry copyright notices; use them only to hand-check override entries.
Wikidata lexemes (IPA property P898, CC0) are optional; English coverage
is unverified.

## 5. Measured coverage

Share of each test list whose spelling has an entry. Five dictionaries
were measured: Misaki gold, Misaki silver, WikiPron US, CMUdict, AmEPD.

| Source | Distinct spellings | In no other source |
|---|---|---|
| Misaki gold | 89,359 | 37,198 |
| Misaki silver | 93,361 | 73,475 |
| WikiPron US (Wiktionary) | 79,438 | 26,796 |
| CMUdict | 126,052 | 2,004 |
| AmEPD | 124,366 | 395 |
| **All five** | **282,683** | |

| Test list | Misaki only | CMUdict only | All five |
|---|---|---|---|
| Top 10,000 English words | 88.0% | 98.7% | 99.1% |
| Top 100,000 English words | 54.5% | 66.8% | 80.4% |
| Top 10,000 US surnames | 27.0% | 99.5% | 99.6% |
| All 151,671 Census surnames | 8.4% | 37.4% | 39.8% |
| 6,782 US given names | 24.1% | 63.3% | 66.0% |
| 18,720 US city and town names | 38.2% | 61.7% | 65.7% |
| 511 Massachusetts place names | 53.0% | 73.8% | 80.2% |
| 54 recent slang terms | 55.6% | 33.3% | 87.0% |
| 81 food and culture loanwords | 84.0% | 45.7% | 97.5% |

Findings:

- Weighted by usage in running text, all five cover 99.4% of words.
- Weighted by number of bearers, CMUdict covers 92.0% of surnames and
  Misaki 37.4%.
- Suffix rules (plural, -ed, -ing, possessive) lift top-100,000 coverage
  from 80.4% to 84.4%.
- Remaining gaps: long-tail surnames, about a third of town names, about
  a third of given names, and items found nowhere (Einspänner, Xochitl).

Limits:

- Having an entry is not being right. Peabody is in all five, and Misaki
  has it as PEE-bah-dee.
- Multi-word places count as covered if every part has an entry.
- Sources 2–5 and 10 and the full Wiktionary data were not measured.
- The slang and loanword lists were written by hand.

## 6. Converting every source to one IPA

Every importer outputs the same American English IPA.

**Target symbol set**

- Vowels: i ɪ eɪ ɛ æ ɑ ɔ oʊ ʊ u ʌ ə aɪ aʊ ɔɪ ɝ ɚ
- Consonants: p b t d k ɡ f v θ ð s z ʃ ʒ h tʃ dʒ m n ŋ l ɹ j w
- Stress: ˈ (primary) and ˌ (secondary), placed before the syllable

Original-language pronunciations use a broader IPA set and skip these
rules.

**Misaki to IPA**

| Misaki | IPA | Misaki | IPA |
|---|---|---|---|
| A | eɪ | ʤ | dʒ |
| I | aɪ | ʧ | tʃ |
| O | oʊ | ᵊ | ə |
| W | aʊ | ᵻ | ɪ |
| Y | ɔɪ | ɐ | ə |
| ɜɹ | ɝ | əɹ | ɚ |

- The flap `ɾ` becomes t or d, chosen by the spelling.
- Misaki puts the stress mark before the vowel. Move it to before the
  syllable.

**ARPAbet to IPA (CMUdict, AmEPD).** Fixed table. AH0 is ə; AH1 and AH2
are ʌ. ER0 is ɚ; ER1 and ER2 are ɝ. Stress digits become ˈ and ˌ. AmEPD
also uses AX (ə) and AXR (ɚ).

**Wikipedia's accent-neutral code to American English (draft rules)**

| Wikipedia | American | Example |
|---|---|---|
| ɒ | ɑ | Bosque /ˈbɒski/ → /ˈbɑski/ |
| ɑː, ɔː, iː, uː | ɑ, ɔ, i, u | length marks dropped |
| ɜːr | ɝ | nurse |
| ər | ɚ | letter |
| ɪər, ɛər, ʊər | ɪɹ, ɛɹ, ʊɹ | near, square, tour |
| ɔːr, ɑːr | ɔɹ, ɑɹ | north, start |
| tj dj nj sj zj lj θj | t d n s z l θ | New /njuː/ → /nu/ |
| hw | w | whine |
| r | ɹ | |

**Respelling-based sources (Say How?, VOA).** Parse the source's own
respelling into IPA with a per-source table. Lower confidence.

## 7. Lookup and fallback

### Search key

Fold case, strip accents (Einspänner = einspanner), normalize
apostrophes. Also index the German-style spelling (einspaenner). Use
SQLite FTS5 for prefix suggestions. Typo tolerance can come later.

### Flow

1. **Database lookup.** Works offline. Return every matching entry,
   grouped by context.
2. **Word-form rules** if there is no match: strip plural, -ed, -ing,
   and possessive endings; split compounds; build "First Last" from
   given-name and surname entries.
3. **Saved answers.** Check the phone's own store of earlier fallback
   answers.
4. **Online fallback** if still no match and there is internet.
5. **Offline fallback** if there is no internet.

### Online fallback: Claude Haiku 5.5

- Model ID `claude-haiku-5-5`, called from a small server. The API key
  never ships in the app. The server limits requests per user.
- The server checks its saved answers first, so each new word is paid for
  once.
- Ask for IPA only, in a fixed JSON shape, plus kind, context variants
  ("self" for people, regional forms), and the original language and its
  pronunciation for loanwords.
- Validate: "American English" answers must use only the target symbol
  set; "original" answers may use the broad set.
- The app generates the respelling itself.
- Label the result "AI answer". Save it on the server and on the phone.
- Review saved answers periodically and promote good ones to the
  override list.
- Keep thinking effort low; thinking costs output tokens.

Cost at December 2026 prices ($0.10 input, $0.50 output per million
tokens), assuming 400 input and 300 output tokens:

$$400 \times \frac{\$0.10}{10^6} + 300 \times \frac{\$0.50}{10^6} \approx \$0.00019$$

About 5,000 lookups per dollar.

### Offline fallback: two models

**A. Small pronunciation model (every phone, always).**
- Candidate: `swift-bart-g2p` (Apache 2.0, about 3 MB of weights, depends
  only on Apple's Accelerate framework).
- Its package file declares macOS only; adding iOS is untested.
- It outputs Misaki notation, so run the Misaki-to-IPA conversion.
- Its README reports about 36% exact match and 11–13% phoneme error on a
  CMUdict sample. Every result is a guess.
- Second candidate if accuracy is too low: DeepPhonemizer (MIT, 30–60 MB).

**B. Apple's built-in LLM (only when available).**
- Through the Foundation Models framework, iOS 26 or later. Adds nothing
  to app size.
- Check availability at run time. The system can report: device not
  eligible, Apple Intelligence not enabled, or model not ready. In each
  case use model A alone and show no error.
- Use guided generation to request a fixed shape (IPA plus source
  language), then validate the symbols.
- Treat any failure or refusal as "use model A".

**Combining A and B**
1. Show A's answer immediately.
2. When B answers: if it agrees with A, raise confidence.
3. If it disagrees, show A first and B as a second possibility.
4. Label everything "offline guess".
5. When internet returns, replace the guess with the online answer.

Showing A first is a default until the evaluation says otherwise.

### Pre-generating instead of guessing

For lists we know are missing (town names, long-tail surnames), run
Haiku once through the Batch API ($0.05 and $0.25 per million tokens),
flag results as unreviewed, and ship them in the database:

$$200{,}000 \times \left(400 \times \frac{\$0.05}{10^6} + 300 \times \frac{\$0.25}{10^6}\right) = \$19$$

### Also evaluate

In iOS 27, Small Business Program apps with under 2 million first-time
downloads can call Apple's models on Private Cloud Compute with no cloud
API cost. If quality is good enough, it could replace or back up Haiku.
Device requirements and limits are unverified.

## 8. Generating the respelling

One converter, in Swift, used everywhere.

1. **Split into syllables** with the maximal onset rule: put as many
   consonants as English allows at the start of each syllable.
   Exception: a stressed syllable with a short vowel (ɪ ɛ æ ʌ ʊ) keeps
   the next consonant, because English syllables do not end in those
   vowels. This is what gives PIT, not PIH, in *epitome*.
2. **Map each sound to plain letters** (table below).
3. **Capitalize the syllable with primary stress.**
4. **Join syllables with hyphens.**

| IPA | Respelling | Example |
|---|---|---|
| æ | a | cat |
| ɑ | ah | father |
| ɔ | aw | thought |
| ɛ | eh | bed |
| eɪ | ay | face |
| i | ee | fleece |
| ɪ | ih (i in closed syllables) | kit |
| aɪ | eye (y in closed syllables) | price |
| oʊ | oh | goat |
| ʊ | uu | foot |
| u | oo | goose |
| ʌ | uh | strut |
| ə | uh | comma |
| aʊ | ow | mouth |
| ɔɪ | oy | choice |
| ɝ / ɚ | ur / er | nurse / letter |
| ɑɹ | ar | start |
| ɔɹ | or | north |
| ɛɹ | air | square |
| ɪɹ | eer | near |
| ʊɹ | oor | tour |
| θ | th | thin |
| ð | dh | this |
| ʃ | sh | ship |
| ʒ | zh | vision |
| tʃ | ch | church |
| dʒ | j | judge |
| ŋ | ng | sing |
| j | y | yes |

Other consonants map to themselves (p, b, t, d, k, g, f, v, s, z, h, m,
n, l, r, w).

Example: *epitome* /ɪˈpɪtəmi/ → ih-PIT-uh-mee.

Wikipedia's own respellings use "ə", so they are not copied; respellings
always come from this converter.

## 9. Tech stack

| Piece | Choice |
|---|---|
| App | Swift and SwiftUI; iOS 18 or later; iOS only for now |
| Dictionary storage | Read-only SQLite file shipped in the app, read with GRDB |
| Saved fallback answers | Small writable SQLite file on the phone |
| Core logic | `PronounceKit`, a pure-Swift package with no dependencies |
| Data pipeline | `PronouncePipeline`, a Swift command-line package run on a Mac. It uses `PronounceKit`; output is IPA only |
| Online fallback | Claude Haiku 5.5 behind a small server |
| Offline fallback | Small pronunciation model, plus Apple's built-in LLM when available |
| Not used | Python, Rust, MisakiSwift, eSpeak NG |

Why Swift only: the hot path is one indexed SQLite read, and SQLite is
already C and already on the phone. Rust would add a second toolchain and
bindings for no speed gain. For Android later, the database file and the
test cases carry over unchanged; only `PronounceKit` needs porting.

Why the pipeline is Swift too: the pipeline writes the folded search key
that the app later looks up, and both sides convert Misaki notation and
validate IPA. Sharing `PronounceKit` gives each of those one
implementation; a second one in another language would have to match it
exactly. The evaluation (section 11) also has to call the small
pronunciation model and Apple's built-in LLM, which are reachable only
from Swift. The cost: the messier importers (YAML, web pages) take more
work and may need a parsing package or two. Those dependencies belong to
`PronouncePipeline`, never to `PronounceKit`.

Why not MisakiSwift: it needs iOS 18 and MLX, cannot run its model in the
Simulator, and is Apple-only. Its dictionaries are plain JSON we import
directly.

### `PronounceKit` contents

- Search-key folding
- IPA validation against the target symbol set
- Syllable splitting
- Respelling converter
- Misaki-notation-to-IPA conversion (needed for the Misaki importer and
  for offline model output)

### Repository layout

Set up on December 11, 2026. Inside `PronouncePipeline`, the importers,
the merge, the database build, and the evaluation are planned and not
yet written.

```
PLAN.md
TODO.md              tasks that are not build steps
OPEN_QUESTIONS.md    decisions and facts still open
CLAUDE.md            guidance for Claude Code (rules in .claude/rules/)
PronunciationDict.xcodeproj
App/                 SwiftUI app target (PronunciationDict)
Packages/
  PronounceKit/      core logic + tests; no dependencies
  PronouncePipeline/ command-line tool that builds the databases
    Sources/PronouncePipeline/
      Importers/     one file per source
      Evaluation/    coverage and accuracy checks
data/
  overrides.jsonl    hand-written entries
  raw/               downloaded sources (not in git)
  out/               built databases (not in git)
server/              fallback server
specs/               one spec per milestone
```

### Database tables (proposed)

```sql
CREATE TABLE source (
  id INTEGER PRIMARY KEY,
  name TEXT, license TEXT, url TEXT,
  rank INTEGER
);
CREATE TABLE entry (
  id INTEGER PRIMARY KEY,
  key TEXT NOT NULL,      -- folded spelling
  spelling TEXT NOT NULL, -- as displayed
  kind TEXT NOT NULL,
  context TEXT
);
CREATE INDEX entry_key ON entry(key);
CREATE TABLE pron (
  id INTEGER PRIMARY KEY,
  entry_id INTEGER REFERENCES entry(id),
  label TEXT,
  ipa TEXT NOT NULL,
  lang TEXT,              -- 'en-US' or original
  confidence REAL,
  position INTEGER        -- display order
);
CREATE TABLE pron_source (
  pron_id INTEGER REFERENCES pron(id),
  source_id INTEGER REFERENCES source(id)
);
```

Keep rows from CC BY-SA sources (Wikipedia, Wiktionary) in a separate
database file so the share-alike boundary stays clear.

## 10. Licensing

| Source | License | What we must do |
|---|---|---|
| Override list | Ours | Nothing |
| Wikipedia extract | CC BY-SA | Credit; keep derived data under CC BY-SA |
| Wiktionary extract | CC BY-SA | Credit; keep derived data under CC BY-SA |
| GovTrack | Not stated | Confirm before bundling |
| Say How? | Likely public domain | Confirm before bundling |
| VOA guide | US government work | Credit |
| Misaki dictionaries | Apache 2.0 | Include license and notice |
| AmEPD | 2-clause BSD | Include license |
| CMUdict | BSD | Include license |
| Moby | Public domain | Nothing |
| swift-bart-g2p | Apache 2.0 | Include license and notice |
| GRDB | MIT | Include license |
| Claude Haiku output | Anthropic commercial terms | Customer owns outputs; re-read terms before launch |
| eSpeak NG | GPL | Do not use |

Add a "Data sources" screen in the app that lists these credits. This
table is not legal advice.

## 11. Evaluation plan

Run before finalizing the fallback and the provisional choices.

1. **Build a test set of a few hundred items with known pronunciations:**
   Wikipedia place names (Massachusetts towns first), people with "self"
   pronunciations, slang with checked IPA, loanwords with American and
   original pronunciations, and same-spelling words.
2. **Hide the answers and run each fallback:** Haiku 5.5, the small
   pronunciation model, Apple's built-in LLM, and Apple's Private Cloud
   Compute model.
3. **Measure each one:** exact IPA match, correct stressed syllable, and
   "close enough" (one sound off).
4. **Use the results to decide:**
   - which offline model is shown first
   - whether Wiktionary stays above CMUdict
   - whether the small model is accurate enough or needs replacing
   - confidence values

Expected but untested: Haiku wins on names and slang; the small model is
steadier on ordinary but unfamiliar words.

## 12. Build steps

1. **Project setup.** Repo, Xcode project, `PronounceKit` and
   `PronouncePipeline` packages. Done December 11, 2026.
2. **`PronounceKit`.** Key folding, IPA validation, syllable splitting,
   respelling, with tests.
3. **Pipeline, first pass.** Importers for the five measured
   dictionaries; merge; build the database; reproduce section 5.
4. **App, first version.** Search box, results grouped by context, IPA
   and respelling, source and confidence shown.
5. **Remaining importers.** Wikipedia, GovTrack, Say How?, VOA, Moby,
   full Wiktionary, other-language Wiktionary.
6. **Override list.** Seed with Massachusetts towns and current slang.
7. **Evaluation** (section 11).
8. **Offline fallback.** Small model, then Apple's built-in LLM.
9. **Server and online fallback.** Saved answers, rate limits, user
   fixes.
10. **Finish.** Data sources screen; optional audio.

## 13. Open questions and tasks

These are tracked outside this plan:

- `OPEN_QUESTIONS.md`: decisions not yet made and facts not yet checked.
- `TODO.md`: tasks that are not build steps.

When a question is answered, write the answer into this plan and delete
it from `OPEN_QUESTIONS.md`.

## Sources

- Misaki: https://github.com/hexgrad/misaki
- Misaki phoneme notes:
  https://github.com/hexgrad/misaki/blob/main/EN_PHONES.md
- CMUdict: https://github.com/cmusphinx/cmudict
- AmEPD: https://github.com/rhdunn/amepd
- WikiPron: https://github.com/CUNY-CL/wikipron
- Kaikki.org data: https://kaikki.org/dictionary/rawdata.html
- Wikipedia dumps: https://dumps.wikimedia.org/
- Help:IPA/English (Wikipedia):
  https://en.wikipedia.org/wiki/Help:IPA/English
- List of irregularly spelled places in the United States:
  https://en.wikipedia.org/wiki/List_of_irregularly_spelled_places_in_the_United_States
- GovTrack pronunciation: https://github.com/govtrack/pronunciation
- Say How?: https://www.loc.gov/nls/other/sayhow.html
- VOA Pronunciation Guide: https://pronounce.voanews.com/
- Moby Pronunciation List: https://www.gutenberg.org/ebooks/3205
- swift-bart-g2p: https://github.com/Jud/swift-bart-g2p
- DeepPhonemizer: https://github.com/axelspringer/DeepPhonemizer
- MisakiSwift (not used): https://github.com/mlalma/MisakiSwift
- GRDB: https://github.com/groue/GRDB.swift
- Claude pricing:
  https://platform.claude.com/docs/en/about-claude/pricing
- Apple Foundation Models:
  https://developer.apple.com/documentation/foundationmodels
- Census surnames (test list):
  https://github.com/fivethirtyeight/data/tree/master/most-common-name
- SSA baby names (test list):
  https://github.com/hadley/data-baby-names
- US Cities Database (test list):
  https://github.com/kelvins/US-Cities-Database
