# 00 — Parameters

Every chosen value in the spec: versions, codes, ranks, limits, and
thresholds. If another file repeats a value and disagrees, this file is
right. Code reads each value from one constants file per package, never
from an inline literal, and cites the ID in a comment.

The tables of sounds (the symbol set, the conversions, the respelling)
are in `03`. No value is provisional any more: M19's evaluation and R4
settled them (D-366).

## 1. Platform and versions (P-VER)

| ID | Parameter | Value |
|---|---|---|
| P-VER-1 | Minimum iOS | 18.0 |
| P-VER-2 | Devices | iPhone and iPad |
| P-VER-3 | Apple's on-phone model | iOS 26.0 or later, where the system reports the model available |
| P-VER-4 | Apple's cloud model | Not used in version 1 (D-49). It was iOS 27.0 or later, with the Private Cloud Compute entitlement |
| P-VER-5 | Xcode and Swift | Xcode 27.3 (D-138), Swift 6.4, Swift 6 language mode in every target |
| P-VER-6 | Pipeline host | macOS 15 or later. The evaluation does not run Apple's on-phone model on the Mac: a Mac's answers differ from an iPhone's, so they are made on an iPhone in a Debug build (D-272, D-294) |
| P-VER-7 | GRDB.swift | 7.12.x: 7.12.1 or a later 7.12 release, with the resolved-versions files in git fixing the one in use, 7.12.1 (D-89). Checked in M1: 7.12.1 creates and reads the whole schema of `04` §3 on iOS 18.0 (`docs/early-checks.md` §4) |
| P-VER-8 | swift-bart-g2p | 0.4.x: 0.4.0 or a later 0.4 release, with the resolved-versions files in git fixing the one in use, 0.4.0 (D-258). Checked in M1: it builds for iOS 18 without change and answers on the iOS 18.0 simulator, about 3 ms a word there (`docs/early-checks.md` §2) |
| P-VER-9 | swift-argument-parser, SwiftSoup, SwiftLint | SwiftLint: 0.65.1 (D-58). swift-argument-parser: 1.8.x: 1.8.2 or a later 1.8 release, with the resolved-versions files in git fixing the one in use, 1.8.2 (D-95). SwiftSoup: 2.15.x: 2.15.0 or a later 2.15 release, with the resolved-versions files in git fixing the one in use, 2.15.0 (D-156) |
| P-VER-10 | Bundle identifier | `io.github.advskel.pronunciationdict` |
| P-VER-11 | swift-syntax, for `PronounceGate` only | 604.0.0 (D-51) |
| P-VER-12 | swift-format | the version inside Xcode (P-VER-5): 6.4.4 with Xcode 27.3 |
| P-VER-13 | The app's name, on the home screen and, from the release (M22), in the App Store | Say Me on the home screen (D-327); Say Me: Pronunciation Guide in the App Store (D-382) |

Exact versions are pinned in the milestone that first uses each package,
and this table is updated in the same change. The gate checks Xcode,
SwiftLint, and the `swift` on the path against this table before it runs
anything else (D-58, D-283).

## 2. Entries (P-ENT)

