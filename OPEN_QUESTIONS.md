# Open questions

Decisions not yet made and facts not yet checked. The spec (`docs/spec/`)
holds what is decided. Each question has an ID that is never reused.
When one is answered, the answer becomes a decision in
`docs/spec/01-requirements.md` or a value in `docs/spec/00-parameters.md`,
and the question is deleted from this file.

"Needed by" names the milestone in `PLAN.md` whose planning asks the
question. Tasks that need no decision are in `TODO.md`. IDs such as
`REQ-FB-2` refer to the spec.

## Yours to decide

| ID | Question | Needed by |
|---|---|---|
| O-1 | What is the app called? `PronunciationDict` is the working name for the target and module. No home-screen name is set. | M21 (the name with the icon); the App Store listing in M22 |
| O-21 | What is the app's icon, and does the app get a visual design beyond the system's look (an accent color, the type used for IPA and respellings)? The spec gives structure only. | M21 |
| O-25 | How much of the bulk run belongs to version 1? By the design notes' coverage figures, the lists of P-GEN-5 lack on the order of 100,000 spellings, which is about 500 chunks on the weekly limit (D-35). | M20 |
| O-30 | Should speech come back through a service the user holds a key for? The system voice cannot speak IPA (D-70). Of the providers M23 plans: Claude has no speech output; OpenAI's speech models take no IPA and shut down on January 6, 2027; Gemini's speech model is in preview and its IPA support is unconfirmed. Google Cloud Text-to-Speech documents IPA input but needs a Google Cloud key. Checked December 12, 2026. Whatever is chosen must pass the 20-word test of REQ-UI-21. | M23 |

## Facts to check

| ID | Question | Needed by |
|---|---|---|
| O-12 | Do the Claude subscription's terms allow publishing bulk-generated answers in a CC BY-SA dictionary (D-35)? | M20 |
| O-22 | Will an iPhone XR, XS, or XS Max be at hand for M22? They are the slowest supported iPhones (A12 chip), the oldest that run iOS 18, and P-DEV-3 is measured on one before the release. None was at hand in M13, which recorded the Mac's figures only (D-240, R3-17). | M22 |
| O-31 | Would Apple's voice speak our IPA correctly if it were written in Apple's own style? Audio failed its test (D-70), but the voice did read our IPA: words came out worse than the plain spelling, and both methods (the IPA attribute and SSML) failed alike. So a few symbols in the form of `03` §2 may be what it misreads: perhaps ɹ, ɡ (U+0261), where stress marks stand, ɚ and ɝ, tʃ and dʒ, or the dot. One way to check: the owner says a few words under Settings › Accessibility › Spoken Content › Pronunciations on the iPhone, which may show the system's own phonetic spellings. From those, write the symbol mapping, then rerun the 20-word test of REQ-UI-21 with the converted IPA on both devices. If it passes, a new decision reverses D-70, and the converter lives in `PronounceKit` (REQ-ARCH-2). Raised after M1, December 12, 2026. | M21 |

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

