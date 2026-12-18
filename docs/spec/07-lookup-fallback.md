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
| 5. Composition | A compound of two known words, or a name of known words (§3) | derived |
| 6. Saved answer | An earlier model answer for this query (§5) | saved |
| 7. Models | The small model and Apple's on-phone model (§4) | guess |

| ID | Rule |
|---|---|
| REQ-FLOW-1 | A lookup starts only when the user submits: the return key, or a tap on a suggestion or a recent search. Typing only updates suggestions (D-33). |
| REQ-FLOW-2 | The search field takes at most P-FB-1 characters. A query with an empty search key does nothing. |
| REQ-FLOW-3 | Steps run in order, and the first one that gives a result ends the lookup. Step 4 ends it only when it corrects automatically; otherwise its "did you mean" list is shown above whatever a later step gives. |
| REQ-FLOW-4 | In step 1, entries whose spelling equals the query, ignoring case, come first; the rest follow. Each group is in `sort` order, so generic entries come before specific ones within each group (D-127). |
| REQ-FLOW-5 | Step 2 runs for a query of two or more words. Every word must match as a prefix. If nothing matches, each word is corrected by §2 and the match is tried once more; a result found that way is shown as a correction. |
| REQ-FLOW-6 | After an automatic correction, the result names the word it shows and offers the query as typed. Choosing that continues at step 5. |
| REQ-FLOW-7 | No step needs the network (D-49). |
| REQ-FLOW-8 | Every step returns entries in the one entry model (`04` §1), so every result is shown the same way. |

## 2. Suggestions and typo correction (REQ-SRCH)

Search is typo-tolerant and predictive (D-31, D-32). The matcher is pure
Swift, in `PronounceKit`.

| ID | Rule |
|---|---|
| REQ-SRCH-1 | At launch the app loads every search key and its popularity into memory, off the main thread (REQ-READ-2), within P-DEV-6, once for the whole app (D-241). Until that finishes, suggestions are plain prefix matches read from the database: the keys that start with the text, through REQ-READ-6, ranked as below (D-235). |
| REQ-SRCH-2 | Suggestions for the folded text typed so far are: keys that start with it; keys with a beginning that is within the allowed edits of it (P-SRCH-3); and, for two or more words, full-text matches (REQ-READ-3). Keys are ranked by cost (P-SRCH-4; a true prefix costs nothing; a key costs what its cheapest beginning costs), then popularity, then length, then code points (D-236). A full-text match counts as exact: the full-text matches follow the keys that start with the text and come before every key that needs an edit, in the read's order (D-237). A key shows its display text (REQ-IDX-4); a full-text match shows its entry's context, or its spelling when it has none. A text already listed is not listed again. Up to P-SRCH-2 are shown. |
| REQ-SRCH-3 | Edit distance counts inserted, deleted, and substituted letters and swaps of two neighbors, over the letters of the folded key. |
| REQ-SRCH-4 | On submit, typo correction compares the whole query key with whole keys, within P-SRCH-3. P-SRCH-5 decides whether to correct automatically. Otherwise the best matches, up to P-SRCH-6, are offered as "Did you mean". |
| REQ-SRCH-5 | Matching runs off the main thread, a new keystroke cancels the search in progress, and results arrive within P-DEV-3. |

## 3. Word-form rules (REQ-WF)

| ID | Rule |
|---|---|
| REQ-WF-1 | **Inflection** applies to a one-word query. Bases are tried in this order: without a final "s"; without "es"; "ies" as "y"; without a typed "'s" or "s'"; without "ed"; without "d"; "ied" as "y"; without "ing"; without "ing" plus "e". For "ed" and "ing", a doubled final consonant is also undone (*stopped*, *running*). The first base of at least P-WF-1 letters that has a `word` or `name` entry is used. |
| REQ-WF-2 | The ending's sound is added to the base's pronunciation, and the result is normalized. Plural and possessive: ɪz after s z ʃ ʒ tʃ dʒ; s after p t k f θ; z otherwise. Past: ɪd after t or d; t after p k f θ s ʃ tʃ; d otherwise. "-ing": ɪŋ. |
| REQ-WF-3 | The result is one entry: the spelling as typed, the base's kind, the detail "from *base*", and up to P-WF-3 of the base's `en-US` pronunciations, each extended. They are labeled `derived`, with the base's sources and the confidence of P-CONF-4. |
| REQ-WF-4 | **Compound.** A one-word query whose key splits into two `word` entries, each part at least P-WF-2 letters, is composed from them. Of several splits, the one whose shorter part is longest wins. The second part's primary stress becomes secondary. |
| REQ-WF-5 | **Name.** A query of two or more words, each with a `word` or `name` entry (exact, or by inflection), is composed from each word's first pronunciation, joined by spaces. |
| REQ-WF-6 | A composed result is one entry labeled `derived`, with the detail "from *part* + *part*" and the confidence of P-CONF-5. |

## 4. Models (REQ-FB)

A word the dictionary and the rules cannot answer goes to the models on
the phone (D-33, D-49). The engines live in `PronounceFallback` (A-12).

| ID | Rule |
|---|---|
| REQ-FB-1 | Every engine has one interface: given a query, it returns records (`04` §2) or nothing. A failure, a refusal, a timeout, or an invalid answer is "nothing". The user never sees an engine's error. |
| REQ-FB-2 | **Small model.** swift-bart-g2p, bundled in the app (about 3 MB), on every phone, with no network. Each word of the query is lowercased and predicted on its own. Its output is Misaki notation, read per `03` §3.2. It gives one pronunciation of kind `word`. |
| REQ-FB-3 | **Apple's on-phone model.** Used when the phone runs P-VER-3, the system reports the model available, and P-FB-4 allows it. It is asked, through guided generation, for a fixed shape: American IPA, and optionally a kind, a context, and an original language with its IPA. The instructions give the symbol set and a few examples, and fit the model's context window of about 4,000 tokens. The answer is read per `03` §3.1. |
| REQ-FB-4 | *Removed by D-49.* Version 1 does not use Apple's cloud model (Private Cloud Compute). What was specified is in `08` §4. |
| REQ-FB-5 | Availability is checked at each lookup. An unavailable engine is skipped silently, whatever the reason. |
| REQ-FB-6 | **Combining.** The small model's answer is shown at once. When the on-phone Apple answer arrives: if it is the same (REQ-MRG-2), the two become one pronunciation with both as sources (P-CONF-7); if not, it is shown second (P-FB-3). |
| REQ-FB-7 | The small model's and the on-phone Apple model's pronunciations are labeled `guess`. |
| REQ-FB-8 | Apple's on-phone engine has the time limit of P-FB-2. A late answer updates the result only if that result is still on screen. |
| REQ-FB-9 | An answer that fails validation (`08` §1) is discarded. The engine is asked at most once more. |
| REQ-FB-10 | The evaluation runs these same engines, instructions, and checks (`08` §3), so what is measured is what ships. |

## 5. Saved answers (REQ-SAVE)

| ID | Rule |
|---|---|
| REQ-SAVE-1 | After step 7, the combined result is saved under the query's search key, with the engines that answered (REQ-USR-3). |
| REQ-SAVE-2 | Step 6 shows a saved answer with its labels. If an engine that did not answer then is available now, it is asked in the background and the saved answer is updated. This is how the small model's guess gains Apple's answer once Apple's on-phone model becomes available. |
| REQ-SAVE-3 | A saved answer is deleted once the dictionary has an entry for its key. |
