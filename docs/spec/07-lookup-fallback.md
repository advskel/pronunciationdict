# 07 — Lookup and fallback

What happens between a submitted query and a result. Version 1 has no
server (D-28) and no cloud model (D-49): every step runs on the phone.
The lookup flow and the saved answers' logic live in `PronounceFlow`
(D-124).

## 1. The lookup flow (REQ-FLOW)

| Step | What it tries | Result |
|---|---|---|
| 1. Exact | Entries with the query's search key (REQ-READ-1) | found |
| 2. Words | Full-text match on the query's words (REQ-READ-3) | found |
| 3. Inflection | A plural, past, "-ing", or possessive of a known word (§3) | derived |
| 4. Typo | Fuzzy matching against every key (§2) | corrected, or "did you mean" |
| 5. Composition | A name or phrase of known words, right after step 4 (D-393), or a compound of two known words, after step 7 gives nothing (D-308) (§3) | derived |
| 6. Saved answer | An earlier model answer for this query (§5) | saved |
| 7. Models | The small model; Apple's on-phone model is off (§4, P-FB-4, D-303) | guess |

| ID | Rule |
|---|---|
| REQ-FLOW-1 | A lookup starts only when the user submits: the return key, or a tap on a suggestion or a recent search. Typing only updates suggestions (D-33). |
| REQ-FLOW-2 | The search field takes at most P-FB-1 characters. A query with an empty search key does nothing. |
| REQ-FLOW-3 | Steps run in the order 1, 2, 3, 4, 6, 7, 5, and the first one that gives a result ends the lookup: step 5 runs only when no saved answer and no model answers (D-308), except for a query of several words, whose name or phrase of known words (REQ-WF-5) is built right after step 4, before steps 6 and 7 (D-393). When the words as typed do not all have entries, and the lookup corrects, each word that P-SRCH-5 would correct alone is replaced and the name built from the corrected words is shown as a correction (REQ-FLOW-6). Step 4 ends it only when it corrects automatically; otherwise its "did you mean" list is shown above whatever a later step gives. A read of the dictionary that fails in any step, step 5 included, shows the dictionary problem (REQ-UI-16), unless the read was cancelled (D-366). |
| REQ-FLOW-4 | In step 1, entries whose spelling equals the query, ignoring case, come first; the rest follow. Within the first group, for a query with a capital, the entries spelled exactly as typed, capitals included, come first (D-277). A query in small letters says nothing of capitals, since the search field sets none (REQ-UI-5): its first group keeps the order of its kinds, the main one first, and in each kind the entries spelled exactly as typed come first, so that *maria* shows the name before the word, and *start* the word before START (D-429). Otherwise each group is in `sort` order. This order places the cards (REQ-UI-9), and picks a base and a part in §3 (D-277); within a card, the entries stand in `sort` order, the main kind first, so *texas* typed in small letters shows the card *Texas*, a place (D-396). |
| REQ-FLOW-5 | Step 2 runs for a query of two or more words. Every word must match as a prefix. If nothing matches, each word that is not itself a key, and that no key starts with (D-285), is replaced by its best whole-key match (§2, REQ-SRCH-4's first "Did you mean" word), and the match is tried once more; a result found that way is shown as a correction, naming the query as typed with those words replaced by their display texts (D-249). |
| REQ-FLOW-6 | After a correction (step 2's second try, or step 4's automatic correction), the result names what it shows and offers the query as typed; the search field keeps the query as typed. Choosing that runs the rest of the lookup on the query as typed without correcting it: step 4 only offers "Did you mean", leaving out the correction turned down and the display texts of the entries it showed, and steps 6, 7, and 5 follow, in REQ-FLOW-3's order (D-249, D-285, D-308, D-366). |
| REQ-FLOW-7 | No step needs the network (D-49). |
| REQ-FLOW-8 | Every step returns entries in the one entry model (`04` §1), so every result is shown the same way. |
| REQ-FLOW-9 | A query that ends in an apostrophe and an s, apart from signs its search key ignores, such as *elmo's* or *elmo's?*, is answered by step 3 (§3) instead of step 1 when step 1's entries are something else: none is spelled with an apostrophe, none has the sound of the possessive that step 3 builds (REQ-MRG-2), and step 3 builds it from a source other than the AI answers. A search key drops the apostrophe, so *Elmos*, from Elmos Semiconductor, has the same key (D-407). |
| REQ-FLOW-10 | A query, or a correction's text, that does not end as a possessive does, in an s and an apostrophe in either order, is not answered by a bare possessive when an entry of its key is spelled as none: *months* does not show CMUdict's *months'*. A bare possessive is an entry of one word that ends so, has no context, and is no contraction (P-MRG-1) and no `brand` whose name ends in an apostrophe and an s (*Wendy's*, D-410). When every entry of the key is spelled as a possessive, all show (*Alzheimer's*, D-424). |

## 2. Suggestions and typo correction (REQ-SRCH)

Search is typo-tolerant and predictive (D-31, D-32). The matcher is pure
Swift, in `PronounceKit`. Step 4's automatic correction and "Did you mean"
words, and step 3's choice of a base (§3), are decided there too, once,
for the lookup and for `gaps` (`08` §2), which decides what the lookup
answers as the app does (D-317, D-354).

| ID | Rule |
|---|---|
| REQ-SRCH-1 | At launch the app loads every listed search key (REQ-IDX-5) and its popularity into memory, off the main thread (REQ-READ-2), within P-DEV-6, once for the whole app (D-241). Until that finishes, suggestions are plain prefix matches read from the database: the keys that start with the text, through REQ-READ-6, ranked as below (D-235). |
| REQ-SRCH-2 | Suggestions for the folded text typed so far are: keys that start with it, those of the list in memory and, read from the dictionary (REQ-READ-6), those that are not listed, ranked together (D-404); keys with a beginning that is within the allowed edits of it (P-SRCH-3); and, for two or more words, full-text matches (REQ-READ-3). Keys are ranked by cost (P-SRCH-4; a true prefix costs nothing; a key costs what its cheapest beginning costs), then popularity, then length, then code points (D-236). A full-text match counts as exact: the full-text matches follow the keys that start with the text and come before every key that needs an edit, in the read's order (D-237). A key shows its display text (REQ-IDX-4); a full-text match shows its entry's context, or its spelling when the entry is plain (REQ-ENT-9): a `fiction` entry's context is its series, so "van hels" offers *Van Helsing* and not *Dracula* (D-423). A text already listed is not listed again. Up to P-SRCH-2 are shown. |
| REQ-SRCH-3 | Edit distance counts inserted, deleted, and substituted letters and swaps of two neighbors, over the letters of the folded key. A letter takes part in at most one edit (D-285). |
| REQ-SRCH-4 | On submit, typo correction compares the whole query key with the whole listed keys, so a name only the AI answers give is offered as a correction only when it is popular enough to be listed (D-404, D-407), within P-SRCH-3, counting each display text once, at its lowest cost (D-249). P-SRCH-5 decides whether to correct automatically. Otherwise the best matches, up to P-SRCH-6, are offered as "Did you mean". Where the lookup asks whether a word is a key or the start of one, it asks the dictionary too, for the keys the list does not hold (D-404); a compound's parts never need it, since a key with a `word` is always listed. A submit before the key list has loaded waits for it; if the list failed to load, step 2's second try, step 4, and step 5's compounds are skipped (D-249, D-278). |
| REQ-SRCH-5 | Matching runs off the main thread, a new keystroke cancels the search in progress, and results arrive within P-DEV-3. |

## 3. Word-form rules (REQ-WF)

| ID | Rule |
|---|---|
| REQ-WF-1 | **Inflection** applies to a one-word query; words joined only by hyphens count as one word, whose last part takes the ending (*mother-in-law's*, D-301). Bases are tried in this order: without a final "s"; without "es"; "ies" as "y"; without a typed "'s" or "s'"; without "d"; without "ed"; "ied" as "y"; without "ing" plus "e"; without "ing" (D-244). For "ed" and "ing", a doubled final consonant is also undone, right after the base that keeps it (*stopped*, *running*). Of the bases of at least P-WF-1 letters, the first that has a plain entry (REQ-ENT-9) other than a `name` or `fiction` is used, else the first that has a `name` or `fiction` entry (D-244, D-398, D-407). A base's entries come in step 1's order, those spelled as the base is typed first (D-248). When step 4 has an automatic correction for the query, an entry with no American pronunciation from a source other than `generated` is passed over: *adress* is corrected to *address*, not built from the AI answer *Adres* (D-353). It is used all the same when the correction is to one of the query's own bases (*Indyas* to *Indya*), or when the query ends in a typed apostrophe and an s (*Indya's*), which is no typo (D-413). |
| REQ-WF-2 | The ending's sound is added to the base's pronunciation, and the result is normalized. Plural and possessive: ɪz after s z ʃ ʒ tʃ dʒ; s after p t k f θ; z otherwise. Past: ɪd after t or d; t after p k f θ s ʃ tʃ; d otherwise. "-ing": ɪŋ. A base of one syllable without a mark takes the primary stress when the ending adds a syllable (*running* ˈɹʌnɪŋ, D-242). |
| REQ-WF-3 | The result is one entry: the spelling as typed, the base's kind (with its series, for a `fiction` entry), the detail "from *base*" with the base entry's spelling, and up to P-WF-3 of the base's `en-US` pronunciations, each extended. They are labeled `derived`, with the base pronunciation's note and sources, references included, and the confidence of P-CONF-4 (D-248). One built from a pronunciation of REQ-IPA-10 keeps its vowel before ɹ (D-243). |
| REQ-WF-4 | **Compound.** A one-word query (words joined only by hyphens count as one, D-301) whose key splits into two parts of at least P-WF-2 letters, each with a `word` entry without a context whose spelling has no capital or is as the query spells the part (D-277, D-407), is composed from the first `en-US` pronunciation of each part. Of several splits, the one whose less popular part (P-SRCH-7) is the most popular wins; then the one whose shorter part is longest; then the first from the left (D-246). The first part keeps its primary stress, or takes it on its one syllable; the second part's primary stress, or its one syllable, becomes secondary (D-242). The result is a `word` (D-248). |
| REQ-WF-5 | **Name.** A query of two or more words (words joined only by hyphens count as one, D-301), each with a plain entry (exact, or by inflection), is composed from each word's first `en-US` pronunciation, joined by spaces. A word typed in small letters only takes the plain entry spelled exactly so; any other word, or one without such an entry, takes the first plain entry in `sort` order, which is of the spelling's main kind (REQ-IDX-3), those spelled as typed apart from case before any other: "nice job" and "Nice Job" are the everyday words, not the surnames said ˈnis and dʒoʊb, and "kline" is Kline, not *k-line* (D-418). A word that ends in an apostrophe and an s is answered as REQ-FLOW-9 answers a query that is the possessive alone, by the form step 3 builds or else by the first plain entry in step 1's order: "luca's house" is built from *Luca*, not from *Lucas*, and *levi's* is Levi's, not Levis. A word of one syllable takes the primary stress (D-242). The result is a `name` when any word's entry is a `name`, else a `word` (D-248). |
| REQ-WF-6 | A composed result is one entry, spelled as typed, labeled `derived`, with the detail "from *part* + *part*" in the spellings of the parts' entries, every part's sources once each, references included, and the confidence of P-CONF-5 (D-248). A composed pronunciation keeps the vowel before ɹ when any of its parts does (D-243). |

## 4. Models (REQ-FB)

A word the dictionary and the rules cannot answer goes to the models on
the phone (D-33, D-49). The engines live in `PronounceFallback` (A-12).

| ID | Rule |
|---|---|
| REQ-FB-1 | Every engine has one interface: given a query, it returns records (`04` §2) or nothing. A failure, a refusal, a timeout, or an invalid answer is "nothing". The user never sees an engine's error. |
| REQ-FB-2 | **Small model.** swift-bart-g2p, bundled in the app (about 3 MB), on every phone, with no network. It answers only when every character of the query is a letter a to z (any case), an apostrophe of P-KEY-2, a period, or a separator of REQ-KEY-5; any other character, such as an accented letter, a digit, or a symbol even standing alone (*rock & roll*), means no answer (D-260, D-279). Each word of the query, split as its tokens are (REQ-KEY-5), is lowercased and predicted on its own: every apostrophe is given as `'`, and periods are dropped. Its output is Misaki notation, read per `03` §3.2. The words' answers are joined by spaces, and in an answer of several words, a word of one syllable without a primary stress takes it (D-261); an answer of one word that has a secondary stress and no primary takes the primary where its first secondary stands (D-299). It gives one pronunciation of kind `word`. |
| REQ-FB-3 | **Apple's on-phone model.** Used when the phone runs P-VER-3, the system reports the model available, and P-FB-4 allows it. It is asked, through guided generation, for a fixed shape: American IPA, and the kind of thing the query names, from P-ENT-1, with a context as P-ENT-5 gives it only for a place, a person, an organization, or a topic. It is not asked for an original language (D-263). The instructions give the symbol set and a few examples, and fit the model's context window of about 4,000 tokens (D-264). It answers by greedy choice (D-265). The answer is read per `03` §3.1. Its context is trimmed of spaces at its ends; if it is then empty, or holds what REQ-REC-3 refuses, the pronunciation is kept without it, in a `word`, or a `name` when the model said person (D-300). |
| REQ-FB-4 | *Removed by D-49.* Version 1 does not use Apple's cloud model (Private Cloud Compute). What was specified is in `08` §4. |
| REQ-FB-5 | Availability is checked at each lookup. An unavailable engine is skipped silently, whatever the reason. |
| REQ-FB-6 | **Combining.** The small model's answer is shown at once. When the on-phone Apple answer arrives: if it is the same (REQ-MRG-2), the two become one pronunciation with both as sources (P-CONF-7); if not, it is shown second (P-FB-3). Both engines' answers make one card, with the kind and context Apple's model gave, if any (D-268). |
| REQ-FB-7 | The small model's and the on-phone Apple model's pronunciations are labeled `guess`. |
| REQ-FB-8 | Apple's on-phone engine has the time limit of P-FB-2, for its whole answer, REQ-FB-9's retry included (D-266, D-273). A late answer updates the result only if that result is still on screen. When the user moves on, the engine's work goes on within the limit, and its answer is saved (REQ-SAVE-1, D-270). |
| REQ-FB-9 | An answer that fails validation (`08` §1) is discarded. The engine is asked at most once more; Apple's on-phone model is then asked with sampling (P-FB-6, D-265). |
| REQ-FB-10 | The evaluation runs these same engines, instructions, and checks (`08` §3), so what is measured is what ships. |
| REQ-FB-11 | When the search field goes from empty to holding text, each engine gets ready for a query that may follow: Apple's on-phone model, when available, loads and reads its instructions and the prompt's opening, and the next greedy ask uses that session. Nothing is asked, and typing still starts no lookup (REQ-FLOW-1, D-273). |

## 5. Saved answers (REQ-SAVE)

| ID | Rule |
|---|---|
| REQ-SAVE-1 | After step 7, once every engine has answered or run out of time, the combined result is saved under the query's search key, with every engine that was asked, whether it answered or not (REQ-USR-3, D-270, D-284). Submitting the query again while step 7 runs joins that ask (D-284). |
| REQ-SAVE-2 | Step 6 shows a saved answer with its labels. If an engine that was not asked then, because it was unavailable, is available now, it is asked in the background and the saved answer is updated (D-284). An answer from an engine this build does not have is shown as saved (D-284). This is how the small model's guess gains Apple's answer once Apple's on-phone model becomes available. |
| REQ-SAVE-3 | A saved answer is deleted once the dictionary has an entry for its key. |
