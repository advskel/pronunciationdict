# Open questions

Decisions not yet made and facts not yet checked. `PLAN.md` holds what is
decided. When a question here is answered, write the answer into the plan
and delete the entry. Section numbers refer to `PLAN.md`.

Tasks that need no decision are in `TODO.md`.

## Yours to decide

| Question | Context |
|---|---|
| What is the app called? | `PronunciationDict` is the working name for the target and module. No home-screen display name is set. |
| How are milestones and specs defined? | The build steps (section 12) are the raw material. Which steps become milestones, and what a spec must contain, is undecided. Blocks the first spec. |
| Is secondary stress shown in respellings? | Section 8 capitalizes the primary stress only. Blocks the respelling converter in build step 2. |
| Where is the server hosted, and in what language is it written? | Section 7 says only "a small server". Blocks build step 9. |
| Where does pre-generation fit in the build order? | Section 7 describes running Haiku through the Batch API for known gaps (town names, long-tail surnames). No build step schedules it. |
| Does version 1 include audio? | Build step 10 lists it as optional. iOS's speech engine accepts IPA, but the feature has broken between OS versions. |
| What license does this repository's own code use? | Section 2 says free and open source wherever possible. No license file exists. |

## Technical choices, made when the step is built

| Question | Context |
|---|---|
| Is the database schema final? | Section 9 marks the tables as proposed. Build step 3. |
| Wikipedia: fetch the template pages through the API, or parse the full dump? | Section 4, source 2. Build step 5. |
| Are the Wikipedia-to-American conversion rules complete? | Section 6 marks them as a draft. Build step 5. |
| Original-language pronunciations: other-language Wiktionary editions, or WikiPron's per-language tables? | Section 4, source 7. Build step 5. |
| Which parsing packages may `PronouncePipeline` depend on? | GovTrack is YAML; Say How? and VOA are web pages. `PronounceKit` stays dependency-free either way. Build step 5. |

## Settled by the evaluation (section 11)

| Question | Current default |
|---|---|
| Does Wiktionary or CMUdict rank higher in the merge? | Wiktionary, provisionally (section 4). |
| What are the confidence values? | The proposed scale in section 4. |
| Which offline answer is shown first? | The small pronunciation model (section 7). |
| Is `swift-bart-g2p` accurate enough? | If not, DeepPhonemizer is the second candidate (section 7). |
| Does Haiku win on names and slang, and is the small model steadier on ordinary but unfamiliar words? | Expected, untested (section 11). |
| How good are Apple's built-in LLM and its Private Cloud Compute model at pronunciation? | Untested. A good Private Cloud Compute result could replace or back up Haiku (section 7). |

## Facts to check

| Question | Why it matters |
|---|---|
| What is GovTrack's license? | Not stated. Source 3 cannot be bundled until it is confirmed (sections 4 and 10). |
| Is Say How? in the public domain? | Likely, but unconfirmed. Source 4 cannot be bundled until it is confirmed (sections 4 and 10). |
| Does `swift-bart-g2p` build and run on iOS? | Its package file declares macOS only (section 7). Blocks build step 8. |
| What are the device requirements and limits of Private Cloud Compute? | Unverified (section 7). |
| How much English do Wikidata lexemes cover? | Unverified. Decides whether to add them as a source (section 4). |
