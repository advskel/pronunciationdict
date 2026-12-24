# 08 — AI answers and the evaluation

AI reaches the dictionary in two ways: bulk answers generated ahead of
time and shipped in the dictionary file (D-29), and answers the models
give on the phone (`07` §4). Both obey §1. The evaluation in §3 measures
them before they are trusted. Version 1 has no server and no cloud
model; §4 records what was set aside.

This file was planned as `08-server.md`. Decision D-28 changed its
subject.

## 1. A valid answer (REQ-ANS)

| ID | Rule |
|---|---|
| REQ-ANS-1 | An answer to one query is one to three records (`04` §2), one for each distinct thing the query could name. |
| REQ-ANS-2 | Each `en-US` pronunciation must read under `03` §3.1 and normalize. A record with one that does not is discarded. Its spelling must fold to the same key as the word that was asked. |
| REQ-ANS-3 | An answer may add an original-language pronunciation with its language code. It must pass `03` §6. |
| REQ-ANS-4 | An answer may use the label `local` or `self` only for a fact it states, such as a person's own pronunciation. Every other label is assigned by the merge or by the app. An answer's pronunciations are read in General American form whatever their label, and the label is not kept (D-366 (j)). |
| REQ-ANS-5 | An answer carries no respelling. One that is present is ignored: its `respelling` field is removed before the record is read (REQ-REC-3, D-87). |
| REQ-ANS-6 | An AI pronunciation is not marked reviewed until a person checks it and copies it into the override list. |

## 2. Bulk generation (REQ-GEN)

Words the dictionaries lack are answered in bulk by Claude, through the
owner's Claude subscription in Claude Code (D-35), with the model of
P-GEN-1 (D-39, D-436). The project holds no API key.

| ID | Rule |
|---|---|
| REQ-GEN-1 | `gaps` lists what to generate: the spellings in the lists of P-GEN-5 that have no entry in the last build, an entry only `generated` gives counting as none (D-324), most popular first, in chunk files of P-GEN-2 lines under `data/work/gaps/` (D-323). The places are D-315's list, largest population first, each listed when its name has no entry (D-316) and its context, "Name, State", is not the context of a `place` entry from a source other than `generated` (D-352); a place line carries its state, so its answer is a `place` entry with the context "Name, State". The surnames and given names are the 2020 Census lists', by rank, written with REQ-MRG-8's name capitals (D-323). The words are wordfreq's, by frequency, up to P-GEN-7, without the spellings D-317 and D-345 leave out. The drugs are D-386's words of Drugs@FDA, in the most products first, without a word step 3 of the lookup builds; the brands are D-386's names from Wikidata, in the most Wikipedia editions first, without a name of two or more words whose every word the last build has; both are `word` lines. D-389's four lists come from Wikidata: the US features, the most Wikipedia editions first, are `place` lines named without their generic words, each with its label and state as its context; the food and the fiction, the most editions first, are `word` lines; the notable names, by the Wikipedia articles about the people who carry them, are `name` lines; in each, a name of two or more words whose every word the last build has is not listed. D-403's fictional names are `fiction` lines, one for each word the last build lacks in a name, its context the series and its detail the whole name when it has more words, the names in the most Wikipedia editions first, then those of `data/fictional-names.tsv`, then MTGJSON's; a label is cleaned as D-389's are, and `data/fictional-series.tsv` names each universe's series and says whether all its names count, those Wikipedia has, or none, and which universes are mythologies, whose names are asked without a context and answered as `myth`. D-446's `headwords` are `word` or `name` lines (a `name` when Wiktionary has the headword only as a proper noun), from the file `compare` writes beside the private references: headwords of the Wiktionary extract that the last build does not answer, never only a form, a clipping, or a misspelling of another word, though what an initialism, an acronym, or an abbreviation stands for is a meaning (*MLB*, *yrs*, *3rd*, D-461), and never a sound without a vowel letter, which Wiktionary has as an interjection (*shh*, D-345). One in capitals only is no form that the lookup builds (*COPD* is not cop with an ending). They come in this order: those of the word frequency list, by rank; those both references have; the first's; the second's; without a phrase whose every word the last build has. `meanings` are the meanings the review adds (REQ-REV-6), answered there and not by `gaps`. When `gaps` asks what the lookup answers (D-317), steps 3 and 4 leave out every key whose entries have no American pronunciation from a source other than `generated`, an entry with only AI answers and a Wiktionary original counting as AI-only, so the lists are the same before and after a rebuild (D-351). |
| REQ-GEN-2 | `gaps` adds exactly P-GEN-3 canary words to each chunk, and fails with an error naming the chunk when the entries of its kind cannot give that many. A canary is an entry of the chunk's own kind (for `fictional-names`, of the kind `fiction`, `myth`, or `name`, given with its series or without a context, at least P-GEN-10 of them `fiction` or `myth` while the dictionary has that many, since the generator is weaker on them, D-423) whose `en-US` pronunciation the dictionary already has from two or more source families, never an example of the instructions; the canaries are picked and placed by a seed made from the chunk's name (D-319). The generator is not told which lines are canaries. |
| REQ-GEN-3 | One Claude Code subagent (P-GEN-1) answers one chunk, or what is left of it after a cut-off (D-314). It is given the chunk and `data/generated/INSTRUCTIONS.md`, which is in git and holds the symbol set, the record format, the chunk's line format, and worked examples; no example it gives, in its prose or its worked examples, is a word of the evaluation set or that word's answer, its respelling included (D-365). Both are in its prompt, and it has no tool but writing its answer files: it reads no file and searches nothing (D-295). It writes one record per line, as it goes, in parts of P-GEN-6 lines, each part a new file; the next subagent gets only the lines no part answers (D-314). |
| REQ-GEN-4 | `check-generated` joins a chunk's parts and checks them: every line is a valid record (§1); every line asked is answered once, an answer matching its line by search key and exact context, and nothing else is answered (D-318); an accepted answer takes its line's detail (D-403); and the canaries are compared with the dictionary in General American form (D-319, D-323). An answer to a line without a context is a `word`, a `name`, or a `myth`. A chunk that does not hold exactly P-GEN-3 canaries is refused, its files kept, and written again by `gaps`. P-GEN-4 decides rejection, counting failures as D-318 says; fewer than P-GEN-4's close canaries always rejects, whatever the number of canaries. A rejected chunk is discarded and generated again. In an accepted chunk, the lines that failed are dropped and their words go back to `gaps`, and the canary lines are removed. |
| REQ-GEN-5 | An accepted chunk is saved as `data/generated/<list>-<number>.jsonl`, each pronunciation with `reviewed` false, and `check-generated` adds a line to `data/generated/log.jsonl` giving the model, the effort, the version of the instructions, the date, and the counts (D-323). The chunk is committed once `check-generated` accepts it and the tests of `data/generated/` pass, without the full gate (D-322). The `/generate` skill runs chunks this way, up to P-GEN-9 at once, each with its own generator subagent, committing each accepted chunk alone, and stops when one chunk is rejected P-GEN-8 times in a row (D-322, D-343). |
| REQ-GEN-6 | The work can stop after any chunk, or within one (D-314), and resume later. `gaps` skips every spelling an accepted chunk already answers, in its own list and in later ones (D-323). |
| REQ-GEN-7 | Generated answers enter the dictionary as the source `generated`, the lowest rank: not reviewed, with the confidence of P-CONF-3. An `en-US` pronunciation whose only source is `generated` is labeled `ai`, whatever label its record carries, and an original-language one is labeled `original` and flagged too (D-320). The app flags them (`06` §3). |
| REQ-GEN-8 | When the owner checks an AI answer, they copy it into the override list, which then outranks it (REQ-ANS-6). |
| REQ-GEN-9 | Bulk generation does not start until the evaluation has reported the generator's accuracy and the owner has seen it (REQ-EVAL-5). The change to Claude Opus 5.6 was made without a new figure, at the owner's word (D-436). |
| REQ-GEN-10 | Accepted chunks reach the app at a rebuild: at the end of M20, whenever the owner asks, and for the release, each rebuild moving the data version (D-282, D-321). The manifest's `generated` entry has a fixed version, so a chunk alone changes neither the manifest nor the data version. The release waits until every chunk of version 1's run is accepted (D-313). |

