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
| O-30 | Should speech come back through a service the user holds a key for? The system voice cannot speak IPA (D-70). *Since M21 it can, in Apple's own style, and speech returns in M25 (D-333), so this may no longer be needed.* Of the providers M23 plans: Claude has no speech output; OpenAI's speech models take no IPA and shut down on January 6, 2027; Gemini's speech model is in preview and its IPA support is unconfirmed. Google Cloud Text-to-Speech documents IPA input but needs a Google Cloud key. Checked December 12, 2026. Whatever is chosen must pass the 20-word test of REQ-UI-21. | M23 |

## Facts to check

| ID | Question | Needed by |
|---|---|---|
| O-22 | Will an iPhone XR, XS, or XS Max be at hand for M22? They are the slowest supported iPhones (A12 chip), the oldest that run iOS 18, and P-DEV-3 is measured on one before the release. None was at hand in M13, which recorded the Mac's figures only (D-240, R3-17). | M22 |

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

| ID | Gap | Suggested answer | Needed by |
|---|---|---|---|
| O-209 | The last waiting chunk of AI answers, `surnames-26`, has been rejected four times, each with all 205 lines valid but only 3 of its 5 hidden check names close (P-GEN-4 needs 4). A chunk's check names are fixed by its name (D-319), and the generator answers two of them the same way every time, unlike the dictionary: *Landor* as ˈlændɔɹ (LAN-dor) where AmEPD, CMUdict, and Moby give ˈlændɚ (LAN-der), and *Tiu* as tju (TYOO) where Wiktionary and Moby give ˈtiu (TEE-oo). Both readings are defensible for a surname, so retrying cannot pass. (`surnames-359` had the same trouble with *Howarth*, ˈhaʊɚθ against ˈhoʊwɚθ, and passed on its fourth try.) Found on December 19, 2026. | Delete the waiting chunk's files under `data/work/gaps/` so `gaps` writes its 200 surnames into a new chunk, `surnames-464`, with other check names, and generate that; the check stays as strict as for every other chunk. | M22 |
| O-157 | A compound built in step 5 loses the boundary between its parts: normalizing moves the second part's stress to the onset REQ-SYL-3 picks, so *walkroute* is ˈwɔˌkɹut and respells WAW-kroot, not WAWK-root. Found in R3. M19's planning found the dictionary's own compounds split the same way, since a stress mark always stands where the longest onset begins (REQ-IPA-2, D-77): *walkway* ˈwɔˌkweɪ respells WAW-kway, *lifeline* ˈlaɪˌflaɪn LYE-flyne, and *Pittsfield* ˈpɪtˌsfild PIT-sfeeld (found in M18). A fix needs a rule for where a stress mark may stand, which touches the whole dictionary; no evaluation figure depends on it, since the scores ignore secondary marks (REQ-MRG-2). The owner moved it to R4 in M19's planning. | Keep the parts' boundary as a syllable boundary in a composed pronunciation; for the dictionary's own words, decide in R4. | R4 |