| ID | Gap | Suggested answer | Needed by |
|---|---|---|---|
| O-93 | Rank and confidence disagree: Misaki silver is rank 6 with confidence 0.60, AmEPD and CMUdict ranks 8 and 9 with 0.75, and REQ-MRG-3 orders by rank, so in 1,180 entries a silver-only form is "Common US" ahead of a better-supported one (*Carlos* /ˈkɑɹloʊz/, *Colin* /ˈkɑlɪn/). Also, `generated` counts as a family, so Moby and an AI answer that agree get 0.90. Found in R1. | Settle with the evaluation (P-SRC, A-16). | M19 |
| O-94 | An AI answer that carries `local`, `self`, or `original` keeps that label (REQ-MRG-4, REQ-MRG-7), so it is not labeled `ai` and the app shows no warning (REQ-UI-12), though REQ-GEN-7 says generated answers are labeled `ai`. Found in R1. | A pronunciation whose only source is `generated` is labeled `ai` whatever it carries, and an original-language one gets the warning too. | M20 |
| O-135 | Compounds and names built from parts (step 5 of `07` §1) come before the on-phone models (steps 6 and 7), so a wrong split stops the lookup before a model can answer. Of 3,029 frequent English words of six or more letters that the dictionary lacks and that reach step 5, 1,182 are composed, some from rare short entries (*masashi* as *masa* + *shi*, *goreng* as *gor* + *eng*, *mornin* as *mor* + *nin*). A popularity floor on the parts loses real compounds (64 loses 510 of 4,935) and still keeps some of these. Found in M14's planning. | Settle with the evaluation: compare step 5's answers with the models' on the evaluation set, and limit step 5 or move it after the models if they do better. | M19 |
| O-157 | A compound built in step 5 loses the boundary between its parts: normalizing moves the second part's stress to the onset REQ-SYL-3 picks, so *walkroute* is ˈwɔˌkɹut and respells WAW-kroot, not WAWK-root. Found in R3. | Keep the parts' boundary as a syllable boundary in a composed pronunciation. | M19 |
| O-158 | A query joined by hyphens counts as several words (REQ-KEY-5), so *mother-in-law's* skips step 3 and step 5 builds it as three words, each one-syllable word stressed: ˈmʌðɚ ˈɪn ˈlɔz. Found in R3. | Steps 3 and 5 treat a hyphen-joined query as one word and inflect its last part. | M19 |
| O-163 | Apple's guided answer can hold a context the record format refuses (empty for a place, a space at either end, a line break). The record is then invalid, the retry usually comes back the same, and the valid pronunciation is lost (REQ-ENT-2, `08` §1). Found in R3. | Trim the context; if it is then empty or holds a control character, keep the pronunciation as a word, or a name when Apple said person. | M19 |
| O-167 | D-261 promotes a secondary stress to primary only in answers of several words, so a one-word answer with only a secondary stress fails and gives no guess (*daggy*: the small model's dˌæɡi). Found in R3. | Promote it in a one-word answer too. | M19 |
| O-172 | P-SRCH-5's automatic correction was measured on words (D-245); on names the dictionary lacks it replaces 19.7% of the surnames tried, 30.0% of given names, and 6.4% of cities, sometimes with a rare key when a far more popular one is 0.5 dearer (*Arther* shows *aether*, popularity 64, cost 0.5, though *Arthur*, 153, costs 1.0). Found in R3. | Settle with the evaluation: no automatic correction when a far more popular match is within 0.5, if the evaluation bears it out. | M19 |
| O-173 | REQ-IDX-4 is silent when one entry's spelling and context give the same key; the code shows the spelling, so 19 keys show capitals where the context is plainer (*aryzta* shows ARYZTA, context *Aryzta*; *badenpowell* shows Baden-Powell, context Baden Powell). Found in R3. | The plainer of the two, by D-226's rule; 19 keys change at the next build. | M19 |
| O-179 | P-EVAL-4 switches Apple's on-phone model on when it beats the small model by 5 points "overall and on names", but does not say which of P-EVAL-2's categories count as names. Found in M18's planning. | The four name categories: Massachusetts places, other US places, people's own names, and surnames and given names. | M19 |

## Settled by the evaluation

The evaluation (REQ-EVAL-5) settles these in M19. Their current
defaults are in `docs/spec/00-parameters.md`.

| Question | Current default |
|---|---|
| Does Wiktionary or CMUdict rank higher in the merge? | Wiktionary (P-SRC) |
| What are the confidence values? | P-CONF |
| Which on-phone answer is shown first, and is Apple's on-phone model good enough to switch on? | The small model first; Apple's model off until it passes (P-FB-3, P-FB-4) |
| Is swift-bart-g2p accurate enough? | If not, DeepPhonemizer is the second candidate |
| How accurate is the bulk generator? | Unmeasured. The owner sees the figure before a bulk run (REQ-GEN-9) |