| ID | Parameter | Value |
|---|---|---|
| P-ENT-1 | Kinds, in display order, as code and text shown (D-394, D-440) | `word` "Word", `name` "Name", `place` "Place", `person` "Person", `brand` "Brand", `organization` "Organization", `fiction` "Fiction", `myth` "Myth / Religion", `title` "Title", `medicine` "Medicine", `science` "Science", `language` "Language / People"; and last `topic` "Topic", which only a record before the category step (REQ-CAT-1) or an old favorite may have |
| P-ENT-2 | Labels, as code and text shown | `common` "Common US"; `also` "Also heard"; `local` "Local"; `self` "Own pronunciation"; `american` "American English"; `original` "<Language> (original)", with the language named in English without region or script (D-129); `derived` "From its parts"; `derived main` the same, of a word with several main sounds (REQ-WF-11); `ai` "AI answer"; `guess` "On-phone guess". `common`, `also`, `american`, `derived`, and `derived main` are stored and not shown (D-431) |
| P-ENT-3 | Tags on a pronunciation | `noun`, `verb`, `adjective`, `adverb`, `past`, `past participle`, `present`, `determiner`, `pronoun`, `preposition`, `interjection`, `conjunction`, `numeral`, `stressed`, and `usage:<text>`. The five after `determiner` were added by D-98 |
| P-ENT-4 | Language code for American English | `en-US` |
| P-ENT-5 | Context | `place`: "Name, Region" as the source titles it. `person`: the full name, or from Wikipedia the article's title (D-157). `fiction`: the series it comes from (*Pokémon*). Any other kind: the title, or empty when the entry only says what the spelling is (D-395). `word`, `name`: empty |
| P-ENT-6 | Longest original-language pronunciation (`03` §6) | 64 characters, counted as a reader sees them: a letter with its marks counts once (D-83), and a spacing mark such as ʰ or ː counts as one of its own (D-151) |
| P-ENT-7 | Prefixes followed by a capital, in a `name` that no case-aware source spells (REQ-MRG-8, D-107) | O' and D' at the start of a word, and Mc |
| P-ENT-8 | Native spellings of a name in one language (REQ-MRG-13, D-474) | at most 3, each used by at least one in ten of the bearers whose spelling Wikidata gives in that language |
| P-ENT-9 | Languages with a native form in a `name` entry (REQ-MRG-13) | at most 3 |
| P-ENT-10 | Longest native spelling, its traditional form too (REQ-ENT-10) | 64 characters, counted as P-ENT-6 counts |

## 3. Sources (P-SRC)

Rank 1 is highest. A "family" groups sources that are not independent of
each other. A source that is not case-aware gives no capital letters.

| Rank | Code | Name | Family | Case-aware | Pinned by |
|---|---|---|---|---|---|
| 1 | `override` | Override list | override | yes | git |
| 2 | `wikipedia` | Wikipedia | wikipedia | yes | snapshot date |
| 3 | `sayhow` | Say How? (Library of Congress) | sayhow | yes | retrieval date |
| 4 | `voa` | VOA Pronunciation Guide | voa | yes | retrieval date |
| 5 | `misaki_gold` | Misaki (gold) | misaki | yes | commit `fba1236` |
| 6 | `misaki_silver` | Misaki (silver) | misaki | no | commit `fba1236` |
| 7 | `wiktionary` | Wiktionary | wiktionary | yes | dump date |
| 8 | `amepd` | AmEPD | cmu | no | commit `8e056b5` |
| 9 | `cmudict` | CMUdict | cmu | no | commit `7479086` |
| 10 | `moby` | Moby Pronunciator II | moby | yes | Project Gutenberg ebook 3205 |
| 11 | `wikidata` | Wikidata | wikidata | yes | the date of its answers |
| 12 | `generated` | AI answers | generated | yes | git |
| 13 | `pinyin` | Pinyin rules (`03` §3.7) | pinyin | yes | git |

Wiktionary above CMUdict is confirmed by the evaluation (D-305), and the other ranks by D-309.

| ID | Parameter | Value |
|---|---|---|
| P-SRC-1 | Wiktionary's language codes for an original that are not the BCP 47 code of the language its entries are under (D-219) | `cmn` (Mandarin, whose entries Wiktionary files under Chinese): `zh`; `nan-hbl` (Hokkien): `nan`. Any other code is stored only when it is BCP 47 as written: a language subtag of two or three letters, then at most a script and a region. Wiktionary's own codes, such as `zlw-opl` (Old Polish) and `azc-caz` (Cazcan), are refused and counted |

In the dictionary's `source` table, the lists the merge uses (the name
lists and the word frequency list) follow these sources, ranked from 14
in manifest order (D-117). `wikidata` gives native spellings and no
pronunciation (REQ-SRC-3, D-475). `pinyin` has no records: the merge asks
its table for the sound of each Chinese name, and REQ-MRG-14, not its
rank, says where that sound stands (D-485, D-487).

## 4. Confidence (P-CONF)

