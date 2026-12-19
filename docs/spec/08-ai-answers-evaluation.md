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
| REQ-ANS-4 | An answer may use the label `local` or `self` only for a fact it states, such as a person's own pronunciation. Every other label is assigned by the merge or by the app. |
| REQ-ANS-5 | An answer carries no respelling. One that is present is ignored: its `respelling` field is removed before the record is read (REQ-REC-3, D-87). |
| REQ-ANS-6 | An AI pronunciation is not marked reviewed until a person checks it and copies it into the override list. |

## 2. Bulk generation (REQ-GEN)

Words the dictionaries lack are answered in bulk by Claude, through the
owner's Claude subscription in Claude Code (D-35), always with Claude
Opus 5.5 (D-39). The project holds no API key.

| ID | Rule |
|---|---|
| REQ-GEN-1 | `gaps` lists what to generate: the spellings in the lists of P-GEN-5 that have no entry in the last build, most popular first, in chunk files of P-GEN-2 words under `data/work/gaps/`. A place line carries its state, so its answer is a `place` entry with the context "Name, State". |
| REQ-GEN-2 | `gaps` adds P-GEN-3 canary words to each chunk. A canary is a word whose pronunciation the dictionary already has from two or more source families. The generator is not told which words are canaries. |
| REQ-GEN-3 | One Claude Code subagent (P-GEN-1) answers one chunk. It is given the chunk and `data/generated/INSTRUCTIONS.md`, which is in git and holds the symbol set, the record format, the chunk's line format, and worked examples, none of them a word of the evaluation set. Both are in its prompt, and it has no tool but writing its answer file: it reads no file and searches nothing (D-295). It writes one record per line. |
| REQ-GEN-4 | `check-generated` checks a chunk: every line is a valid record (§1); every word asked is answered once and no other word appears; and the canaries are compared with the dictionary. P-GEN-4 decides rejection. A rejected chunk is discarded and generated again. In an accepted chunk, invalid lines are dropped, their words go back to `gaps`, and the canary lines are removed. |
| REQ-GEN-5 | An accepted chunk is saved as `data/generated/<list>-<number>.jsonl` and committed, with a line in `data/generated/log.jsonl` giving the model, the effort, the version of the instructions, the date, and the counts. |
| REQ-GEN-6 | The work can stop after any chunk and resume later. `gaps` skips every word an accepted chunk already answers. |
| REQ-GEN-7 | Generated answers enter the dictionary as the source `generated`, the lowest rank: labeled `ai`, not reviewed, with the confidence of P-CONF-3. The app flags them (`06` §3). |
| REQ-GEN-8 | When the owner checks an AI answer, they copy it into the override list, which then outranks it (REQ-ANS-6). |
| REQ-GEN-9 | Bulk generation does not start until the evaluation has reported the generator's accuracy and the owner has seen it (REQ-EVAL-5). |

## 3. The evaluation (REQ-EVAL)

| ID | Rule |
|---|---|
| REQ-EVAL-1 | The test set is `data/eval/testset.jsonl`, in git: at least P-EVAL-1 items, with the category floors of P-EVAL-2. Each item has a spelling, a kind, a context, a category, one or more accepted `en-US` pronunciations, an original-language pronunciation where there is one, and where the answer was verified: two independent published sources outside the dictionary's own sources, checked by the agent and approved by the owner with the whole set (D-287). Each item also says why it was chosen: about half of each category because the spelling could mislead, half without regard to difficulty from a stated list (D-288; the lists as D-293 sets them). A same-spelling word accepts every pronunciation it has, each tagged with its meaning (D-289). |
| REQ-EVAL-2 | These are scored: the small model; Apple's on-phone model; the bulk generator (Claude Opus 5.5 in Claude Code); and each dictionary source on its own. A model sees only the spelling and the context, never the dictionary: the on-phone models are asked the spelling, as a search asks them; the generator's subagents get each item's spelling and context in chunks, with the instructions, and no tool but writing their answers (D-295). A source's answer is its own records with the item's search key, from its import before the merge, picked as D-291 picks within an answer (D-296). The override list is not scored (D-296). An item that an engine's instructions give as an example is left out of every figure and listed apart (D-297). |
| REQ-EVAL-3 | For each engine and category the report gives the share of items that are exact (the same, per REQ-MRG-2, as an accepted answer), that have the primary stress on the right syllable, that are close (P-EVAL-3), and that got no answer. The stress is on the right syllable when, with the two pronunciations lined up sound by sound with the fewest changes, the syllables with primary stress of one are among those of the other, the lone syllable of a one-syllable pronunciation counting as stressed; a close answer has it too, so the shares nest (D-290). The pronunciation scored is the first `en-US` one of the record that matches the item by kind and context, else by kind, else the first record; an answer that `08` §1 rejects, or that keeps no `en-US` pronunciation, is no answer (D-291). Pronunciations are compared in General American form, so a `local` or `self` vowel kept before ɹ (REQ-IPA-10) is compared as General American writes it (D-292). Each row also gives its exact share of the items answered; each engine and source is also reported by half (D-288); and where the order of two sources is in question, the report counts how often each is exact on the items both answer differently (D-296). |
| REQ-EVAL-4 | `evaluate --engine <name>` runs an on-phone engine on the Mac and saves its answers. `evaluate --source <code>` scores a dictionary source from its import (D-296). `evaluate --answers <file>` scores answers made elsewhere: the generator's, written by Claude Code, and Apple's on-phone model's, made on an iPhone, since a Mac's answers differ from a phone's (D-272), by the Debug build's "Run evaluation" row in Settings and sent to the Mac by AirDrop (D-294). Answers and the report are kept under `data/eval/results/<date>/`. |
| REQ-EVAL-5 | The evaluation settles five things. (a) Whether Apple's on-phone model is switched on (P-EVAL-4, D-33) and the order of P-FB-3. (b) Whether the small model is good enough, or DeepPhonemizer is tried in its place. (c) Whether Wiktionary stays above CMUdict (P-SRC). (d) The confidence values (P-CONF), set from each source's measured accuracy. (e) How accurate the bulk generator is, which the owner sees before a bulk run. The evaluation of December 19, 2026 settled them: (a) off in every build, the order unchanged (D-303); (b) the small model stays: the trial of DeepPhonemizer that D-304 called for ended in M24's planning, since its English models mark no stress (D-311); (c) Wiktionary stays above (D-305); (d) measured values (D-306); (e) 93.0% exact (D-310). |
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