## 3. The evaluation (REQ-EVAL)

| ID | Rule |
|---|---|
| REQ-EVAL-1 | The test set is `data/eval/testset.jsonl`, in git: at least P-EVAL-1 items, with the category floors of P-EVAL-2. Each item has a spelling, a kind, a context, a category, one or more accepted `en-US` pronunciations, an original-language pronunciation where there is one, and where the answer was verified: two independent published sources outside the dictionary's own sources, checked by the agent and approved by the owner with the whole set (D-287). Each item also says why it was chosen: about half of each category because the spelling could mislead, half without regard to difficulty from a stated list (D-288; the lists as D-293 sets them). A same-spelling word accepts every pronunciation it has, each tagged with its meaning (D-289). |
| REQ-EVAL-2 | These are scored: the small model; Apple's on-phone model; the bulk generator (P-GEN-1's model in Claude Code; its figures so far are Claude Opus 5.5's, D-436); and each dictionary source on its own. A model sees only the spelling and the context, never the dictionary: the on-phone models are asked the spelling, as a search asks them; the generator's subagents get each item's spelling and context in chunks, with the instructions, and no tool but writing their answers (D-295). A source's answer is its own records with the item's search key, from its import before the merge, picked as D-291 picks within an answer (D-296). The override list is not scored (D-296). An item that an engine's instructions give as an example is left out of every figure and listed apart (D-297). |
| REQ-EVAL-3 | For each engine and category the report gives the share of items that are exact (the same, per REQ-MRG-2, as an accepted answer), that have the primary stress on the right syllable, that are close (P-EVAL-3), and that got no answer. The stress is on the right syllable when, with the two pronunciations lined up sound by sound with the fewest changes, the syllables with primary stress of one are among those of the other, the lone syllable of a one-syllable pronunciation counting as stressed; a close answer has it too, so the shares nest (D-290). The pronunciation scored is the first `en-US` one of the record that matches the item by kind and context, else by kind, else the first record; an answer that `08` §1 rejects, or that keeps no `en-US` pronunciation, is no answer (D-291). Pronunciations are compared in General American form, so a `local` or `self` vowel kept before ɹ (REQ-IPA-10) is compared as General American writes it (D-292). Each row also gives its exact share of the items answered; each engine and source is also reported by half (D-288); and where the order of two sources is in question, the report counts, on the items both answer with different sounds, how often only the first is exact, only the second, both, and neither (D-296, D-364). |
| REQ-EVAL-4 | `evaluate --engine <name>` runs an on-phone engine on the Mac and saves its answers. `evaluate --source <code>` scores a dictionary source from its import (D-296). `evaluate --records <file> [--name <name>]` scores the generator's record lines, written by Claude Code (D-295). `evaluate --answers <file>` scores answers files made elsewhere: Apple's on-phone model's, made on an iPhone, since a Mac's answers differ from a phone's (D-272), by the Debug build's "Run evaluation" row in Settings and sent to the Mac by AirDrop (D-294). Answers and the report are kept under `data/eval/results/<date>/`. |
| REQ-EVAL-5 | The evaluation settles five things. (a) Whether Apple's on-phone model is switched on (P-EVAL-4, D-33) and the order of P-FB-3. (b) Whether the small model is good enough, or DeepPhonemizer is tried in its place. (c) Whether Wiktionary stays above CMUdict (P-SRC). (d) The confidence values (P-CONF), set from each source's measured accuracy. (e) How accurate the bulk generator is, which the owner sees before a bulk run. The evaluation of December 19, 2026 settled them: (a) off in every build, the order unchanged (D-303); (b) the small model stays: the trial of DeepPhonemizer that D-304 called for ended in M24's planning, since its English models mark no stress (D-311); (c) Wiktionary stays above (D-305); (d) measured values (D-306); (e) 93.0% exact (D-310). Before the run of `fictional-names`, the generator was scored on the category of fictional names, and the owner saw the figure and chose the whole list (D-403, D-409): 82.6% exact and 91.3% close of 69, with version 4 of the instructions (`data/eval/results/2026-12-22/`); the run used version 5, which adds only the form of a mythology line. |
| REQ-EVAL-7 | **The private references** (D-434, D-445). `compare --reference <folder>` reads the owner's reference dictionaries from a folder outside the repository, which also holds a table of each one's symbols and shorthand. A partial form is completed from the form before it or left out, forms marked as another country's are left out, and a row about one person or place is compared with that entry. For each reference it measures our first sound and our nearest one, as REQ-REV-14 does, by kind, by source, by popularity, and for the noun and verb of a split word; ə and ʌ, and forms that differ only in what both references leave open (-ʃənəl and -ʃnəl), read alike. It prints totals, which are the only figures that may go into the project (`data/eval/results/`), and writes the words to the folder itself: where both references differ from every sound we show, and the headwords we lack. It refuses a folder inside the repository. What may be committed of it is in `09` §2 (D-462). |
| REQ-EVAL-6 | Each value changed as a result is updated in `00`, with the date and the figure that justified it. |