| ID | Case | Value |
|---|---|---|
| P-CONF-1 | The override list is among the sources | 1.00 |
| P-CONF-2 | Two or more source families agree | 0.90 |
| P-CONF-3 | One family only | `wikipedia` 0.85; `misaki_gold`, `misaki_silver`, `wiktionary`, `moby`, `generated`, `pinyin` 0.90; `amepd`, `cmudict` 0.80; `sayhow`, `voa` 0.60. Measured on December 19, 2026: the exact share of the list-half items each answers, rounded to 0.05, at most P-CONF-2 (D-306): Wikipedia 84.7%, Misaki gold 88.8%, silver 94.6%, Wiktionary 88.5%, Moby 88.5%, AmEPD 82.3%, CMUdict 80.0%, Say How? 61.5%, the generator 93.1%; VOA answers no list-half item and keeps its value, and `pinyin`, which came later, has the generator's (D-485) |
| P-CONF-4 | Derived by an inflection rule | 0.9 × the base pronunciation's value |
| P-CONF-5 | Composed from parts | 0.7 × the lowest part's value |
| P-CONF-6 | Apple's cloud model | Not used in version 1 (D-49). It was 0.40 |
| P-CONF-7 | The small model and Apple's on-phone model agree | 0.80 (11 of 14 list-half items, December 19, 2026, D-306) |
| P-CONF-8 | Apple's on-phone model alone; the small model alone | 0.10; 0.65 (11.3% and 64.5% of the list-half items each answers, December 19, 2026, D-306) |

## 5. Key folding (P-KEY)

