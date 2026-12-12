# Open questions

Decisions not yet made and facts not yet checked. The spec (`docs/spec/`)
holds what is decided. Each question has an ID that is never reused.
When one is answered, the answer becomes a decision in
`docs/spec/01-requirements.md` or a value in `docs/spec/00-parameters.md`,
and the question is deleted from this file.

Tasks that need no decision are in `TODO.md`. IDs such as `REQ-FB-2`
refer to the spec.

## Yours to decide

| ID | Question | Needed by |
|---|---|---|
| O-1 | What is the app called? `PronunciationDict` is the working name for the target and module. No home-screen name is set. | App Store submission |
| O-2 | Which milestones exist, and in what order? The process is agreed (`CLAUDE.md`, "How we work") and the spec is written. The milestone plan, `PLAN.md`, is not written yet, by instruction (December 12, 2026). | The first milestone |
| O-3 | Is your approval always required between planning a milestone and implementing it? Assumed yes, as in the LEGO project. | The milestone protocol |
| O-4 | Does the LEGO project's power gate carry over? It checks the battery and keeps the Mac awake with Amphetamine before long work. | The milestone protocol |
| O-5 | Which word frequency list gives words their popularity (P-SRCH-7)? Its license must fit CC BY-SA 4.0. | The popularity importer |
| O-6 | Where is the repository hosted, and when does it become public? The dictionary must be publicly available (REQ-LIC-3), and the host's Git LFS limits apply (O-11). | The first dictionary commit |
| O-7 | Where are the raw source snapshots of each released dictionary kept (REQ-SRC-2)? | The first release |
| O-8 | Which contact address goes in the pipeline's User-Agent for Wikipedia (REQ-SRC-4)? | The Wikipedia importer |

## Facts to check

| ID | Question | Needed by |
|---|---|---|
| O-9 | Does swift-bart-g2p build and run on iOS 18? Its package file declares macOS only, though nothing in its code is specific to macOS (REQ-FB-2). | The small model |
| O-10 | Will Apple grant the Private Cloud Compute entitlement to this app, and what are its daily limits per user (REQ-FB-4)? | Apple's cloud model |
| O-11 | What are the host's Git LFS storage and bandwidth limits for a file of up to 150 MB per data release (D-30)? | The first dictionary commit |
| O-12 | Do the Claude subscription's terms allow publishing bulk-generated answers in a CC BY-SA dictionary (D-35)? | The first bulk run |
| O-13 | Can a command-line tool on the Mac call Apple's on-phone model, and can the cloud model be run outside the app (REQ-EVAL-4)? | The evaluation |
| O-14 | What is the 8-bit encoding of Moby's `mpron.txt`? Mac Roman is likely. | The Moby importer |

## Settled by the evaluation

The evaluation (REQ-EVAL-5) settles these. Their current defaults are in
`docs/spec/00-parameters.md`.

| Question | Current default |
|---|---|
| Does Wiktionary or CMUdict rank higher in the merge? | Wiktionary (P-SRC) |
| What are the confidence values? | P-CONF |
| Which on-phone answer is shown first, and is each Apple model good enough to switch on? | The small model first; Apple's models off until they pass (P-FB-3, P-FB-4) |
| Is swift-bart-g2p accurate enough? | If not, DeepPhonemizer is the second candidate |
| How accurate is the bulk generator? | Unmeasured. The owner sees the figure before a bulk run (REQ-GEN-9) |
