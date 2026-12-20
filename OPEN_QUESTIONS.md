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
| O-245 | How the history is rewritten for D-355, which removes the Xcode user file of the first commit (`9868997`, a folder named after the Mac's account, removed from the tree in `97cf5cc`). Which tool: git's own `filter-branch`, which needs nothing installed and which git calls deprecated, or `git-filter-repo`, which git recommends, installed with Homebrew (a Python tool; D-5's "no Python" covers the app and the pipeline). And whether the same pass also drops O-246's lines. Either way a backup comes first (a bundle of every branch, and the dictionary's Git LFS objects), the old local branches `project-setup` and `r2-fixes` are deleted after it, and the 8 commit IDs cited in `docs/reviews/R1.md` to `R4.md` are updated. Found in M22's planning. | M22 |
| O-246 | Whether the history rewrite also drops the line `Claude-Session: https://claude.ai/code/session_…` that ends 760 of the 772 commit messages. Each links to the Claude Code session that made the commit; the links open only for the owner, signed in, but become public with the history. The rewrite changes every commit ID anyway, so dropping them costs nothing more; new commits would leave the line out only with a rule in `CLAUDE.md`. The `Co-Authored-By` lines stay either way. Found in M22's planning. | M22 |
| O-247 | How people reach the owner. App Store Connect needs a support address, and Apple's review rule 1.5 asks that it give "an easy way to contact you"; a privacy policy (`PRIVACY.md`, REQ-PRIV-4) usually names a contact too. The spec names none. Choices: the public repository's issues, an email address made for the app, or the owner's own address. Found in M22's planning. | M22 |
| O-248 | The App Store price and where the app is offered. The spec says nothing of either. China mainland needs a government filing number (ICP), and offering the app in the EU makes App Store Connect ask whether the owner is a "trader" under the Digital Services Act (a trader's address, phone, and email are shown there). Found in M22's planning. | M22 |
| O-249 | Who makes the App Store screenshots. App Store Connect needs some for a 6.9-inch iPhone (1320 × 2868 pixels) and, since the app runs on iPad, for a 13-inch iPad (2064 × 2752). The agent can take them in the Simulator only if the owner allows screen recording for the app this session runs in (R4 could not drive the Simulator without it, D-350); otherwise the owner takes them. Found in M22's planning. | M22 |

## Facts to check

| ID | Question | Needed by |
|---|---|---|
| O-22 | Will an iPhone XR, XS, or XS Max be at hand for M22? They are the slowest supported iPhones (A12 chip), the oldest that run iOS 18, and P-DEV-3 is measured on one before the release. None was at hand in M13, which recorded the Mac's figures only (D-240, R3-17). | M22 |

## Gaps in the spec

Each was found in planning or in a review, as its row says, and has a
suggested answer; none is settled.

| ID | Gap | Suggested answer | Needed by |
|---|---|---|---|
| O-244 | How P-DEV-3 (suggestions, p95 within 50 ms on the slowest supported iPhone) and P-DEV-4 (an exact lookup on screen within 100 ms) are timed on a phone before the release (REQ-DEV-9). The Debug line of REQ-UI-24 shows one suggestion search at a time, in a Debug build the compiler does not optimize, and nothing times a lookup until its cards are on screen (R1-29). On the Mac (an M4 Pro), suggestions take p95 11.95 ms on the full dictionary (R4); an A12 is about 3 to 3.5 times slower, so about 40 ms against 50. R4 also found the first voice lookup takes 90 ms on the Mac, on the main actor, inside the first card. Found in M22's planning. | A Debug-only "Timing check" row in Settings, beside "Run evaluation" (D-294) and "Speech check" (REQ-UI-31): it runs the Mac benchmark's searches and a set of exact lookups on the phone and shows the figures, to share; the Debug line also shows the last lookup's time until its first card is on screen. It is measured in a Debug build compiled with optimization, so the times match a Release build. | M22 |
| O-250 | Which raw inputs the owner keeps for the release. REQ-SRC-2 keeps the snapshot of "a web source" in iCloud Drive (D-66), and the folder holds Say How?, VOA, Wikipedia, and Wiktionary. Four more inputs are pinned only by their SHA-256 at addresses whose files can be replaced: the two 2020 Census name workbooks (census.gov replaced the last-name one once, "file updated 2026-05-14"), the Census place list, and Moby's text on Project Gutenberg. If one changes, `fetch` refuses it, and version 1's dictionary cannot be built again. The files pinned by a GitHub commit (Misaki, AmEPD, CMUdict, wordfreq) stay where they are. Found in M22's planning. | Keep those four too, about 26 MB, as compressed archives in the same folder, and reword REQ-SRC-2 to cover every input not pinned by a git commit. | M22 |
