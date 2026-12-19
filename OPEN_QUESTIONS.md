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
| O-94 | An AI answer that carries `local`, `self`, or `original` keeps that label (REQ-MRG-4, REQ-MRG-7), so it is not labeled `ai` and the app shows no warning (REQ-UI-12), though REQ-GEN-7 says generated answers are labeled `ai`. Found in R1. | A pronunciation whose only source is `generated` is labeled `ai` whatever it carries, and an original-language one gets the warning too. | M20 |
| O-157 | A compound built in step 5 loses the boundary between its parts: normalizing moves the second part's stress to the onset REQ-SYL-3 picks, so *walkroute* is ˈwɔˌkɹut and respells WAW-kroot, not WAWK-root. Found in R3. M19's planning found the dictionary's own compounds split the same way, since a stress mark always stands where the longest onset begins (REQ-IPA-2, D-77): *walkway* ˈwɔˌkweɪ respells WAW-kway, *lifeline* ˈlaɪˌflaɪn LYE-flyne, and *Pittsfield* ˈpɪtˌsfild PIT-sfeeld (found in M18). A fix needs a rule for where a stress mark may stand, which touches the whole dictionary; no evaluation figure depends on it, since the scores ignore secondary marks (REQ-MRG-2). The owner moved it to R4 in M19's planning. | Keep the parts' boundary as a syllable boundary in a composed pronunciation; for the dictionary's own words, decide in R4. | R4 |