| ID | Parameter | Value |
|---|---|---|
| P-KEY-1 | Letters replaced before marks are stripped | ß→ss, æ→ae, œ→oe, ø→o, đ→d, ð→d, þ→th, ł→l, ı→i, each letter in either case (D-72) |
| P-KEY-2 | Characters deleted | apostrophes (`'` `’` `‘` `ʼ` `` ` `` `´`, the ʻokina `ʻ`, D-164, and `ʾ` `ʿ` `ʽ`, U+02BE, U+02BF, U+02BD, D-213) and periods |
| P-KEY-3 | Alternate spelling key | ä→ae, ö→oe, ü→ue, each letter in either case (D-72) |
| P-KEY-4 | Place alias | the postal abbreviation of each US state and of the District of Columbia |
| P-KEY-5 | Spaces and hyphens, in a merge key and in a query's tokens (D-73) | spaces: every Unicode space character. Hyphens: the hyphen-minus `-`, the Unicode hyphens and dashes `‐` `‑` `‒` `–` `—` `―`, and the minus sign `−` |

## 6. Search (P-SRCH)

| ID | Parameter | Value |
|---|---|---|
| P-SRCH-1 | Pause after the last keystroke before suggestions are computed | 100 ms |
| P-SRCH-2 | Suggestions shown | up to 8 |
| P-SRCH-3 | Edits allowed, by query length in letters: the letters and digits of the query's search key, so "peabody ma" has 9 (D-236). The limit counts edits, whatever they cost; costs only rank | 1–2: none; 3–4: one; 5 or more: two |
| P-SRCH-4 | Cost of an edit | 1.0. It is 0.5 for a swap of two neighboring letters, a substitution between neighboring keys on a QWERTY keyboard (P-SRCH-9), or a doubled or undoubled letter: a letter inserted beside the same letter, or one of two same letters side by side deleted. A letter typed two places from where it belongs is one edit of 1.0: *lechitin* for *lecithin* (D-507). Add 0.5, once, when the first letter changes: the match's first letter is not the query's (D-236). A slip of the first letter itself to a neighboring key adds nothing: *atore* costs 0.5 for *store* (D-506) |
| P-SRCH-5 | Automatic correction | the best match is the only one at the lowest cost, or, when several share it, has a popularity (P-SRCH-7) at least 42 higher than every other at that cost (D-353); that cost is at most 1.0, and that match has a popularity of at least 110, about the 3,000 most common words and names, or of at least 64 where the cost is at most 0.5 (D-245, D-490); a word that is clearly pinyin (REQ-CONV-7) is not corrected to another that is; and no other match at most 0.5 dearer has a popularity at least 42 higher (D-307) |
| P-SRCH-6 | "Did you mean" entries | up to 3 |
| P-SRCH-7 | Popularity | 1–255. From a rank r in a frequency list: 255 − 42 × log10(r), rounded, at least 1. An entry with a context: 64, except a `fiction` entry that only the AI answers give, which is ranked as a plain entry is (REQ-IDX-2, D-398). The whole name of a person with an article in n Wikipedias, n at least 10: 64 + 30 × log10(n ÷ 10), rounded, at most 109 (D-525). No data: 1 |
| P-SRCH-8 | Recent searches kept | 50 (D-253) |
| P-SRCH-9 | Neighboring keys on a QWERTY keyboard (P-SRCH-4, D-236): the keys that touch, left and right in a row and above and below | q: w a; w: q e a s; e: w r s d; r: e t d f; t: r y f g; y: t u g h; u: y i h j; i: u o j k; o: i p k l; p: o l; a: q w s z; s: w e a d z x; d: e r s f x c; f: r t d g c v; g: t y f h v b; h: y u g j b n; j: u i h k n m; k: i o j l m; l: o p k; z: a s x; x: z c s d; c: x v d f; v: c b f g; b: v n g h; n: b m h j; m: n j k. Digits and other letters have none |
| P-SRCH-10 | Search keys read at once while the key list loads (REQ-READ-2) | 4,096 (D-276) |
| P-SRCH-11 | Popularity from which a name that only the AI answers give is listed (REQ-IDX-5, D-404, D-407) | 80, about the 14,600th in a frequency list |
| P-SRCH-12 | A slip in a phrase of known words (REQ-FLOW-13, D-489, D-510) | the typed word is under 80 in popularity (P-SRCH-7); the right word is at least 20 more popular than it, about three times as frequent, and has at least 3 letters; of a last word cut short, at least 2 letters were typed; the 20 best whole keys near the query and the 20 best that begin with it are looked through |
| P-SRCH-13 | What a rare name may have been meant as (REQ-FLOW-3, D-497) | a listed key one edit away (REQ-SRCH-3) whose popularity (P-SRCH-7) is at least 42 higher, about ten times as frequent; none that is clearly pinyin for a name that is (D-488), and no person of several words (D-525); the 200 best whole keys near the name are looked through |
| P-SRCH-14 | Most full-text matches read of a submitted query (REQ-FLOW-5, D-521) | 500 |

## 7. Word forms (P-WF)

| ID | Parameter | Value |
|---|---|---|
| P-WF-1 | Shortest base word | 3 letters |
| P-WF-2 | Shortest part of a compound | 3 letters |
| P-WF-3 | Pronunciations carried over from a base | the first 2, or all of its main ones when they are more (REQ-WF-11) |
| P-WF-4 | Little words of a name, which take no stress in one (REQ-WF-8, D-491) | of, the, and, a, an, de, du, da, di, del, della, des, la, le, el, al, von, van, der, den, ibn, bin, bint; never the last word, and al, van, del, des, den, and der not where they open the name (*Al Gore*, *Van Morrison*) |
| P-WF-5 | Numerals after a name, said as its rank (REQ-WF-9, D-491) | I to XXIII, "the First" to "the Twenty-third"; the single letters I, V, and X only at the end or before "of", "the", or a comma; *Malcolm X*, *Lil Nas X*, and *Jamie xx* keep their letters. After any other word "one" to "twenty-three", for a numeral of at least two letters (D-511) |
| P-WF-6 | Names of popes and kings that are mainly another word, after which a numeral is a rank (REQ-WF-9, D-511) | Basil, Carol, Christian, Clement, Innocent, Paschal, Rama, Seti, Severus, Urban |
| P-WF-7 | Words that are no name beside a name (REQ-WF-5, D-517) | the function words of `KitConstants.functionWords`: the articles, pronouns, prepositions, conjunctions, auxiliaries, and the like, 105 of them; and a word whose key has a popularity (P-SRCH-7) of 110 or more, when only the AI answers give the name |
| P-WF-8 | Most pronunciations of a built name, phrase, or compound (REQ-WF-11) | 4; when its words' main sounds go together in more ways, the first of each word alone |

## 8. Models (P-FB)

| ID | Parameter | Value |
|---|---|---|
| P-FB-1 | Longest query given to a model | 64 characters, counted as a reader sees them, as P-ENT-6 counts (D-241) |
| P-FB-2 | Time limit | Apple's on-phone model 10 s, for its whole answer, REQ-FB-9's retry included (D-266, D-273) |
| P-FB-3 | Order shown | the small model first, then Apple's on-phone model, on a card and on a source line (D-267, D-268) |
| P-FB-4 | Apple's on-phone model in the app | off in every build, Debug included: it failed P-EVAL-4 on December 19, 2026 (D-303). Only the Debug-only evaluation run asks it (D-294) |
| P-FB-5 | Saved answers kept | 5,000; the least recently used are removed first. An answer is used when it is saved and each time step 6 shows it (D-262) |
| P-FB-6 | How Apple's on-phone model chooses its answer | greedy; REQ-FB-9's retry samples from the 20 likeliest choices with the seed 42, as tested in M17's planning (D-265) |
| P-FB-7 | Longest answer of Apple's on-phone model | 200 tokens, more than an answer of the guided shape needs (D-263, D-276) |
| P-FB-8 | The engines' source codes, stored on the phone with their answers | `small-model` (the small model), `apple-model` (Apple's on-phone model) (D-284) |

## 9. Bulk generation (P-GEN)

| ID | Parameter | Value |
|---|---|---|
| P-GEN-1 | Model | Claude Opus 5.6 at medium effort, as Claude Code subagents on the owner's subscription (D-436); Claude Opus 5.5 until December 22, 2026 (D-39) |
| P-GEN-2 | Words per chunk | 200 |
| P-GEN-3 | Canary words per chunk | 5 |
| P-GEN-4 | A chunk is rejected when | fewer than 4 canaries are close matches (P-EVAL-3), whatever the number of canaries, or it does not hold exactly P-GEN-3 canaries (R4-41), or more than 10% of its lines fail validation: the lines asked, canaries included, each failing when its answer is missing, invalid, or doubled, and each answer to no line asked one more failure (D-318) |
| P-GEN-5 | Word lists, in order | US place names (`places`, D-315), surnames (`surnames`), given names (`given-names`), then frequent words the dictionary lacks (`words`, D-317), then the words of approved drugs (`drugs`) and brands (`brands`, D-386), then US natural features and counties (`features`), food and drink (`food`), fiction and myth (`fiction`), and notable people's names (`notable-names`, D-389), then the words of fictional names with their series (`fictional-names`, D-403), then the headwords the dictionary lacks (`headwords`, D-446), then names from around the world (`world-names`, D-470) |
| P-GEN-6 | Lines in each part a generator subagent writes | 50 (D-314) |
| P-GEN-7 | Frequent words considered for generation | the 100,000 most frequent of wordfreq's English list (D-313, D-317, D-345) |
| P-GEN-8 | Rejections of one chunk in a row before `/generate` stops | 3 (D-322) |
| P-GEN-9 | Chunks `/generate` runs at once, each with its own generator subagent | 100 (D-343, D-344) |
| P-GEN-10 | The canaries of a `fictional-names` chunk that are `fiction` or `myth`, at least (REQ-GEN-2, D-423) | 3 |
| P-GEN-11 | Close American forms (P-EVAL-3) with which the run of `world-names` starts by itself (REQ-GEN-11, D-477) | 201 of the 283 test names, 71%; for `known-people` 830 of the 1,304 words of 600 full names (REQ-GEN-13) |
| P-GEN-12 | Words of people's names in `world-names` (REQ-GEN-1, D-470) | of 3 or more letters, each in the names of at least 2 people, or in the title of an English Wikipedia article about a well-known person, one in 10 or more Wikipedias; and of people without a family name on Wikidata only the words borne mostly in countries where fewer than 40% have one |
| P-GEN-13 | Direct calls (REQ-GEN-12, REQ-GEN-14) | `missing-names`: Claude Sonnet 5.6 at low effort, 500 names a call, 7 of 10 hidden names close (P-EVAL-3); `known-people`: Claude Opus 5.6 at low effort (medium until D-536), 300 people a call, 2 of 10, since a whole name is close only when each of its words is; a line asked at most 3 times; an answer line of at most 400 characters; a failed call made at most 3 times, after 30 seconds and then 2 minutes; a call ended after 15 minutes; the run stops after 5 chunks in a row put aside, or 3 finished ones in a row without a used share; 40 calls at once; the run stops at 80% of the week's limit unless told otherwise; at most 2 countries beside a name and 4 beside a person, and 9 words in a full name (D-501, D-502, D-519) |
| P-GEN-14 | Missing names (REQ-GEN-15) | of 3 to 25 letters, and of 2 or more in each part that a hyphen parts; a name of one person is left out when it is one slip (two letters that change places, one left out, one doubled, a neighbor on the keyboard, or another vowel, never the first letter alone) from a listed key of 5 letters or more with a popularity (P-SRCH-7) of at least 110; a second country is given when it has at least a third of the first's bearers (D-494) |
| P-GEN-15 | Batches paid with API credits (REQ-GEN-16) | the lists' models, efforts, and sizes of P-GEN-13; 500 calls under way at once; a look at the batches every 60 seconds; the run stops after 30 failed requests in a row; at most 48 tokens written for a name or 90 for a person, and besides 2,000 a call of names or 8,000 one of people. Prices for a million tokens, read and written: Claude Sonnet 5.6 $1 and $5, Claude Opus 5.6 $2 and $10. For the budget a call is taken to write as much as it may, and to read a token for each 1.5 bytes (D-532) |

## 10. Evaluation (P-EVAL)

| ID | Parameter | Value |
|---|---|---|
| P-EVAL-1 | Test set size | at least 300 items |
| P-EVAL-2 | Smallest count per category | Massachusetts place names 60; other US place names 40; people with a stated pronunciation of their own name 50; surnames and given names 50; slang 30; loanwords with both pronunciations 40; same-spelling words 30, each a word with every pronunciation it has by meaning accepted (D-289); fictional names 40 (D-403) |
| P-EVAL-3 | "Close" | at most one phoneme inserted, deleted, or substituted, after the comparison of `05` §4 (REQ-MRG-2), with the primary stress on the right syllable (REQ-EVAL-3, D-290) |
| P-EVAL-4 | Apple's on-phone model is switched on when | its rate of exact or close answers is at least 5 points above the small model's, overall and on names: the four name categories of P-EVAL-2 taken together, Massachusetts place names, other US place names, people with a stated pronunciation of their own name, and surnames and given names (D-298) |

## 11. Quality gate and budgets (P-DEV)

| ID | Parameter | Value |
|---|---|---|
| P-DEV-1 | Line coverage floor, each package | 90% |
| P-DEV-2 | UI smoke tests run on | Withdrawn: the gate runs no UI tests (D-56). It was one simulator: iPhone 16, iOS 18.0 |
| P-DEV-3 | Suggestions | 95% within 50 ms on the slowest supported iPhone, with the full dictionary, timed from the end of the pause of P-SRCH-1 until the suggestions are ready. The searches timed include, as their own group, long names the dictionary lacks typed letter by letter (D-276). The slowest supported iPhone is the iPhone XR, XS, or XS Max (A12 chip), the oldest that runs iOS 18 (D-240). With none at hand, the release measures on the owner's iPhone 16 Pro Max, where the limit is 16 ms, 50 ms divided by 3.125 (D-368) |
| P-DEV-4 | Exact lookup to results on screen | within 100 ms on the slowest supported iPhone (P-DEV-3); on the owner's iPhone 16 Pro Max, which stands in for it, within 32 ms (D-368) |
| P-DEV-5 | *Removed by D-471.* It was the largest dictionary file, 150 MB. The build reports the size and fails on none | |
| P-DEV-6 | Key list held in memory | at most 30 MB |
| P-DEV-7 | Swift code layout | 4 spaces of indentation; at most 100 columns in a line (D-54) |

## 12. Notation readers (P-CONV)

| ID | Parameter | Value |
|---|---|---|
| P-CONV-1 | Most distinct readings one General IPA string, or one variant of a Wikipedia template, gives through its optional parts (`03` §3.1, §3.4, D-85, D-153, D-161) | 4 |
| P-CONV-2 | Vowel pairs that mark a transcription of another accent (`03` §3.1, D-141, D-198) | əʊ ʌɪ ɔʊ ɛɪ ɑɪ ɑʊ ʌʊ anywhere; ɛə anywhere except before an r that no vowel follows; ɪə and ʊə before an r that a vowel follows |
| P-CONV-3 | Names of the letters of an initialism, each a word of its own (REQ-IPA-11, D-459) | a eɪ, b bi, c si, d di, e i, f ɛf, g dʒi, h eɪtʃ, i aɪ, j dʒeɪ, k keɪ, l ɛl, m ɛm, n ɛn, o oʊ, p pi, q kju, r ɑɹ, s ɛs, t ti, u ju, v vi, w ˈdʌbəlju or a shorter form of it (ˈdʌbəljə, ˈdʌbəju, ˈdʌbəjə, ˈdʌblju, ˈdʌbju, ˈdʌbjʊ, ˈdʌbjə), x ɛks, y waɪ, z zi; 0 ˈzɪɹoʊ or oʊ, 1 wʌn, 2 tu, 3 θɹi, 4 fɔɹ, 5 faɪv, 6 sɪks, 7 ˈsɛvən, 8 eɪt, 9 naɪn; & ənd, ænd, ən, or æn |
| P-PIN-1 | Most syllables of a word the dictionary lacks that the phone reads as pinyin (REQ-WF-7, D-488) | 3 |
| P-PIN-2 | Most syllables between two apostrophes, hyphens, or spaces of a name in pinyin (`03` §3.7) | 6 |

## 13. Names (P-NAME)

| ID | Parameter | Value |
|---|---|---|
| P-NAME-1 | The particles of a name, which never stand alone as a candidate of REQ-IMP-4 and join the word after them (`05` §3, D-194) | de, del, della, der, des, di, du, la, le, les, van, von, of, the (any capitals) |

## 14. Screens (P-UI)

| ID | Parameter | Value |
|---|---|---|
| P-UI-1 | Smallest contrast between the accent color and each background it stands on, in light and in dark appearance (REQ-A11Y-3, REQ-UI-27, D-329) | 4.5:1, as WCAG 2 computes contrast |
| P-UI-2 | Other American English sounds a card lists before "N more" (REQ-UI-11) | 4 |
| P-UI-3 | Usages written in plain words (REQ-MRG-6, D-437) | "strong form", "stressed form", "stressed": "when stressed"; "weak form", "unstressed form", "unstressed": "when unstressed"; "prevocalic", "weak form before vowels": "before vowels"; "weak form before consonants": "before consonants"; "rhotic": left out |
| P-UI-4 | *Removed by D-440.* It was the strength of the accent color behind a tinted tag | |
| P-UI-6 | Speaking speeds (REQ-UI-33), as rates of the system's speech from 0 to 1 | very slow 0; slow 0.1; normal 0.32, the setting's default; fast 0.5, the system's default (D-539) |
| P-UI-5 | Text styles of a card, the system's own, which follow Dynamic Type (REQ-UI-27, D-441) | Its spelling: large title, or the first of title and title 2 that fits on one line, and title 2 on several lines when none does; its own pronunciation's respelling: title 2 in bold; its tags, what stands beside and under them, and the notes: footnote. A favorite's spelling: title 2 |

## 15. Merge and categories (P-MRG, P-CAT)

| ID | Parameter | Value |
|---|---|---|
| P-MRG-1 | Contractions, which are never left out as possessives (REQ-MRG-11, REQ-FLOW-10, D-400) | he's, here's, how's, it's, let's, she's, that's, there's, this's, what's, when's, where's, who's, why's |
| P-MRG-2 | Shortest word cut out of a longer name (REQ-MRG-12, D-401) | 3 letters |
| P-MRG-3 | Most frequent words of the word frequency list that say how a name is written, with or without its accent (REQ-MRG-8, D-455) | 50,000 |
| P-MRG-4 | How often English text has the accented spelling of a word or a name that is shown with it, beside the plain one (REQ-MRG-8, D-508, D-512) | at least a quarter as often, 60 of the word frequency list's centibels: about one text in five; a name whose plain spelling another language writes as its own at least half as often, 30 of them; three words stay plain all the same: *electricite*, which the list misspells, *ese*, and *estadio*. The 5,000 most common last names of the 2020 Census stay plain where their letters are a `word` |
| P-CAT-1 | Popular spellings the AI pass is asked about whatever their kind (REQ-CAT-3) | the 20,000 most popular search keys, and those of the P-GEN-7 most frequent words that the dictionary has only as a `name`, such as *Germany* and *areas*, which are surnames in the Census lists |
| P-CAT-2 | Lines in a category chunk, without its hidden lines | 200 |
| P-CAT-3 | Hidden lines of known kind in a category chunk | 10; in a chunk of spellings at most 5 are ordinary words, the rest names (REQ-CAT-6) |
| P-CAT-4 | A category chunk is rejected when | fewer than 8 hidden lines are right, or more than 10% of its lines fail (REQ-CAT-6). Set by the pilot of December 21, 2026, in two rounds of 10 chunks: 93 of 100 hidden lines were right in the first, five of the other seven being right by the instructions (*ermine* as a `word`), which REQ-CAT-6 no longer hides; and 97 of 100 in the second |
| P-CAT-5 | Longest description the AI pass gives | 60 characters |
| P-CAT-6 | Wikipedia editions from which a one-word fictional name that the dictionary already has gains a `fiction` meaning (REQ-CAT-7, D-403) | 10; a Pokémon species, any number |
| P-CAT-7 | Meanings of one kind a card names before "more" (REQ-UI-10, D-396) | 3 |
| P-CAT-8 | The longest description of a brand taken from Wikidata (REQ-CAT-1, D-423) | 100 characters |
| P-CAT-9 | What a line of the category pass tells of a spelling, at most (REQ-CAT-6) | 6 of its sounds and 8 of its entries |

## 16. The review (P-REV)

| ID | Parameter | Value |
|---|---|---|
| P-REV-1 | Model of the review (REQ-REV-2) | Claude Opus 5.6, as Claude Code subagents on the owner's subscription: at medium effort for `senses`, `search`, `sounds`, and `natives`, at low effort for `contexts`, `order`, `say`, and `looks`, which the pilot of December 22, 2026 found as good (D-450); a `say` chunk may be asked at medium effort too (D-483); for `sounds` that of December 23 found medium better than low, and as good as high (D-454) |
| P-REV-2 | Lines in a review chunk, without its hidden lines | 200 |
| P-REV-3 | Hidden lines in a review chunk | 10 |
| P-REV-4 | A review chunk is rejected when | fewer than 8 hidden lines are right, or more than 10% of its lines fail |
| P-REV-5 | Popularity from which a word with two parts of speech or etymologies in Wiktionary is asked about (REQ-REV-1) | 75 |
| P-REV-6 | Parts of speech in a sense, at most (REQ-ENT-1) | 3 |
| P-REV-7 | Meanings in a line of `order`, at most (REQ-REV-5) | 20, the first in today's order |
| P-REV-8 | Popularity from which a spelling with one meaning is in stage B (REQ-REV-7) | 75 |
| P-REV-9 | Titles in one request to Wikipedia for evidence (REQ-REV-8) | 50 |
| P-REV-10 | Lines and hidden lines in a chunk (REQ-REV-11) | `order` 200 and 10; `say` 400 and 20; `contexts` 200 and 10; `search` 40 and none; `looks` 200 and 10; `sounds` 200 and 10; `natives` 200 and 10. Set by the pilot of December 22, 2026; `say` had 1,000 at first and then 650, until a sixth and then a quarter of the chunks were rejected, nearly all for planted mistakes missed late in the chunk (December 23, 2026); a `say` chunk that keeps failing is remade with 100 (D-483) |
| P-REV-11 | A chunk of these lists is rejected when | fewer than 80% of its hidden lines are right, or more than 10% of its lines fail |
| P-REV-12 | Longest explainer of a word's use (REQ-REV-13) | 30 characters |
| P-REV-13 | Shortest spelling that the first letters of a description's words make an acronym (REQ-REV-12, D-455) | 3 letters |