## 4. Set aside: the online fallback server and Apple's cloud model

The earlier plan had a small server between the app and Claude Haiku
5.5: it held the API key, saved each answer so a word was paid for once,
and limited use per phone (design notes §7). The owner dropped it from
version 1 (D-28), and with it the consent notice (D-19) and "suggest a
fix" (D-34).

If a later version brings it back, the research of December 12, 2026
found these monthly costs at about 1,000 requests a day, before Claude
usage:

| Option | Cost | Note |
|---|---|---|
| Swift (Hummingbird 2) on Fly.io, SQLite on a volume | about $2 to $4 | Links `PronounceKit`, so folding and validation keep one implementation |
| Swift on Render | about $7 and up | The free tier sleeps and keeps no data |
| Swift on Google Cloud Run, Firestore | about $0 | Firestore through hand-written REST; no hard spending cap |
| TypeScript on Cloudflare Workers, D1 | $0 to $5 | A second language; folding and validation rewritten |

Anthropic has no official Swift SDK, so a Swift server calls the REST
API directly.

**Apple's cloud model.** The spec of December 12, 2026 also had Apple's
model on Private Cloud Compute as a third engine, on iOS 27 or later,
with an entitlement from Apple. It got the same instructions as the
on-phone model and could return up to three entries. Its answers were
labeled `ai`, had a confidence of 0.40 and a time limit of 10 seconds,
and went first when they arrived; a guess equal to one joined it. No
network, a used-up daily quota, or an unavailable service counted as no
answer, and Apple's upgrade prompt was never shown. Because it sent the
query to Apple, Settings had a switch, "Use Apple Intelligence for
unknown words", that turned Apple's models off. The owner dropped the
cloud model and the switch from version 1 the same day (D-49, D-50):
version 1 answers on the phone only. A later version may add answers
from Claude.
