# PLAN — version 1 milestones

Status: **approved** on December 12, 2026 (D-46). This plan orders the
work and holds the protocol for doing it. It overrides nothing: what
version 1 is lives in `docs/spec/`, and where the two differ, the spec
is right.

## 1. How this plan works

- **One milestone at a time, in the order of §5,** each in its own
  session. A milestone is done when the gate passes (§3) and it is
  committed. The next one does not start before that.
- **Two kinds of milestone.** A build milestone (`M0` to `M35`) adds one
  increment and its tests. A review milestone (`R1` to `R8`) adds no
  feature: it reviews the whole codebase (§4).
- **The order** (D-46). The core logic, the dictionary file, and a first
  dictionary from the four simple sources come first, then a first app
  on that dictionary. The remaining sources follow, so that search and
  the models are built and timed against the full dictionary. Then come
  the evaluation, bulk AI answers, and the release. After the release,
  M23 adds answers from a service the user holds a key for (D-71). M32
  to M34, their review R8, and then M35, the large run of M34's names
  (D-500), go on while M22 waits for Apple and the owner (D-478).
- **Milestone IDs are the "Needed by" values** in `OPEN_QUESTIONS.md`.
- **Progress is tracked with checkboxes.** §5 has one box for each
  milestone: add "— in progress" when it starts; tick it and add
  "— <date>, commit "<subject>"" when it is committed. In §6, a scope box is
  ticked when that item is built and tested, and an exit box when that
  finishing step is complete. No box is ticked in advance.
- **Changing the plan.** The owner decides, and the change gets a line
  in the change log at the end. If planning shows that a milestone is
  too large for one session, say so and propose a split.
- **The plan never changes the spec.** If a milestone cannot be built as
  the spec says, that is an open question (§2.2), not a plan edit.

## 2. The protocol

### 2.0 The flow

| Step | Who | How | Effort |
|---|---|---|---|
| 1. Plan | Agent | `/prep <ID>`: §2.1 | `max` |
| 2. Approve | Owner | Answers the questions and confirms the setup. Skipped when planning found neither (D-43) | |
| 3. Implement | Agent | `/go <ID>`: §2.2; for a review, §4 | `medium`; `max` for a review |
| 4. Finish | Agent | §2.3: checks, boxes, documents, commit | |
| 5. Report | Agent | The report of §2.3, with a notification | |

The commands are skills in `.claude/skills/` (D-45), and each sets its
own effort (D-47). A skill's effort is fixed, so a review runs through
`/go-review`, which is `go` at `max`. Each command checks the item it is
given: `/go` with a review, or `/go-review` with a build milestone,
stops without starting and says which command to type (D-104). The
effort lasts for the current turn: an answer given through a question
keeps it, and a typed reply ends it. After a typed reply, `/go <ID>`
(or `/go-review <ID>`) picks the work up again at the item's effort.

Each skill also names its model, the latest Opus, by its full ID, when
the owner types it. In auto mode, and when one skill begins another,
Claude Code can keep the session's model instead, so the session itself
should run on the latest Opus or Fable. An agent that starts work on an
older one says so in its first line.

- **Power gate first** (D-42). `/prep` and `/go` start with
  `.claude/scripts/power-gate.sh`. Under 25% battery and not charging,
  the step does not start: it sends a notification and ends the turn.
  Otherwise an Amphetamine session keeps the Mac awake. The gate starts
  one only if none is active, and `--release` at the end of the work
  ends only a session the gate started. AC power counts as charging.
- **Questions use `AskUserQuestion`,** never plain text, and each one
  stands on its own (D-105). The owner may read it on a phone, away
  from the work, without the spec or the code open, so never assume
  they remember the codebase, the spec, or the conversation so far.
  Each question:
  - says in plain words what the thing is, what it is for in the app
    or the pipeline, and why it needs deciding now;
  - gives the technical facts the choice turns on: the file, format,
    tool, package, or numbers involved, with a concrete example (a real
    word or row, and what each option would do to it);
  - explains every ID it cites (`O-n`, `D-n`, `REQ-…`, `P-…`, `A-n`) in
    a few words, such as "D-47 (the commands' effort levels)". An ID is
    never the only explanation;
  - offers real choices, each saying what happens and what it costs or
    risks, the recommended one first and marked "(Recommended)".

  Before a batch of questions, the conversation gives its background in
  a short paragraph. The tool takes four questions a call, so a larger
  set goes in several calls. Each question names its ID (`O-n`, or a
  finding).
- **The tech stack is always the owner's choice.** A package, a tool, a
  version, or a source that the owner never confirmed is not settled,
  whatever a row in a plan or the spec says (REQ-LIC-5). The spec marks
  its own unconfirmed defaults as assumptions (`A-n`).
- **Notify with `PushNotification`** (D-44) right before the first
  question of each pause and right before the final report: under 200
  characters, leading with what is needed or what happened. Send it
  even if the owner seems to be present; the tool itself skips it when
  they are at the terminal.
- **Write notes to disk as the work goes,** because a long read can
  fill the context window. Planning appends to
  `docs/prep/<ID>-notes.md` after each spec section or code area, and a
  review adds to `docs/reviews/R<n>.md` as it goes (§4.2). `docs/prep/`
  is ignored by git and deleted after the item's commit.
- **Compaction.** `docs/prep/<ID>.md` holds the final planning output
  and every decision word for word. A hook
  (`.claude/hooks/reinject-prep.sh`) puts that file back after any
  compaction. When planning paused for decisions, the owner may choose
  **Compact first** before the work begins.
- **Subagents.** The latest Opus at medium effort for clearly specified
  work, a higher effort where planning is needed, and Fable for the
  hardest problems.
- **The latest models** (checked in Anthropic's documentation on
  December 22, 2026): Claude Opus 5.6, `claude-opus-5-6`, and Claude
  Fable 5.2, `claude-fable-5-2`. When a newer one comes out, this line,
  the `model` line of the four skills, and that of the agents in
  `.claude/agents/`, with the constant their log records (P-GEN-1), change
  together.

### 2.1 Planning a milestone

1. Read `docs/mistakes.md` (D-493), this plan's entry, every spec
   section it cites, and `00` for every `P-` value those sections use.
2. Collect what needs a decision:
   - entries in `OPEN_QUESTIONS.md` needed by this milestone, or by an
     earlier one and still open;
   - assumptions (`A-n`) this milestone builds on, named so that the
     owner can overturn one before code depends on it;
   - every package, tool, version pin, or source this milestone adds;
   - every gap, contradiction, or ambiguity found while reading. Add it
     to `OPEN_QUESTIONS.md` first, with the next free `O-n`.
3. List the setup: anything the owner must do or provide before work
   starts (an account, a device, an install, a request to Apple), with
   who does each step and what it costs, and anything the agent will do
   outside the repository on the owner's behalf (a large download, a
   crawl). Nothing on the list starts without the owner's confirmation.
   A milestone with no setup says so.
4. Ask the questions of step 2 together, each with a recommended
   option, and have the setup list confirmed, all by the rules of §2.0.
   Show the setup list in text first.
5. Record each answer: a dated `D` row in `01` §2, the rule or value it
   changes updated where it lives, a line in the change log of
   `docs/spec/README.md`, and the entry deleted from
   `OPEN_QUESTIONS.md`.
6. If steps 2 and 3 found nothing, implementation starts on its own
   (D-43). Work that a still-open question blocks is not started. Work
   it does not block may go ahead, and the report says what is waiting.

### 2.2 During a milestone

- Cite requirement IDs (`REQ-…`, `D-…`, `P-…`) in a code comment where
  a rule is enforced, in test names, and in the commit message.
- A value from `00` goes into the package's constants file in the
  milestone that first uses it, cited by ID (REQ-ARCH-6). No inline
  literals. A version pinned here is written into `00` §1 in the same
  change.
- If the spec is wrong, silent, or contradicts itself: stop, add an
  `O-n` entry, and ask by the rules of §2.0. Do not fill the gap from
  general practice or from the design notes.
- Keep `CLAUDE.md` ("Commands", "Architecture", "Current state")
  current as things are created.
- When you find that you made a mistake, add it to `docs/mistakes.md`
  at once, before carrying on: what happened, why, and what to do
  instead (D-493). If it is there already, make its rule stronger.

### 2.3 Finishing a milestone

1. **Targeted checks first.** Format and lint the changed files, run
   the tests of what changed (`swift test --package-path … --filter
   …`), and run SwiftLint's analyzer rules on each package that changed
   (`make analyze-<Package>`, and `make analyze-app` for the app), which
   find what the lint does not, such as an unused import. Fix until they
   pass.
2. **Then the full gate:** `make check` (§3), with its output shown.
   All of it must pass. If it fails, fix the failure, re-run that piece
   alone until it passes, then run the full gate again.
3. Tick this plan's boxes (§6 scope and exit, §5). Update `CLAUDE.md`,
   `README.md`, `OPEN_QUESTIONS.md`, and `TODO.md`.
4. **Commit only when the gate is green,** on `main` (D-48). The
   message is `M<n>: <title>`, its body lists the requirement IDs
   covered, and it ends with the attribution trailer. A milestone that
   rebuilt the dictionary commits it too (D-122). A chunk of AI answers
   is committed once `check-generated` accepts it and the tests of
   `data/generated/` pass, without the full gate (D-322), and chunks of the
   category pass and the review once the tests of their files pass (D-469).
   **Never push** until the owner confirms. If the gate cannot be made
   green, do not commit: report what fails.
5. **Report** to the owner, with the notification of §2.0, in this
   order:
   1. **Done:** what was built, the requirement IDs covered, the
      gate's output (test counts, coverage for each package, lint), and
      the entries added to `docs/mistakes.md`.
   2. **Open questions:** every entry added or changed in this
      milestone, and anything still open that blocks the next one.
   3. **Manual verification:** exact steps the owner can follow
      (commands, what to tap, what to look for).
   4. **Next milestone:** its goal and scope in a few lines, the
      decisions it will ask for, and any setup with a lead time.

## 3. The quality gate

`make check` is the only definition of "green" (REQ-DEV-1). The rules
are in `02` §4; this section says what the gate runs. M0 builds it, and
it grows as packages are added. Until M0 is committed there is no gate:
M0's own exit is its first green run.

| Check | Rule |
|---|---|
| Versions | Xcode, SwiftLint, and the `swift` on the path are the versions `00` names, checked before anything else runs (REQ-DEV-10, D-58, D-283) |
| Format | swift-format, checking only, at P-DEV-7 (REQ-DEV-3, D-37) |
| Lint | SwiftLint with no warning left. Every rule is on that contradicts nothing (D-53). Its analyzer rules run on a full rebuild of every package and of the app, in lanes of their own (D-63). An exception is one line with its reason; nothing is switched off wholesale (REQ-DEV-3) |
| Doc comments | Every declaration outside a function body, private ones and test helpers included: a summary, each parameter, the return value, each thrown error. A test named for a requirement ID is exempt (REQ-DEV-4, D-38, D-52, D-55) |
| Compile | Swift 6 language mode, and warnings are errors, in every target (REQ-ARCH-5, REQ-DEV-7) |
| Package tests | Swift Testing, in parallel. Each package's tests cover at least P-DEV-1 of its lines (REQ-DEV-5, REQ-DEV-6) |
| App | The app builds, in Debug and Release. The gate runs no UI tests and needs no simulator (REQ-DEV-2, D-56, D-276) |
| Data | The fixture dictionary matches its records. Once a dictionary is committed, it is a real database of the supported schema version, carries the manifest's data version and source rows, has every override line first in its entry and no drop-list pronunciation, and the data version moved when a pinned input or the dictionary itself changed (REQ-DEV-8, D-212, D-228, D-282) |

The checks run in parallel lanes (REQ-DEV-2). The speed and size
budgets (P-DEV-3 to -6) are not part of the gate: they are measured on
the full dictionary in M12, M13, and M22 (REQ-DEV-9).

### 3.1 What good tests mean here

- **One test for each requirement where possible, named for its ID**
  (REQ-DEV-5): a name in backticks that starts with the ID, such as
  `` `REQ-KEY-1 the search key ignores case` `` (D-52).
- **The flows of `06` §8 are tested below the screen** (D-59): a test
  of the logic behind the screen, on the Mac, against the fixture
  dictionary and stub engines. The screen itself is checked by hand.
- **The spec's tables are tests.** Every row of `03` §7, of table 2.1,
  and of each conversion table is a required test.
- **Deterministic:** no network, no real clock, no waiting, no
  dependence on test order, and stub engines in place of models.
- **Edges, not only the expected path:** each limit at, below, and
  above its boundary; each input that must be rejected, rejected for
  the stated reason.
- **Real data in small pieces.** An importer is tested on a fixture cut
  from its real file, a few lines for each row form, never on the
  download itself.
- **Invariant tests that grow with the code:** `PronounceKit` imports
  only Foundation; dependencies point only as `02` §1 shows; the app
  has no networking code; the same inputs build the same dictionary
  bytes; nothing stores a respelling.
- **A regression test for every bug fixed,** named for the bug and the
  requirement it broke.

## 4. Review milestones (`R1` to `R8`)

A review adds no feature. It covers the **whole** codebase, not the
last diff: every package, the app, the `Makefile` and scripts, the data
files in git, and the documents.

### 4.1 Checklist

1. **Drift from the spec.** Every requirement claimed done is enforced
   and tested; IDs are cited correctly; values come only from the
   constants files.
2. **One implementation.** No folding, IPA, conversion, syllable,
   respelling, or matching code outside `PronounceKit`; no SQL outside
   `PronounceStore`; no engine outside `PronounceFallback`; no lookup
   or screen logic outside `PronounceFlow` (D-124); dependencies point
   only as `02` §1 shows (REQ-ARCH-2, REQ-ARCH-3).
3. **The data rules.** Only IPA is stored (REQ-ENT-8). Every `en-US`
   pronunciation is valid. An importer rejects rather than guesses
   (REQ-IMP-2). The merge discards nothing (D-7). The build is
   deterministic (REQ-DB-7).
4. **Privacy and security.** No network request of the app's own
   (REQ-PRIV-3); no query text in logs (REQ-PRIV-6); no secret in the
   repository (REQ-SEC-1); pinned versions (REQ-SEC-2); values bound in
   SQL, and source and model text shown only as plain text (REQ-SEC-4);
   downloads checked against the manifest (REQ-SEC-5).
5. **Bugs.** Error paths, edge cases, concurrency (isolation, work off
   the main actor, cancellation, late answers), and newer APIs behind
   an availability check with a working path on iOS 18 (REQ-ARCH-7).
6. **Inconsistency and style.** Naming, duplicated logic, dead code,
   and doc comments that no longer match the code.
7. **Weak tests.** Assertions that prove little, missing edges, flaky
   patterns, and uncovered lines in the coverage reports.
8. **Licensing.** `09` §2, row by row, for everything added so far.
9. **Documents.** `CLAUDE.md`, `README.md`, this plan,
   `OPEN_QUESTIONS.md`, and `TODO.md` match the code.

### 4.2 Report first, then fixes

1. **Report first.** Write `docs/reviews/R<n>.md` as the review goes,
   adding each finding once it is confirmed. A finding has an ID
   (`R<n>-<k>`), its location (file and line), the spec ID involved, a
   severity (high, medium, or low), a size, and:
   - **Actual:** what the code does.
   - **Expected:** what it should do.
   - **Shown by:** the test, command, or reading that showed it.

   The sizes are **small** (a local defect with an obvious fix that
   changes no design, schema, record format, or reading of the spec)
   and **large** (anything else). A problem in the spec also goes into
   `OPEN_QUESTIONS.md`.
2. **The owner approves before anything is fixed.** Present the report,
   then ask by the rules of §2.0: whether to go ahead on the small
   findings, with any to reject, and each large finding on its own.
3. **Every fix gets a regression test,** unless it changes only
   documents, comments, or names.
4. Then the normal finish (§2.3): the gate green, each finding's
   outcome recorded in the report, and the commit `R<n>: review fixes`.

## 5. Milestones at a glance

- [x] **M0** Repository, tooling, and the gate — 2026-12-12, commit "M0: Repository, tooling, and the gate"
- [x] **M1** Early checks, and what cannot wait — 2026-12-12, commit "M1: Early checks, and what cannot wait"
- [x] **M2** PronounceKit: folding, the IPA form, syllables, respelling — 2026-12-12, commit "M2: PronounceKit: folding, the IPA form, syllables, respelling"
- [x] **M3** PronounceKit: notation readers, entries, records — 2026-12-12, commit "M3: PronounceKit: notation readers, entries, records"
- [x] **M4** PronounceStore: the dictionary file — 2026-12-13, commit "M4: PronounceStore: the dictionary file"
- [x] **M5** Pipeline: the tool, the manifest, and the first importers — 2026-12-13, commit "M5: Pipeline: the tool, the manifest, and the first importers"
- [x] **M6** Pipeline: the merge and the keys — 2026-12-13, commit "M6: Pipeline: the merge and the keys"
- [x] **M7** Pipeline: build, report, fixture, and the first dictionary — 2026-12-13, commit "M7: Pipeline: build, report, fixture, and the first dictionary"
- [x] **M8** App: search and results — 2026-12-13, commit "M8: App: search and results"
- [x] **R1** Review: from sources to screen (M0–M8) *(review)* — 2026-12-15, commit "R1: review fixes"
- [x] **M9** Wiktionary — 2026-12-15, commit "M9: Wiktionary"
- [x] **M10** Wikipedia — 2026-12-15, commit "M10: Wikipedia"
- [x] **M11** Say How?, VOA, and Moby — 2026-12-15, commit "M11: Say How?, VOA, and Moby"
- [x] **M12** The override list and the full dictionary — 2026-12-16, commit "M12: The override list and the full dictionary"
- [x] **R2** Review: the pipeline and the data (M9–M12) *(review)* — 2026-12-16, commit "R2: review fixes"
- [x] **M13** Suggestions while typing — 2026-12-18, commit "M13: Suggestions while typing"
- [x] **M14** The rest of the lookup: full-text, word forms, typo correction — 2026-12-18, commit "M14: The rest of the lookup: full-text, word forms, typo correction"
- [x] **M15** Recent searches, favorites, settings, and credits — 2026-12-18, commit "M15: Recent searches, favorites, settings, and credits"
- [x] **M16** The small model and saved answers — 2026-12-18, commit "M16: The small model and saved answers"
- [x] **M17** Apple's on-phone model — 2026-12-18, commit "M17: Apple's on-phone model"
- [x] **R3** Review: the app (M13–M17) *(review)* — 2026-12-18, commit "R3: review fixes"
- [x] **M18** The evaluation set and the scoring tool — 2026-12-18, commit "M18: The evaluation set and the scoring tool"
- [x] **M19** The evaluation, and what it settles — 2026-12-19, commit "M19: The evaluation, and what it settles"
- [x] **M24** A trial of DeepPhonemizer (D-304), ended without a build (D-311) — 2026-12-19, commit "M24: A trial of DeepPhonemizer"
- [x] **M20** Bulk AI answers — 2026-12-19, commit "M20: Bulk AI answers (the tools)", then one commit for each chunk and "M20: Bulk AI answers (the first five chunks)"
- [x] **M21** Accessibility, iPad, and the icon — 2026-12-19, commit "M21: Accessibility, iPad, and the icon"
- [x] **M25** Speech, with the IPA in Apple's style (D-333) — 2026-12-19, commit "M25: Speech, with the IPA in Apple's style"
- [x] **R4** Final review *(review)* — 2026-12-19, commit "R4: review fixes"
- [x] **M26** One card for each sound, and search that does not read the kind — 2026-12-21, commit "M26 to M29: one card for each sound, categories, and fictional names"
- [x] **M27** Faster suggestions — 2026-12-21, in the same commit
- [x] **M28** Categories — 2026-12-21, in the same commit
- [x] **M29** Fictional names — 2026-12-21, in the same commit
- [x] **R6** Review: cards, categories, and fictional names (M26–M29) *(review)* — 2026-12-22, commit "R6: review fixes"
- [x] **M30** Clear cards: which meaning a sound belongs to — 2026-12-22, commit "M30: clear cards"
- [x] **M31** The full AI review — 2026-12-23, commit "M31: the last descriptions searched, times on the iPhone"
- [x] **R7** Review: the cards and the AI review (M30, M31) *(review)* — 2026-12-23, commit "R7: review fixes"
- [ ] **M22** Release — in progress; build 12 is uploaded and the dictionary is in release `v1.0` (2026-12-23); next are the TestFlight check of build 12, new screenshots and a screen recording, the reply to App Review, and the submission, which wait for the owner (`docs/release.md`)
- [x] **M32** Names from around the world — 2026-12-24, commit "M32: names from around the world"
- [x] **M33** Chinese names, full names, and corrections — 2026-12-25, commit "M33: Chinese names, full names, and corrections"
- [x] **M34** Every missing name: the code and a pilot — 2026-12-26, last code commit `017ae71b`
- [x] **R8** Review: names from around the world, full names, and every missing name (M32 to M34) *(review)* — 2026-12-29, commit "R8: review fixes"
- [x] **M35** Every missing name: the run — 2026-12-30, last code commit `5a950f90`
- [ ] **M23** Bring your own key for AI answers (after version 1)
- [ ] **R5** Review: bring your own key (M23) *(review)*

## 6. Milestones in detail

Every build milestone ends with its **Exit** boxes, the finishing steps
of §2.3. A **Decisions** line names what is known today; planning
(§2.1) may find more. "On the phone" in a manual check means the
owner's iPhone, or a simulator if they prefer.

### M0 — Repository, tooling, and the gate

**Goal:** an almost empty codebase with every rule enforced, so that
each later line meets the rules from the start.

**Spec:** `02` §1 (the row `PronounceGate`), §2 (REQ-ARCH-1, -3, -5),
§3, §4 (REQ-DEV-1 to -7, -10); REQ-LIC-1, -5; REQ-SEC-2; `09` §2;
P-VER-5, -9, -11, -12; P-DEV-1, -7; D-23, D-30, D-37, D-38, D-41, D-48,
D-51 to D-63.

- [x] `main` fast-forwarded to `project-setup`; milestones commit on
  `main` from here on (D-48).
- [x] `LICENSE`: MIT, with the copyright line of D-61 (D-41,
  REQ-LIC-1).
- [x] The app target in the Swift 6 language mode, keeping main-actor
  isolation (D-23, REQ-ARCH-5). Warnings are errors in every target
  (REQ-DEV-7). The template's placeholder code brought under the rules.
- [x] swift-format and SwiftLint configured so that they agree
  (REQ-DEV-3, D-37): every rule on that contradicts nothing, and each
  rule left off listed with its reason (D-53); 4 spaces and 100 columns
  (P-DEV-7). SwiftLint's version written into `00` (P-VER-9).
- [x] The `PronounceGate` package and its tool `pronounce-gate` (D-57):
  swift-syntax pinned, with the resolved-versions file in git and its
  license text in `licenses/` (P-VER-11, REQ-SEC-2, REQ-LIC-5, D-62).
- [x] Doc comments enforced on every declaration outside a function
  body (REQ-DEV-4, D-38, D-55): the linters' rules, plus
  `pronounce-gate`'s checker, built on swift-syntax (D-51), for what
  they cannot see, including the exemption for a test named for a
  requirement ID (D-52).
- [x] `Makefile`: `make check` checks the tools' versions (D-58), then
  runs the lanes of §3 at once and fails if one fails, with each lane's
  output kept whole and timed; one target for each lane, and `make fmt`
  (REQ-DEV-1, -2, D-60).
- [x] The coverage floor: each package's line coverage, over its own
  sources, at least P-DEV-1 (REQ-DEV-6).
- [x] The app lane: the app builds for the simulator SDK, with no
  simulator running and no UI test target (REQ-DEV-2, D-56).
- [x] The analyzer lanes: every package and the app rebuilt from
  nothing, then SwiftLint's analyzer rules on the build logs (D-63).
- [x] The dependency rules as a test: `PronounceKit` has no
  dependencies and imports only Foundation; neither `PronouncePipeline`
  nor `PronounceGate` is in the Xcode project (REQ-ARCH-1, -3).
- [x] `.gitattributes`: `App/Resources/dictionary.sqlite` goes through
  Git LFS (D-30).
- [x] `CLAUDE.md`, `README.md`, and `.claude/rules/swift.md` brought up
  to date.

**Tests:** the doc-comment checker's own tests (no comment; a missing
parameter, return value, or thrown error; a requirement-named test
exempt; a declaration inside a function body left alone); the coverage
check's own tests; each lane shown to fail on a planted fault (a badly
formatted file, a lint error, a missing doc comment, a warning, a
failing test, coverage under the floor, an unused import), and the
version check shown to stop on a wrong version: `make check-faults`.

**Decisions:** settled in planning on December 12, 2026: D-51 to D-62.
Asked while building: D-63.

**Setup:** none for the owner. Xcode 27.2, SwiftLint 0.65.1, and Git
LFS are installed (checked December 12, 2026). The first build
downloads swift-syntax, about 32 MB.

**Manual verification:** `make check` in a fresh clone, in a folder that
is not under `/tmp` or `/var`; `make check-faults`, which plants one
fault for each check and shows its lane failing.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M1 — Early checks, and what cannot wait

**Goal:** prove the platform assumptions before anything is built on
them, and take the one snapshot that time can take away.

**Spec:** `06` §6 (REQ-UI-21, table 6.1); REQ-FB-2, REQ-FB-3;
REQ-EVAL-4; `04` §3; REQ-SRC-2, -4; P-VER-3, -6, -8; D-15, D-64 to
D-70; A-14; O-9, O-13.

- [x] **The audio test** (REQ-UI-21, D-15): a small test screen in
  debug builds speaks 20 chosen words from their IPA with the system's
  US English voice, and the owner judges each by ear on iOS 18.0 and on
  the current iOS. The result is recorded as a decision: audio stays in
  version 1 (REQ-UI-22) or leaves it. *Result: audio leaves version 1
  (D-70); the screen is deleted.*
- [x] **The small model on iOS** (O-9, REQ-FB-2): swift-bart-g2p
  (P-VER-8) built for iOS 18 and run on the iOS 18.0 simulator. Does it
  build, load its weights, and answer, and how long does one word take?
- [x] **Apple's on-phone model from the Mac** (O-13, REQ-EVAL-4,
  REQ-FB-3): can a command-line tool on the Mac call it, with guided
  generation?
- [x] **The dictionary schema on iOS 18.0** (`04` §3): the whole
  schema, the full-text table included, created and queried through
  GRDB on the iOS 18.0 simulator.
- [x] **Snapshots:** a dated copy of the VOA Pronunciation Guide, with
  the detail page of each entry (about 7,000), and of the Say How?
  page, saved under `data/raw/` and copied to where snapshots are kept
  (D-66, REQ-SRC-2). VOA's site may go away. `fetch` does not exist yet,
  so this is a one-off download that names the project in its
  User-Agent (REQ-SRC-4); M11 enters it in the manifest with its
  hashes.
- [x] The results written to `docs/early-checks.md`. Each question
  answered is recorded in the spec and deleted from
  `OPEN_QUESTIONS.md`.

**Tests:** no new suites. The harnesses for the small model, Apple's
model, and the schema are thrown away: no package joins the repository
here. The audio test screen meets the gate, and stays only if audio
does.

**Decisions:** settled in planning on December 12, 2026: D-64 to D-68
(the 20 words, the devices, and when the owner listens; A-14's pass
mark confirmed; O-7, where snapshots are kept; the snapshot now, pages
only; what M1 does if the small model fails on iOS 18). Asked while
building: D-69 (the audio test's words favor names the spelling gets
wrong) and D-70 (audio leaves version 1).

**Setup:** confirmed on December 12, 2026. The owner: the iPhone
connected to the Mac with Developer Mode on, and the listening test,
about 20 to 30 minutes (D-64). The agent: the VOA download, about 7,100
requests at one a second, about 2 hours and 20 MB, and one request for
Say How? (D-67). Nothing to install: both simulator runtimes are
installed, and Apple Intelligence reports available on the Mac (checked
December 12, 2026).

**Manual verification:** the owner's listening test, as exact steps in
the report.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M2 — PronounceKit: folding, the IPA form, syllables, respelling

**Goal:** from an IPA string to PEE-buh-dee: the rules that everything
else stands on.

**Spec:** `03` §1, §2, §4, §5, §6, and the respelling and folding
tables of §7 (REQ-KEY-1 to -5, REQ-IPA-1 to -10, REQ-SYL-1 to -5,
REQ-RSP-1 to -6); REQ-ARCH-1, -6; P-KEY-1 to -3, -5; P-ENT-6; D-6, D-16,
D-17, D-18, D-72 to D-83; A-3, A-4, A-5.

- [x] The search key, the alternate key, the merge key, and tokens
  (REQ-KEY-1 to -5).
- [x] The symbol set and the phoneme reader, with two-letter phonemes
  read greedily (REQ-IPA-1 to -3).
- [x] Syllables (REQ-SYL-1 to -5).
- [x] `normalize` and validity: stress marks at syllable starts, the
  canonical sequences of table 2.1, the dot rule, and the one-syllable
  rule. A string is valid exactly when normalizing it changes nothing
  (REQ-IPA-4 to -8). Local, own, and override pronunciations keep the
  vowel their source gives before ɹ (REQ-IPA-10).
- [x] The check for original-language IPA (REQ-IPA-9).
- [x] The respelling converter (REQ-RSP-1 to -6, tables 5.1 and 5.2).
- [x] `PronounceKit`'s constants file (REQ-ARCH-6).

**Tests:** every row of the respelling and folding tables of `03` §7;
each row of table 2.1, with and without a stress mark that blocks it,
and each merging row left alone in a pronunciation of REQ-IPA-10; every
legal onset, and clusters that are not; each vowel in an open and a
closed syllable; REQ-SYL-4 before h, j, w, and ɹ, and "rr" (D-81);
`normalize` applied twice changes nothing; each kind of invalid string
rejected.

**Decisions:** settled in planning on December 12, 2026: D-72 to D-83
(O-32 to O-40 and O-42 to O-44, gaps found while reading `03`: folding,
`normalize`, syllables, respelling, and original-language IPA; A-3 and
A-5 confirmed; A-4 confirmed except for local, own, and override
pronunciations, after the owner read a note on it). O-41 was found for
M3, O-45 for M10, and O-46 for M14.

**Setup:** none. No package, tool, or source is added.

**Manual verification:** run the suite and read the table of `03` §7
in its output. The owner's own words wait for the app (M8).

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M3 — PronounceKit: notation readers, entries, records

**Goal:** everything an importer or a model needs to hand over a
pronunciation: readers for the first three notations, the entry model,
and the record format.

**Spec:** `03` §3.1 to §3.3 (REQ-CONV-1 to -3) and the conversion table
of §7; `04` §1, §2 (REQ-ENT-1 to -8, REQ-REC-1 to -3); P-ENT-1 to -5;
P-CONV-1; D-84 to D-88; A-1, A-2, A-6.

- [x] The General IPA reader: the accepted variants, optional parts
  with at most P-CONV-1 readings, and the symbol that made it reject a
  string, which `05` §6 counts (REQ-CONV-1).
- [x] The Misaki reader (REQ-CONV-2) and the ARPAbet reader with AX and
  AXR (REQ-CONV-3). A reader never guesses.
- [x] The entry model: entries, kinds, contexts, and pronunciations
  with language, label, note, tags, sources, confidence, and `reviewed`
  (REQ-ENT-1 to -7). Nothing holds a respelling (REQ-ENT-8).
- [x] The record format: one JSON object on each line, read and
  written in the layout of REQ-REC-2. A record that breaks a rule of
  §1 or of REQ-REC-3 is rejected with its reason, never repaired
  (REQ-REC-1, REQ-REC-3).

**Tests:** every Misaki, ARPAbet, and General IPA row of `03` §7; each
row of the three reader tables; inputs that must be rejected
(British-only Misaki symbols, an unknown symbol, more optional parts
than P-CONV-1 readings allow); the example record of `04` §2 read and
written back byte for byte (REQ-REC-2); each way a record can break a
rule of §1 or of REQ-REC-3.

**Decisions:** settled in planning on December 12, 2026: D-84 to D-88.
The entry model and the record format live in `PronounceKit`, answering
O-15 (D-84); P-CONV-1 holds the four readings, answering O-41 (D-85);
the writer's layout (D-86, O-47) and the reader's strict checks (D-87,
O-48), both gaps found while reading `04` §2; A-1, A-2, and A-6
confirmed, with A-6 checked in M5 (D-88).

**Setup:** none. No package, tool, or source is added.

**Manual verification:** the suite's output for the conversion table
of `03` §7.

The readers for Wikipedia's code, Moby, and the two respelling keys
(REQ-CONV-4 to -6) are built with their importers, in M10 and M11,
where the saved pages can fix their tables.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M4 — PronounceStore: the dictionary file

**Goal:** the one database file, written the same way every time and
read only through its reads.

**Spec:** `04` §3, §4 (REQ-DB-1 to -7, -10, REQ-READ-1 to -5); REQ-ENT-3
(the references of D-92); REQ-KEY-3, -5 (the folded words of the
full-text table); REQ-ARCH-2, -3, -6; REQ-SEC-2, -3, -4; REQ-LIC-5;
P-VER-7; P-SRCH-7; D-20, D-21, D-89 to D-94.

- [x] The `PronounceStore` package: GRDB on its 7.12 line, with the
  resolved-versions files in git (P-VER-7, D-89, REQ-SEC-2) and its
  license text in `licenses/` (D-62); added to the gate, and linked
  into the app.
- [x] The schema of `04` §3, with `pron_source.ref` (REQ-DB-10, D-92),
  and the `meta` rows (REQ-DB-1, -2).
- [x] The entry model, in `PronounceKit`, carries each source's
  references (REQ-ENT-3, D-92).
- [x] The writer: entries, pronunciations, sources with their
  references, keys, `search_key`, and the full-text rows of folded words
  (REQ-DB-6, D-90), in a fixed order, with no timestamps, vacuumed last:
  the same bytes for the same inputs and the same SQLite (REQ-DB-4 to
  -7, D-94).
- [x] The reader, read-only: entries for a search key, all search keys,
  full-text match in `sort` order (D-91), and sources (REQ-READ-1 to
  -4), with `meta` read once at opening (REQ-READ-5, D-93). A file of
  another schema version, a missing file, or a file that is not a
  database is refused with a clear error (REQ-DB-3, REQ-SEC-3).
- [x] Every value reaches SQL as a bound value, and full-text syntax in
  a query stays data (REQ-SEC-4).

**Tests:** the schema as `04` writes it; each read after a write, in
`sort` and `position` order; full-text matching by word prefix, with
"lod pol", "obrien", and "marthas vin" found (D-90); references written
and read back, with two articles behind one pronunciation (D-92); the
data version kept at opening (REQ-READ-5); the same input written
twice, and in another order, gives the same bytes; each refusal; a
write through the reader fails; quotes, SQL, and full-text syntax
inside a spelling stay data.

**Decisions:** settled in planning on December 13, 2026: D-89 to D-94.
GRDB on its 7.12 line, the owner choosing a patch range over an exact
pin (D-89); the full-text table holds folded words, answering O-29
(D-90); full-text matches in `sort` order, answering O-17 (D-91);
`pron_source.ref`, answering O-18 (D-92); `meta` read at opening,
answering O-50 (D-93); the same bytes for the same SQLite version,
answering O-49 (D-94). O-26 waits for M13, at the owner's choice. Found
for later: O-51 for M5, O-52 for M13, O-53 and O-54 for M10.

**Setup:** none. GRDB 7.12.1 is in SwiftPM's cache on this Mac since
M1; a fresh Mac downloads about 230 MB on its first build.

**Manual verification:** open a test-built file with `sqlite3`: its
`.schema`, and one query for each read.

`04` §5, the phone's own data, is built in M15.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M5 — Pipeline: the tool, the manifest, and the first importers

**Goal:** the four simple sources downloaded, checked, and turned into
records.

**Spec:** `05` §1 (`fetch`, `import`), §2 (REQ-SRC-1 to -4), §3
(REQ-IMP-1 to -3; the rows `amepd`, `cmudict`, `misaki_gold`,
`misaki_silver`; REQ-IMP-5's last two sentences, D-99 and D-101);
REQ-PIPE-1, -3, -4; REQ-SEC-5; REQ-LIC-5; P-SRC; P-ENT-3; P-VER-9;
D-26; D-95 to D-103; A-9.

- [x] `pronounce-pipeline` on swift-argument-parser, on its 1.8 line
  with 1.8.2 locked (P-VER-9, D-95), with the commands of `05` §1; a
  command not built yet says so. A failure exits non-zero with a plain
  message (REQ-PIPE-3).
- [x] `data/sources.json` for these sources and the two name lists,
  with its `date` (REQ-SRC-1, D-97).
- [x] `fetch`: downloads into `data/raw/<source>/`, checks each file's
  SHA-256 against the manifest, skips a file that already matches,
  names the tool in its requests, and never runs what it downloads
  (REQ-PIPE-1, REQ-SRC-4, REQ-SEC-5).
- [x] `import <source>`: records in `data/work/<source>.jsonl`, and a
  log of rejected rows with their reasons (REQ-IMP-1 to -3).
  `data/work/` is ignored by git.
- [x] The importers `cmudict`, `amepd`, `misaki_gold`, and
  `misaki_silver`, with their tags, variants, and comments: words in
  small letters from the sources that are not case-aware (D-101);
  AmEPD's tags, name marks, and language marks (D-98 to D-100); Misaki
  gold's names and `DEFAULT` values (D-102, D-103).
- [x] P-ENT-3's five new tags in `PronounceKit` (D-98).
- [x] The 2020 Census's last-name and first-name lists fetched and
  read, with their ranks (A-9, D-96).
- [x] A-6 checked on the real Misaki files (D-88): list the entries
  that have a flap and no t in their spelling. A flap that stands for d
  goes back to the owner before the commit.

**Tests:** each importer on a fixture cut from its real file, with
every row form and a row that must be rejected; each tag of D-98, a
person's-name mark and a place mark (D-99), a row for another variety
of English (D-100), an AmEPD headword lowered (D-101), a key in
capitals and a single letter in gold (D-102), and a tagged value equal
to `DEFAULT` (D-103); each name list on a fixture cut from its
workbook; `fetch` against a stub transport (a match, a mismatch, a
skip). No test uses the network.

**Decisions:** settled in planning on December 13, 2026: D-95 to
D-103. swift-argument-parser on its 1.8 line (D-95); the name lists
from the 2020 Census, answering O-55 (D-96); the manifest's `date`,
answering O-51 (D-97). Found by reading the real files, and answered:
AmEPD's tags (O-57, D-98), name marks (O-58, D-99), and language marks
(O-59, D-100); the kind and spelling of records from sources that are
not case-aware (O-56, D-101); Misaki gold's capitals (O-60, D-102) and
`DEFAULT` values (O-61, D-103). The A-6 check previewed in planning
found no flap without a t in either file.

**Setup:** the downloads, about 27 MB: the four pronunciation files at
their pinned commits, with their license files, and the two Census
workbooks (11 MB and 3 MB).

**Manual verification:** `fetch`, then `import` for each source;
compare the counts with `05` §3 (129,030 entries; 135,166 lines; 90,201
and 93,361 keys); read the reject logs; `import` each name list and
check its count of names.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M6 — Pipeline: the merge and the keys

**Goal:** many records become one set of entries, the same way every
time, with nothing discarded.

**Spec:** `05` §3 (REQ-IMP-5), §4 (REQ-MRG-1 to -9), §5 (REQ-IDX-1 to
-4); REQ-FB-6; P-CONF-1 to -3; P-SRCH-7; P-KEY-4; P-ENT-2, -5; D-7,
D-27, D-32; A-2, A-9, A-16.

- [x] The comparison of REQ-MRG-2, in `PronounceKit` beside the entry
  model (D-84), because the models use it too (REQ-FB-6).
- [x] Words and names, for sources without capitals (REQ-IMP-5).
- [x] The merge: one entry for each merge key, kind, and context; equal
  pronunciations joined, with all their sources and tags; order;
  labels; confidence, with a family counted once; notes;
  original-language pronunciations; spelling and detail; `reviewed`
  (REQ-MRG-1 to -9).
- [x] Keys, popularity, order, and display text (REQ-IDX-1 to -4), with
  the postal abbreviations of P-KEY-4.

**Tests:** each REQ-MRG rule on hand-written records; *lead*, *polish*
and *Polish*, *Koch*; pairs that D-27 makes the same, and pairs it does
not; one family, two families, and two sources of one family; the
result does not depend on the order records arrive in; a US place found
by its name and postal abbreviation; the popularity formula at ranks 1,
10, and 1,000, and past its floor.

**Decisions:** settled in planning on December 13, 2026: D-106 to D-114 (O-62 to O-69, A-9 with O-71 for M9).

**Manual verification:** none beyond the tests. The first build, in
M7, shows the merge on real data.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M7 — Pipeline: build, report, fixture, and the first dictionary

**Goal:** one command turns the sources into `dictionary.sqlite`, and a
first real dictionary is in the app bundle.

**Spec:** `05` §1 (`build`, `fixture`, `report`), §3 (the row
`override`; REQ-IMP-2), §6 (REQ-OUT-1 to -4); `04` §4 (the whole-file
check); REQ-PIPE-2, -3; REQ-DB-7, -8, -9; REQ-DEV-8; REQ-IDX-2;
REQ-SRC-1; REQ-LIC-2, -5; P-DEV-5; P-SRC; P-SRCH-7; D-22, D-30, D-94;
D-115 to D-123.

- [x] `build`: imports every source, merges, writes the file beside its
  target, reopens it and checks it with `PronounceStore`'s whole-file
  check (D-120), then moves it into place. A failed check leaves the old
  file where it was (REQ-OUT-1, REQ-PIPE-3). The same inputs give the
  same bytes (REQ-PIPE-2). The size is checked against P-DEV-5.
- [x] The `override` importer: records as written. An invalid line
  fails the build (REQ-IMP-2). The list itself is filled in M12.
- [x] `report`, and `data/out/report.md`: for each source, rows read,
  records written, and rejections by reason and by symbol; for the
  merge, entries by kind, pronunciations by label and by number of
  families, and the disagreements, as D-118 defines them, with all of
  them in `data/out/disagreements.tsv` (REQ-OUT-2); the coverage table
  for the test lists, measured as D-116 says, with a column for each
  source, each family of two, and all together, beside the design
  notes' figures (REQ-OUT-3).
- [x] The `source` table filled from the manifest: the pronunciation
  sources at their P-SRC ranks, then the lists the merge uses, from
  rank 12 (REQ-OUT-4, D-117).
- [x] The word frequency list, wordfreq's English list (D-115), added
  to the manifest and fetched (REQ-SRC-1), with its license text in
  `licenses/` and its row in `09` §2 (REQ-LIC-5, D-62). Popularity for
  words comes from it (REQ-IDX-2).
- [x] The report's test lists named in the manifest with their hashes
  and fetched (D-116): never in the dictionary or its `source` table.
- [x] `PronounceStore`'s whole-file check (D-120): the build's checks
  of REQ-OUT-1, and the schema and rows of a file, compared with
  another's for REQ-DB-7.
- [x] `fixture`: the fixture records, lists, and manifest in
  `data/fixtures/` (D-119, D-123) become the fixture dictionary,
  committed beside them. The gate checks that it is up to date by its
  schema and rows, not its bytes (REQ-DB-7, REQ-DB-9, REQ-DEV-8, D-94).
- [x] The first dictionary, from the four sources, committed at
  `App/Resources/dictionary.sqlite` through Git LFS. The gate checks
  that the committed file is a real database of the supported version
  (REQ-DEV-8).

**Tests:** two builds give the same bytes; a failed check leaves the
old file and exits non-zero; an invalid override line fails the build;
the report's numbers on a small fixture set, a disagreement and an
agreement as D-118 tells them apart, and a covered place of several
words (D-116); the word list's reader on a fixture cut from its file,
and a key with two words that fold to it taking the better rank
(D-115); the `source` table's rows and ranks (D-117); the whole-file
check finding an entry without a pronunciation, one without a key, and
an invalid American pronunciation; the fixture dictionary read back
through each of the four reads.

**Decisions:** settled in planning on December 13, 2026: D-115 to
D-123. The word frequency list is wordfreq's (O-5, D-115); the coverage
table uses the design notes' own lists, traced in planning (O-19,
D-116); the `source` table credits the lists the merge uses (O-72,
D-117); what a disagreement is (O-73, D-118); what the fixture is built
from (O-74, D-119), with a small manifest of its own (O-76, D-123);
the whole-file check (O-75, D-120); the repository
on GitHub, private until M22, with its Git LFS limits (O-6, O-11,
D-121); a rebuilt dictionary committed by every milestone that rebuilds
it (O-20, D-122).

**Setup:** confirmed on December 13, 2026; nothing for the owner. The
agent fetches about 19 MB: wordfreq's English list (1.5 MB) and the
three test lists (8.6, 7.4, and 1.8 MB), each pinned and checked
against its hash. The first dictionary, about 40 to 60 MB, is committed
locally through Git LFS; nothing is pushed (D-121).

**Manual verification:** `swift run … pronounce-pipeline build`; read
the report, and compare its "Misaki only" and "CMUdict only" columns
with the design notes §5; query the file with `sqlite3` for *Peabody*,
*lead*, and *Koch*.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M8 — App: search and results

**Goal:** type a word on a phone and see how to say it.

**Spec:** `06` §1 to §4 (REQ-UI-1, -2, -4, -5, -8 to -12, -16), §7
(REQ-A11Y-1 to -3), §8 (flow test 1); `07` §1, step 1 (REQ-FLOW-1, -2,
-4, -7, -8); REQ-DB-3; REQ-ARCH-2 to -5; REQ-DEV-6; REQ-PRIV-2, -3, -6;
REQ-SEC-3, -4; P-FB-1; P-DEV-4; P-ENT-1, -2; P-SRC; D-36, D-59, D-124
to D-130; A-18 (confirmed by D-128).

- [x] The package `PronounceFlow` (D-124), on `PronounceKit` and
  `PronounceStore`: its manifest, `Tests/.swiftlint.yml`, a place in
  the `Makefile`'s `PACKAGES` (its test and analyzer lanes), linked
  into the app in the Xcode project, and its dependency rules tested in
  `PronounceGate` (REQ-ARCH-2, -3). It holds the lookup, the screen's
  state, and the cards; the app keeps its views and String Catalog.
- [x] The dictionary opened read-only from the app bundle. A missing
  file, or one too new, gives the dictionary-problem message, with
  search disabled (REQ-DB-3, REQ-UI-16), in the texts of D-130.
- [x] The Search screen: the field (REQ-UI-5) with its placeholder
  (D-130), at most P-FB-1 characters (REQ-FLOW-2), and one content area
  (REQ-UI-2). A lookup starts only on a submit (REQ-FLOW-1). An empty
  field shows the one-line hint (D-130); recent searches join it in
  M15, and suggestions in M13. Until then, editing the field keeps the
  last result until the next submit or until the field is emptied
  (D-128).
- [x] Step 1 of the lookup flow, off the main actor: the entries for
  the query's key, those spelled as typed first, each group in `sort`
  order (REQ-FLOW-4, D-127, REQ-ARCH-5). P-DEV-4 (REQ-UI-8) is measured
  before the release, in M22 (REQ-DEV-9, R1-29).
- [x] Entry cards (REQ-UI-9 to -11): the spelling; the kind (D-130),
  context, and detail; each pronunciation with its label, IPA between
  slashes, respelling, and note; an original-language one with its
  label, naming its language as D-129 says, and its IPA. A `word` and a
  `name` share a card as D-125 says.
- [x] Flags (REQ-UI-12, D-36, D-126): every pronunciation shows its
  source names in rank order; the warning "May be wrong" with an icon
  on `ai` and `guess` (D-130), and the "Checked" mark on the override
  list's, are added to them. What a source name leads to comes later:
  the link to a Wikipedia article with the Wikipedia data in M10, and
  the data sources screen in M15.
- [x] "No pronunciation found" when nothing matches.
- [x] Every string in the String Catalog (REQ-UI-4). VoiceOver reads a
  label, then the respelling, with the IPA apart (REQ-A11Y-1). Text
  follows Dynamic Type (REQ-A11Y-2). A flag is words and an icon, never
  color alone (REQ-A11Y-3).
- [x] The app has no networking code, checked by a test, so what the
  user types stays on the phone (REQ-ARCH-4, REQ-PRIV-2, -3). Query
  text never reaches a log (REQ-PRIV-6).
- [x] Flow test 1 of `06` §8: below the screen, on the fixture
  dictionary (D-59).

**Tests:** step 1 on the fixture dictionary (found; several entries in
order; nothing); the order when an entry spelled as typed is specific
(D-127); the content of a card for each kind and label, with an entry
that has an original-language pronunciation (*gnocchi*: "Italian
(original)") and one that is flagged (*rizz*) or checked (*Worcester*);
a shared card for a word and a name, and a possessive and a surname
that stay two cards (D-125); the dictionary-problem state for a missing
file and for a newer schema version; the field's limit, an empty key,
and the last result kept while typing (D-128); flow test 1; the app's
lack of networking code and logging.

**Decisions:** settled in planning on December 13, 2026: D-124 to D-130
(O-16, O-77 to O-82), with A-18 confirmed (D-128).

**Setup:** none. The iOS 18.0 and 27.2 simulators are installed; the
owner's iPhone, which ran M1's audio test, is optional.

**Manual verification:** on the phone or a simulator, and once on the
iOS 18.0 simulator: search *Peabody*, *lead*, *Koch*, *bill* (one card
for the word and the name), and a nonsense word; rotate; VoiceOver over
one card; the largest text size.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### R1 — Review: from sources to screen (M0–M8)

Per §4. Special attention: the rules of `03` against its tables, since
every later milestone inherits a mistake there; the merge; whether the
build is deterministic; that nothing outside `PronounceKit` folds,
validates, or converts; and whether each lane of the gate really fails
on a fault. It runs as six reviewers at once, one for each area, and
every finding is reproduced before it enters the report (D-132).

- [x] Whole codebase reviewed against the §4.1 checklist
- [x] D-131 (O-70), decided in planning, made with the approved fixes:
  the Misaki importer's apostrophe test and the merge's test of gold
  names against the name lists, with tests, and the fixture and the
  dictionary rebuilt once after all fixes and committed (D-122)
- [x] `docs/reviews/R1.md` written and presented; spec problems added
  to `OPEN_QUESTIONS.md`
- [x] Small findings fixed with regression tests after the go-ahead
  (except any rejected)
- [x] Each large finding asked about; approved fixes made
- [x] `make check` green, each finding's outcome recorded, committed
  (`R1: review fixes`)

### M9 — Wiktionary

**Goal:** slang, rare words, and loanwords with both of their
pronunciations.

**Spec:** `05` §3 (the row `wiktionary`); REQ-SRC-1; REQ-CONV-1;
REQ-ENT-7; REQ-MRG-4, -7; REQ-OUT-3; REQ-PROD-4; P-SRC; A-7, A-8; `09`
§2.

- [x] `fetch wiktionary`: the kaikki.org extract, pinned in the
  manifest by its dump date and hash (REQ-SRC-1). It is read as a
  stream and never held whole in memory.
- [x] The importer: entries with `lang_code` "en"; `sounds[].ipa`
  written between slashes; pronunciations tagged US or General
  American, else the untagged ones, never one tagged only for another
  accent (A-7); the part of speech as the tag; "name" as the kind
  `name`.
- [x] Original-language pronunciations, found by following a borrowed
  word to its source word's entry in the same file, and added only to
  entries the dictionary already has (A-8).
- [x] The General IPA reader's table extended from the report's counts
  of rejected symbols. Each addition is a row in `03` §3.1, approved by
  the owner.
- [x] The build with all five measured dictionaries: the coverage
  figures of the design notes §5 reproduced, or each difference
  explained (REQ-OUT-3).

**Tests:** on lines cut from the extract: each tag case of A-7; a
borrowed word with and without a source entry; an entry tagged only for
another accent; *delulu*, *rizz*, and *gnocchi*; after the merge, a
loanword's pronunciations labeled `american` and `original`.

**Decisions:** each symbol added to `03` §3.1; how the test of D-131
(a name the Census lists do not have is a word) applies to the proper
nouns that the row `wiktionary` makes names. The rebuilt dictionary is
committed (D-122).

**Setup:** a download of about 3.1 GB, and the disk space to work on
it.

**Manual verification:** the Wiktionary section of the report; in the
app, a slang word, and a loanword showing both pronunciations.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M10 — Wikipedia

**Goal:** places, people, and organizations, each in its context.

**Spec:** `05` §3 (the row `wikipedia`, tables 3.1 and 3.2; REQ-IMP-4);
REQ-SRC-1, -2, -4; `03` §3.4 (REQ-CONV-4), §3.1 (REQ-CONV-1), §7;
REQ-REC-2, -3; REQ-MRG-2; REQ-OUT-2; REQ-UI-11, -13; `09` §2; P-SRC;
P-CONF-3; P-VER-9; P-KEY-2; P-CONV-1; REQ-DB-10; D-24, D-26, D-92,
D-154 to D-168; A-21.

- [x] `fetch wikipedia`: the list of articles that use `{{IPAc-en}}`
  (51,212 on December 15, 2026), then each lead section through the
  API: one request at a time, 50 titles in a batch, `maxlag=5`, gzip,
  and the User-Agent with the contact address (REQ-SRC-4, D-24, D-154).
  The raw responses are kept as one dated, compressed snapshot, pinned
  in the manifest by its hash (REQ-SRC-1, -2, D-155); an interrupted
  fetch resumes, and a new crawl starts only when asked for.
- [x] SwiftSoup pinned on its 2.15 line, with its license in
  `licenses/`, to clean the HTML inside wikitext (P-VER-9, D-156).
- [x] The reader for Wikipedia's code (REQ-CONV-4), with the aliases of
  Wikipedia's own module, variants, partial forms, the six stress
  tokens, and a local pronunciation's ær and ʌr (D-161, D-163).
- [x] The record field `ref`, read, written, and checked (REQ-REC-2,
  -3), and given by the merge to every pronunciation of its record
  (REQ-MRG-2, D-158).
- [x] The importer: every `{{IPAc-en}}` and English `{{IPA}}` in the
  lead (D-162); "locally" gives the label `local`; British-only and
  partial templates are skipped; the spelling is the bolded term,
  narrowed to the part that is pronounced by REQ-IMP-4 with table 3.1
  (D-165, D-166); the kind by table 3.2 and the title (A-21, D-167);
  then the context, the detail, and the reference (D-157, D-158,
  D-160).
- [x] The ʻokina folded as an apostrophe, and text with an invisible
  format character refused (P-KEY-2, REQ-REC-3, D-164).
- [x] The link from a Wikipedia pronunciation to its article, for every
  kind of entry: the importer fills `pron_source.ref` with the article's
  title (REQ-DB-10, D-92), and the card shows a line for each article
  that opens it (REQ-UI-13, `09` §2, D-159). Original-language IPA is
  shown without slashes (REQ-UI-11, D-168).
- [x] The report's Wikipedia section, with every infobox name, its
  count, and its kind (REQ-OUT-2, D-167).

**Tests:** every Wikipedia row of `03` §7, the new folding row
(*Kauaʻi*), and each row of the table in §3.4, with the local ær and
ʌr; on saved responses cut down to fixtures: Worcester (a `local` label
from `{{IPA}}`), Boise (a local `{{IPAc-en}}`), Peabody, and Ed Koch;
each template form: variants, partials, labels, regions, and named
parameters; each case of REQ-IMP-4 (the whole name fits; only the last
word fits; several words fit in order; a part of a hyphenated word; an
earlier bold term; a template in an infobox field; nothing fits); each
row of table 3.1; each kind rule of table 3.2 and of the titles; a
disambiguation page; a record's `ref` read, written, and merged.

**Decisions:** asked and recorded in planning on December 15, 2026:
D-154 to D-168, answering O-8, O-45, O-53, O-54, O-87, O-91, and O-103
to O-110.

**Setup:** the fetch, about 1,130 requests to Wikipedia, about an hour
(D-155); afterwards the owner copies the snapshot into iCloud Drive
(D-66).

**Manual verification:** the Wikipedia section of the report, with its
infobox kinds; 20 entries of the owner's choice compared with their
live articles; in the app, *Peabody* shows the city beside the generic
entry, *Worcester* shows its local form, and a pronunciation's
Wikipedia line opens its article.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M11 — Say How?, VOA, and Moby

**Goal:** the three remaining outside sources.

**Spec:** `05` §3 (the rows `sayhow`, `voa`, `moby`; REQ-IMP-4); `03`
§3.5, §3.6 (REQ-CONV-5, -6); REQ-SRC-1, -2; REQ-PIPE-1; REQ-SEC-5; `09`
§2; P-SRC; P-VER-9; D-26; A-21; O-14.

- [x] The manifest rows and `fetch` for the three sources: the Say How?
  page, Moby's file, and the VOA guide. M1's snapshot is entered as the
  pinned input, with its hashes (REQ-SRC-1, -2, REQ-PIPE-1, REQ-SEC-5).
- [x] Say How?: the reader for its key; `person` entries with the
  context "First Last"; a row marked [D], [N], or [R] rejected.
- [x] VOA, from M1's snapshot: the reader for its informal key, where a
  syllable that does not parse rejects the row; `person` or `topic`;
  the region as the detail; third-party material left out (`09` §2).
- [x] Moby: the file's encoding confirmed (O-14); the reader of
  REQ-CONV-5; headword spaces and part-of-speech marks.
- [x] The two key tables of `03` §3.6 fixed against the saved pages.
  Each change is approved by the owner.
- [x] SwiftSoup pinned, if a page needs it (P-VER-9, D-26).

**Tests:** each row of the three reader tables; fixtures cut from each
saved source, with rows that must be rejected (a foreign sound in Moby,
a VOA syllable that does not parse, a marked Say How? row); "uh" and
`/@/`, stressed and unstressed.

**Decisions:** O-14; each change to the tables of `03` §3.6.

**Manual verification:** each source's section of the report, with its
rejection counts; in the app, a public figure from Say How? and a name
from VOA.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M12 — The override list and the full dictionary

**Goal:** the dictionary from every source, with a first hand-checked
list on top, measured against its size budget.

**Spec:** `05` §3 (the row `override`), §6 (REQ-OUT-1, -2); REQ-UI-12;
REQ-DB-8; REQ-DEV-9; P-CONF-1; P-DEV-5; P-SRC; O-24.

- [x] The first entries of `data/overrides.jsonl`, each one checked by
  hand (O-24): 71 lines, each with two sources in
  `data/overrides-sources.tsv` (D-181 to D-185).
- [x] The full build, from all ten dictionary sources. The report is
  read with the owner: what each source rejects and why, and where the
  sources disagree.
- [x] The file's size measured against P-DEV-5 (REQ-DB-8, REQ-DEV-9),
  and the number of keys recorded for M13: 448,736 entries, 87,449,600
  bytes against 150 MB; 442,630 search keys (4,201,431 bytes of key
  text, 4,400,102 of display text, the longest 75 characters) and
  489,647 `entry_key` rows.
- [x] The full dictionary committed through Git LFS.

**Tests:** an override entry outranks every other source, has the
confidence of P-CONF-1, and carries what the "Checked" mark needs; the
build's own checks pass on the full data (REQ-OUT-1).

**Decisions:** O-24 (what goes in the list, and who checks each line);
anything the report shows that the spec does not cover.

**Manual verification:** in the app: *Peabody*, *Worcester*,
*Leominster*, *Billerica*, *Koch*, *lead*, *gnocchi*, and *rizz*; the
report's totals.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### R2 — Review: the pipeline and the data (M9–M12)

Per §4. Special attention: importers that guess where they should
reject (REQ-IMP-2); the reader tables against the saved pages; what the
report's rejection counts and disagreements show; licenses and credits
against `09` §2, row by row; the manifest's pins and hashes. It runs as
six reviewers at once, one for each area, with about ten small web
reads for the license and reader-table checks, and every finding is
reproduced before it enters the report (D-186).

- [x] Whole codebase reviewed against the §4.1 checklist
- [x] D-187 to D-189 (O-122, O-102), decided in planning, made with the
  approved fixes: the Wikipedia reader's nasal rule (D-187); the drop
  list `data/drops.tsv`, its checks, and its report section, with its
  first rows approved by the owner (D-188, REQ-MRG-10); and the
  capitals rule of REQ-MRG-1 (D-189); each with tests, and the fixture
  and the dictionary rebuilt once after all fixes and committed (D-122)
- [x] `docs/reviews/R2.md` written and presented; spec problems added
  to `OPEN_QUESTIONS.md` (the owner decided all 31 during R2 instead:
  D-190 to D-234)
- [x] Small findings fixed with regression tests after the go-ahead
  (except any rejected)
- [x] Each large finding asked about; approved fixes made
- [x] `make check` green, each finding's outcome recorded, committed
  (`R2: review fixes`)

### M13 — Suggestions while typing

**Goal:** search that predicts and forgives, inside its time budget on
the full dictionary.

**Spec:** `07` §2 (REQ-SRCH-1, -2, -3, -5); `06` §1 to §4 and §8
(REQ-UI-3, -6, -23, -24; the states table; REQ-UITEST IDs);
REQ-READ-2, -3, -6; REQ-IDX-4; P-SRCH-1 to -4, -7, -9; P-DEV-3, -6;
P-FB-1; D-31, D-32, D-235 to D-241; A-11.

- [x] The matcher, in `PronounceKit`: edit distance over folded
  letters, with swaps (REQ-SRCH-3); the costs of P-SRCH-4 with the
  neighbors of P-SRCH-9; the edits that P-SRCH-3 allows, counted as
  D-236 says; keys that start with the text, and keys whose beginning
  is within the allowed edits of it, each costing its cheapest
  beginning; ranked by cost, then popularity, then length, then code
  points (REQ-SRCH-2, D-236).
- [x] The key list loaded at launch, off the main thread, once for the
  whole app, within P-DEV-6. Until it is ready, suggestions are plain
  prefix matches read from the database through the new read,
  REQ-READ-6 (REQ-SRCH-1, D-235).
- [x] Suggestions in the content area after the pause of P-SRCH-1, up
  to P-SRCH-2, each as its display text; during the pause the area
  keeps what it showed, and with no match it shows nothing. A new
  keystroke cancels the search in progress. A tap puts the text in the
  field, cut to P-FB-1, and looks up the whole text (REQ-UI-6,
  REQ-SRCH-5, D-241).
- [x] For two or more words, full-text matches among the suggestions,
  as exact matches after the keys that start with the text, each
  showing its entry's context or spelling; no text listed twice
  (REQ-SRCH-2, D-237).
- [x] A key's display text puts a `name` entry's text before a
  possessive or clipped word that ties with it (REQ-IDX-4, D-238), in
  the pipeline; the fixture and the dictionary rebuilt once and
  committed (D-122).
- [x] The Debug-only line with the last search's time and the key
  list's load time and size (REQ-UI-24, D-240).
- [x] The time for suggestions, and the memory of the key list,
  measured on the full dictionary with the Mac benchmark, and recorded
  here (P-DEV-3, -6, REQ-DEV-9, D-240); no iPhone figure was recorded
  (R3-17). The measurement on an A12 iPhone waits for M22
  (O-22). Mac benchmark, release build, December 18, 2026: the key
  list holds 441,334 keys in 11.3 MB and loads in 179 ms; 3,239
  searches (prefixes of 2 to 8 letters, four kinds of typo, two-word
  queries) take p50 1.4 ms, p95 8.9 ms, p99 10.3 ms, worst 12.0 ms;
  before the list loads, REQ-READ-6 takes p95 0.5 ms. R3 reran it on
  December 18, 2026: p95 8.67 ms, load 173 ms, the same 11.3 MB.

**Tests:** each kind of edit and its cost (a swap, a neighboring key, a
doubled letter, a changed first letter, each beside its plain-edit
case); queries of 2, 3, 4, and 5 letters against P-SRCH-3; a beginning
cheaper than the whole key; ties in the ranking down to code points;
full-text matches placed after the true prefixes and before the typo
matches, and a text listed once; the prefix read's order and limit;
the display text of a key where a name ties with a possessive
(*james*, *roberts*), of one spelled as its key (*brown*, *smith*,
*cant*), and of tied words (*in*); the pause, measured on a
test clock, and cancellation; a tapped text longer than P-FB-1; the
matcher on a key list as large as the full dictionary's, as a
benchmark outside the gate.

**Decisions:** asked and recorded in planning, December 18, 2026:
D-235 (the prefix read, O-26), D-236 (edits and costs, O-124), D-237
(full-text matches and duplicate texts, O-52, O-125), D-238 (display
text, O-90 (a), O-126), D-239 (popularity kept, O-90 (b)), D-240 (the
slowest iPhone and the Debug line, O-22's first part, O-128), D-241
(`06`'s unwritten rules, O-92, O-127). O-22 stays open for M22.

**Manual verification:** on the phone, in a Debug build: type *worc*,
*peabody ma*, *ja*, *koch ed*, and a misspelling, slowly; watch the
suggestions and the measured times on the Debug line.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M14 — The rest of the lookup: full-text, word forms, typo correction

**Goal:** a submitted query with no exact entry still gets the best
answer the dictionary can give.

**Spec:** `07` §1, steps 2 to 5 (REQ-FLOW-3, -5, -6), §2 (REQ-SRCH-4),
§3 (REQ-WF-1 to -6); `06` §3 (REQ-UI-15), §4, §8 (flow test 2);
REQ-READ-3; REQ-KEY-5; REQ-IPA-10; REQ-UI-12; P-SRCH-3, -5, -6; P-WF-1
to -3; P-CONF-4, -5; A-10; D-242 to D-249.

- [x] Step 2: full-text match for a query of two or more words. If
  nothing matches, each word that is not a key takes its best
  whole-key match and the match is tried once more, shown as a
  correction (REQ-FLOW-5, D-249).
- [x] Step 3: inflection. Bases in the order of REQ-WF-1 (D-244), the
  ending's sound added with D-242's stress and normalized, and one
  `derived` entry with the base's notes and sources (REQ-WF-1 to -3,
  D-243, D-248).
- [x] Step 4: typo correction on whole keys (REQ-SRCH-4). P-SRCH-5
  (D-245) decides an automatic correction. Otherwise up to P-SRCH-6
  "Did you mean" words are shown above whatever a later step gives
  (REQ-FLOW-3). A submit waits for the key list (D-249).
- [x] Step 5: a compound of two words, split by D-246, or a name made
  of known words (REQ-WF-4 to -6, D-242, D-248).
- [x] The correction line with "search instead", which goes on without
  correcting (REQ-FLOW-6, D-249); "from *base*" and "from *part* +
  *part*" on a derived card, with no "Checked" mark (REQ-UI-12, D-248);
  "Did you mean" words as buttons (REQ-UI-15).
- [x] Flow test 2 of `06` §8 (D-59).

**Tests:** one word for each base rule of REQ-WF-1, in its order, and
both doubled-consonant cases; a `word` base before a `name` base; each
sound class of REQ-WF-2; the stress of D-242 for an inflection, a
compound, and a name; a base that keeps its vowel before ɹ (D-243);
P-WF-1 and P-WF-2 at their boundaries; the split by popularity, then
the one whose shorter part is longest, then the first; the second
part's stress; each clause of P-SRCH-5 at and beside its limit,
popularity 64 included; the details of D-248 and D-249; the order of
the steps, and which step ends the lookup; flow test 2.

**Decisions:** D-242 to D-249, from M14's planning (O-46, O-129 to
O-134, A-10).

**Manual verification:** on the phone: *worcseter*, *peabodys*,
*running*, a compound, "ed koch", and a query that only "Did you mean"
can help.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M15 — Recent searches, favorites, settings, and credits

**Goal:** the app remembers what its user asks it to, and says where
its answers come from.

**Spec:** `04` §5 (REQ-USR-1 to -7); `06` §1, §2, §3, §5 (REQ-UI-1,
-7, -13, -14, -17 to -20), §8 (flow test 4); REQ-READ-4; REQ-LIC-3, -4;
REQ-PRIV-4, -5; REQ-SEC-3; P-SRCH-8; P-FB-5; D-14, D-34, D-50, D-117,
D-121; A-13.

- [x] `user.sqlite` in Application Support, its three tables created by
  the first numbered migration; times in ISO 8601 UTC, from an injected
  clock (REQ-USR-1 to -4, -6).
- [x] Recent searches in the empty state: a tap submits, a swipe
  deletes one, and Clear deletes all. M8's hint still shows when there
  are none (REQ-UI-7, REQ-USR-1).
- [x] On each card: the favorite button, Copy, and Share, with the
  copied line as `06` writes it (REQ-UI-14).
- [x] Favorites: newest first, each with its first pronunciation, kept
  as a copy of the entry. A tap runs a fresh lookup, and a swipe
  removes one (REQ-UI-17, REQ-USR-2).
- [x] Settings, with Clear History after a confirmation (REQ-UI-18,
  REQ-PRIV-5). It has no switch and stores no setting (REQ-USR-5,
  D-50).
- [x] Data sources, from the dictionary's `source` table, with the
  CC BY-SA statement and where to download the dictionary (REQ-UI-19,
  REQ-LIC-4); Licenses and About (REQ-UI-20). A source name on a card
  opens Data sources (REQ-UI-13).
- [x] Flow test 4 of `06` §8 (D-59).

**Tests:** P-SRCH-8 at, below, and above its limit; a repeated search
moves to the top; a favorite still shows after the dictionary changes;
Clear History empties the recent searches and the saved answers; the
migration on an empty file and on an existing one; the copied line for
an entry with and without a context; flow test 4.

**Decisions:** asked and recorded in planning, December 18, 2026:
D-250 (the repository's, the privacy policy's, and the latest
release's addresses, O-142), D-251 (a favorite's full copy and its row,
A-13 for favorites, O-136), D-252 (the copied line, O-137), D-253 (A-13
for recent searches, P-SRCH-8 kept at 50), D-254 (a star and a menu on
each card, O-140), D-255 (a damaged `user.sqlite`, O-138), D-256 (the
phone's data in iOS's backups, O-139), D-257 (the screen texts, O-141).

**Manual verification:** on the phone: search, favorite, quit, and
reopen; clear the history; read Data sources against `09` §2.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M16 — The small model and saved answers

**Goal:** a word the dictionary lacks still gets an answer, with no
network, labeled as a guess.

**Spec:** `07` §1, steps 6 and 7 (REQ-FLOW-7), §4 (REQ-FB-1, -2, -5,
-7, -9), §5 (REQ-SAVE-1 to -3); `08` §1 (REQ-ANS-1 to -5); REQ-USR-3;
`06` §3 (REQ-UI-12), §4 (REQ-UI-16), §8 (flow test 3); REQ-PROD-6, -8;
P-FB-1,
-5; P-CONF-8; P-VER-8; D-9, D-10, D-33; A-12.

- [x] The `PronounceFallback` package: swift-bart-g2p pinned (P-VER-8);
  added to the gate, and linked into the app.
- [x] The engine interface: a query in, records or nothing out. A
  failure, a refusal, a timeout, or an invalid answer is "nothing"
  (REQ-FB-1). Stub engines for tests (REQ-DEV-5).
- [x] Answer validation (REQ-ANS-1 to -5). An answer that fails is
  discarded, and the engine is asked at most once more (REQ-FB-9).
- [x] The small-model engine: each word lowercased and predicted on its
  own, its Misaki output read by the Misaki reader, and one `word`
  pronunciation labeled `guess` (REQ-FB-2, -7).
- [x] Steps 6 and 7 of the lookup flow. Saved answers are written after
  step 7, shown with their labels, refreshed in the background when an
  engine that did not answer becomes available, deleted once the
  dictionary has the key, and kept to P-FB-5 (REQ-SAVE-1 to -3,
  REQ-USR-3).
- [x] The Guessing state and the flagged guess card (REQ-UI-12). No
  engine's error is ever shown (REQ-UI-16). The small model's card
  shows at once; the progress mark is for Apple's model (M17).
- [x] Flow test 3 of `06` §8, with a stub engine (D-59).

**Tests:** each way an engine can fail gives "nothing"; each rule of
REQ-ANS, on an answer that breaks it; one retry and no more; a stress
mark placed before the consonants, as the small model's override table
does, read correctly; saved answers at P-FB-5, the least recently used
removed first; a saved answer deleted when the dictionary gains its
key; flow test 3.

**Decisions:** asked and recorded in planning, December 18, 2026:
D-258 (swift-bart-g2p's 0.4 line, A-12 confirmed, O-143), D-259 ("Small
on-phone model" as a guess's plain source line, O-144), D-260 (only a
to z, apostrophes, and periods go to the small model, O-145), D-261
(stress marks in a row count as one; a one-syllable word of several
takes the primary, O-146), D-262 (A-13 for saved answers, P-FB-5 kept
at 5,000).

**Manual verification:** on the phone, in airplane mode: a made-up word
and a rare surname; the guess, its warning, and the same answer at once
the second time.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M17 — Apple's on-phone model

**Goal:** better answers on phones that have Apple's model, and no
difference on phones that do not. Nothing leaves the phone (D-49).

**Spec:** `07` §4 (REQ-FB-3, -5, -6, -8, -10, -11), §5 (REQ-SAVE-2);
REQ-ARCH-7; `06` §4, §8 (flow test 5); P-VER-3; P-FB-2, -3, -4;
P-CONF-7, -8; D-33, D-49, D-50; the follow-up after the owner's check
on the iPhone, D-272 and D-273.

- [x] The on-phone engine, behind an availability check with a working
  path on iOS 18 (REQ-ARCH-7): guided generation for the fixed shape;
  instructions with the symbol set and a few examples, inside the
  model's context window; the answer read as General IPA; the time
  limit of P-FB-2 (REQ-FB-3, -8).
- [x] Availability checked at each lookup. An unavailable engine is
  skipped silently (REQ-FB-5). There is no switch in Settings (D-50).
- [x] Combining (REQ-FB-6): the small model's answer at once; an equal
  on-phone answer joins it, with both as sources (P-CONF-7), and a
  different one is shown second (P-FB-3). A late answer changes only a
  result still on screen (REQ-FB-8).
- [x] A saved answer that only the small model gave gains Apple's
  answer once Apple's model is available (REQ-SAVE-2).
- [x] The engine off in a release build until the evaluation passes it
  (P-FB-4).
- [x] Flow test 5 of `06` §8: a stub of Apple's model answers, and its
  answer joins the small model's guess (D-59).

**Tests:** combining for both orders of arrival, with stub engines; the
time limit, with an injected clock; each reason the engine is
unavailable; a late answer after the user has moved on; the engine's
own code against a stubbed session, since no test calls a real model;
flow test 5.

**Decisions:** the wording of the instructions, read by the owner.

**Setup:** an iPhone with Apple Intelligence, for the manual check.

**Manual verification:** on that phone, in a debug build with the
engine on: a made-up word; the small model's card, then Apple's answer;
the same with Apple Intelligence turned off in iOS Settings, and in
airplane mode.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### R3 — Review: the app (M13–M17)

Per §4. Special attention: concurrency (work off the main actor,
cancellation, late answers); the order of the lookup steps against `07`
§1; every state of `06` §4; that no engine's error reaches the screen;
privacy (no network code, no query text in logs); and the matcher's
time on the full dictionary. It runs as six reviewers at once, one for
each area, with no web page read, and every finding is reproduced
before it enters the report (D-274). The screen is checked by reading,
and the report gives the owner exact steps for what only the screen
shows (D-275).

- [x] Whole codebase reviewed against the §4.1 checklist
- [x] `docs/reviews/R3.md` written and presented; spec problems added
  to `OPEN_QUESTIONS.md`
- [x] Small findings fixed with regression tests after the go-ahead
  (except any rejected)
- [x] Each large finding asked about; approved fixes made
- [x] `make check` green, each finding's outcome recorded, committed
  (`R3: review fixes`)

### M18 — The evaluation set and the scoring tool

**Goal:** a trusted set of answers, and a tool that scores anything
against it.

**Spec:** `08` §3 (REQ-EVAL-1, -3, -4); REQ-MRG-2; P-EVAL-1, -2, -3;
O-23.

- [x] `data/eval/testset.jsonl`: at least P-EVAL-1 items, with the
  floor of P-EVAL-2 in each category. Each item has its accepted
  pronunciations, and where its answer was verified (REQ-EVAL-1).
- [x] The scores, beside the comparison of REQ-MRG-2: exact, primary
  stress on the right syllable, close (P-EVAL-3), and no answer
  (REQ-EVAL-3).
- [x] `evaluate --engine <name>` runs an engine and saves its answers;
  `evaluate --answers <file>` scores answers made elsewhere. The
  answers and the report are kept under `data/eval/results/<date>/`
  (REQ-EVAL-4).
- [x] The report: for each engine and category, the four shares
  (REQ-EVAL-3).
- [x] The build report's slang and loanword test lists come from the
  evaluation set's items (D-116, REQ-OUT-3).

**Tests:** each score on pairs made to sit at its edge (one phoneme
inserted, deleted, or substituted; two; the stress moved); an item with
several accepted answers; the test set checked against P-EVAL-1 and
P-EVAL-2 and against the record rules; `evaluate`, end to end, with a
stub engine.

**Decisions:** O-23 (who verifies each answer, and against what).
Asked in planning: D-287 to D-292.

**Setup:** the owner's time, to check the set.

**Manual verification:** the owner reads the set; `evaluate --engine
small-model` runs the real small model and prints a report (the stub
stays in the tests).

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M19 — The evaluation, and what it settles

**Goal:** measure every engine and every source, and settle the
provisional values with the figures.

**Spec:** `08` §3 (REQ-EVAL-2, -5, -6); REQ-FB-10; REQ-GEN-3, -9;
P-EVAL-4; P-GEN-1; P-FB-3, -4; P-CONF-1 to -8; P-SRC; P-VER-6; A-16;
D-49.

- [x] `data/generated/INSTRUCTIONS.md`: the symbol set, the record
  format, and worked examples (REQ-GEN-3). It is written here, so that
  the generator is scored with the instructions the bulk run will use.
- [x] Scored: the small model; Apple's on-phone model, its answers made
  on an iPhone, since a Mac's differ (D-272); the bulk generator (Claude Opus 5.5 at medium
  effort in Claude Code, P-GEN-1), which sees only the spelling and the
  context; and each dictionary source on its own (REQ-EVAL-2).
- [x] The engines, instructions, and checks are the ones that ship
  (REQ-FB-10).
- [x] The five questions of REQ-EVAL-5 put to the owner with their
  figures: Apple's on-phone model on or off, and the order shown; the
  small model, or a trial of DeepPhonemizer; Wiktionary or CMUdict
  first; the confidence values; the generator's accuracy.
- [x] Each changed value updated in `00`, with the date and the figure
  behind it (REQ-EVAL-6), and the dictionary rebuilt.

**Tests:** the tests of each changed value updated with it.

**Decisions:** the five of REQ-EVAL-5; the wording of the generator's
instructions, read by the owner.

**Manual verification:** the owner reads the report under
`data/eval/results/`.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M24 — A trial of DeepPhonemizer

**Goal:** know whether DeepPhonemizer guesses American pronunciations
better than the small model that ships (swift-bart-g2p), on the same
evaluation, and ship the better one (D-304).

**Outcome of planning (D-311):** none of DeepPhonemizer's English models
marks stress, so every answer of two or more syllables would fail
REQ-IPA-6; its downloads are gone, and its weights' license is unstated.
The owner ended the trial: no engine is built, nothing is evaluated or
removed, and the small model ships as it is. M24 records the decision.

**Spec:** `07` §4 (REQ-FB-1 to -11); `08` §3 (REQ-EVAL-2 to -5);
P-FB-3, P-CONF-8, P-EVAL-3; D-260, D-261, D-294, D-299, D-304, D-311.

- [x] Find how DeepPhonemizer's model can run on the phone from Swift
  (a converted model, its size, its license), and put the choice of
  package and model to the owner (a new dependency needs approval).
  Done in planning: no model of it marks stress (O-185, D-311).
- Dropped by D-311: an engine for it in `PronounceFallback`, behind the
  same protocol and checks as the small model, with tests on stand-ins.
- Dropped by D-311: `evaluate --engine` running it on the Mac, and the
  report comparing it with the small model by category, half, and names.
- Dropped by D-311: the owner's choice of which ships. The small model
  ships; nothing was added, so nothing is removed.
- [x] D-311 recorded: the spec (`01` §2, REQ-EVAL-5, the change log),
  this entry, and `CLAUDE.md`.

**Tests:** none: M24 changes only documents. The gate runs as for any
milestone.

**Decisions:** O-185 (how to go on, once DeepPhonemizer was found to
mark no stress), answered by D-311.

**Setup:** none.

**Manual verification:** none on the phone, since the app does not
change; the owner reads D-311 in `docs/spec/01-requirements.md`.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M20 — Bulk AI answers

**Goal:** the words the dictionaries lack, answered ahead of time,
checked, and shipped as flagged AI answers.

**Spec:** `08` §1 (REQ-ANS-6), §2 (REQ-GEN-1 to -10); `05` §1 (`gaps`,
`check-generated`), §2, §3 (the row `generated`); REQ-SRC-1;
REQ-MRG-4, -9; REQ-UI-12; `09` §2; P-GEN-1 to -8; P-CONF-3; P-EVAL-3;
D-29, D-35, D-39, D-312 to D-326; A-15.

- [x] The Census Bureau's city and town population estimates (Vintage
  2025, `sub-est2025.csv`) added to the manifest and fetched, with no
  row in the `source` table, and listed in `licenses/DATA.md` (`05` §2,
  REQ-SRC-1, REQ-LIC-6, D-315, D-323).
- [x] `gaps`: the spellings in the lists of P-GEN-5 that have no entry
  in the last build, most popular first, in chunk files of P-GEN-2
  lines under `data/work/gaps/`, each with P-GEN-3 hidden canaries of
  its own kind (D-319). The places are D-315's list, cleaned as D-323
  says, each listed when its name has no entry (D-316); a place line
  carries its state. The Census names are written with name capitals;
  the words go up to P-GEN-7, without D-317's skips. A spelling that an
  accepted chunk answers is skipped, in its own list and later ones
  (REQ-GEN-1, -2, -6, D-323). An entry only `generated` gives counts as
  none (D-324); charter townships, bracketed common names, and
  Alaska's cities and boroughs as D-325 and D-326 say.
- [x] `check-generated <chunk>`: the chunk's parts joined (D-314), every
  line a valid record, each line asked answered once (by search key and
  exact context) and nothing else, and the canaries compared in General
  American form. P-GEN-4 decides, counting failures as D-318 says. A
  rejected chunk is discarded and generated again. An accepted chunk
  loses the lines that failed, whose words go back to `gaps`, and its
  canaries (REQ-GEN-4).
- [x] An accepted chunk saved as `data/generated/<list>-<number>.jsonl`,
  logged in `data/generated/log.jsonl` by `check-generated`, and
  committed once the tests of `data/generated/` pass (REQ-GEN-5, D-322).
- [x] The `generated` importer, reading only chunk files: the lowest
  rank, not reviewed, the generator's labels not kept, and an `en-US`
  pronunciation only it gives labeled `ai`. Its manifest entry has the
  fixed version and D-312's credit line (REQ-GEN-7, REQ-MRG-4, -9,
  D-320, D-321, D-323).
- [x] The card flags an original-language pronunciation that is not
  reviewed, as it flags `ai` (REQ-UI-12, D-320).
- [x] The generator's definition and prompt: answers written as it goes,
  in parts of P-GEN-6 lines, each a new file; after a cut-off, the next
  subagent gets the lines no part answers (REQ-GEN-3, D-314).
- [x] The `/generate <count>` skill: the power gate, `gaps` or a resumed
  chunk, the subagent, `check-generated`, the commit, and a stop after
  P-GEN-8 rejections of one chunk in a row (D-322).
- [x] The first five chunks generated (the 1,000 most populous places
  that lack an entry), one Claude Code subagent for each (P-GEN-1),
  after the owner has seen the generator's accuracy from M19
  (REQ-GEN-9, D-310), with the time each took reported. Then the
  dictionary rebuilt and committed, moving the data version
  (REQ-GEN-10, D-321). The run continues between milestones through
  `/generate` (D-313).

**Tests:** `check-generated` at each edge of P-GEN-4 (three and four
close canaries; 20 failures of 205 lines, and 21); a chunk with a
missing line, an extra answer, and a line answered twice; a place line
answered as a name; two place lines with one spelling; parts joined,
and a chunk resumed after a cut-off; `gaps` skipping answered spellings
when it resumes and across lists; D-317's skips; D-323's cleaning of
Census names (type words, "Town city", remainders, a comma, a slash, a
digit); canaries of each kind, never an example of the instructions;
the importer ignoring `log.jsonl`; a generated answer in the merge,
alone and beside other sources, a `local` from the generator labeled
`ai` and a generated original flagged (D-320); the fixed version
moving no data version.

**Decisions:** recorded in M20's planning as D-312 to D-323 (O-12,
O-25, O-94, O-186 to O-193; A-15 confirmed), and while building as
D-324 to D-326 (O-194 to O-196).

**Setup:** the run uses the owner's weekly Claude limit: five chunks in
M20, then `/generate`. `fetch` downloads `sub-est2025.csv` (7.5 MB,
census.gov) into `data/raw/`.

**Manual verification:** the owner reads one accepted chunk and one
rejected chunk (one the tests make, if no real chunk is rejected); in
the app, a generated answer shows its warning.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M21 — Accessibility, iPad, and the icon

**Goal:** the whole app works for everyone it should, on every device
it supports.

**Spec:** `06` §1 (REQ-UI-3, -4), §7 (REQ-A11Y-1 to -4), §9 (REQ-UI-25
to -27); `09` §1 (REQ-LIC-1); P-VER-2, P-VER-13, P-UI-1; A-18; D-327 to
D-332; O-31. Audio left version 1 in M1 (D-70), so there is no speak
button (REQ-UI-22 is removed); O-31's check may bring it back in a
milestone of its own (D-330).

- [x] VoiceOver over every screen and control (REQ-A11Y-1), with
  D-331's extras: each card's spelling a heading, "IPA" read before the
  IPA, the hint "Opens Data Sources" on source names, and VoiceOver
  moved to the result after a search. A favorite's IPA is read apart
  from the rest of its row.
- [x] Dynamic Type through the largest accessibility sizes, with
  nothing cut off (REQ-A11Y-2). Light and dark appearance both meet
  system contrast, the accent color meets P-UI-1, and no meaning rests
  on color alone (REQ-A11Y-3). Reduce Motion is honored (REQ-A11Y-4).
- [x] iPad: the same screens at a readable width, in every orientation
  (REQ-UI-3).
- [x] No string outside the String Catalog (REQ-UI-4): the
  punctuation of the correction line and of a built card's "from" line,
  and the Debug-only evaluation screen's line, move into it.
- [x] The name Say Me on the home screen (REQ-UI-25, D-327).
- [x] The icon: two or three drafts shown to the owner as preview
  pictures, the chosen one in light, dark, and tinted versions
  (REQ-UI-26, D-328).
- [x] The accent color, the icon's main color, in light and dark
  variants (REQ-UI-27, D-329).
- [x] `README.md` and `LICENSE` say that the name and icon are
  reserved (REQ-LIC-1, D-332).
- [x] O-31's check: the 20 words of table 6.1 in Apple's IPA style,
  applied word by word, judged by the owner on the iOS 18.0 simulator
  and the iPhone; the throwaway screen not committed; the result
  recorded, and O-31 answered (D-330).

**Tests:** a check that every string the user sees comes from the
catalog: the app's Swift files hold no visible text of their own. The
accent color against P-UI-1 in both appearances; the home-screen name;
no animation that ignores Reduce Motion; the new texts in the catalog.
The largest text size and both appearances are checked by hand, since
the gate runs no UI tests (D-56).

**Decisions:** D-327 to D-332, from M21's planning: the name (O-1), the
icon and the accent color (O-21), O-31's check, VoiceOver's extras
(O-197), and the name and icon reserved (O-198). O-31 is answered by
its check.

**Setup:** the owner listens during the build for O-31's check, about
30 minutes on the iOS 18.0 simulator and the iPhone, with about 10
more for a second round if the first fails; and picks the icon from
the drafts.

**Manual verification:** the owner's pass with VoiceOver on the iPhone,
the largest text size, dark mode, and an iPad simulator with iOS 27.3
in both orientations.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### M25 — Speech, with the IPA in Apple's style

**Goal:** each American English pronunciation can be heard, spoken by the
system's US English voice from its IPA (D-333, reversing D-70).

**Spec:** `06` §6 (REQ-UI-21, -22, -28 to -31, table 6.1), §5
(REQ-UI-17), §7 (REQ-A11Y-1, -2, -4), §8 (REQ-UITEST-6); `03` §8
(REQ-SPK-1 to -3, tables 8.1 and 8.2), §6 (REQ-IPA-9); `02` §1,
REQ-ARCH-2, -5, -7; REQ-ENT-8; REQ-PROD-9; REQ-PRIV-2; P-ENT-4; D-333 to
D-342.

- [x] Planned with `/prep M25`: the rules, the button's texts, and what
  VoiceOver says, decided with the owner (D-334 to D-342).
- [x] The speech form in `PronounceKit` (REQ-SPK-1, -3): each word's
  syllables joined by dots, the stress marks after them, tie bars in the
  seven two-letter phonemes, built from `AmericanIPA`'s own syllables and
  never from its text normalized again, so that a local or own
  pronunciation keeps its vowel before ɹ (REQ-IPA-10).
- [x] The pairing with the spelling in `PronounceKit` (REQ-SPK-2): at
  spaces, else at every separator of REQ-KEY-5, else the whole on the
  whole.
- [x] Cards carry each American pronunciation's American IPA, from which
  the speech form is made when it is spoken and never stored (REQ-SPK-3,
  REQ-ENT-8), Favorites' cards included.
- [x] The speech player in `PronounceFlow` (D-340): the text with each
  word's IPA through `AVSpeechSynthesisIPANotationAttribute`, the system's
  US English voice at its normal rate (REQ-UI-28), one at a time
  (REQ-UI-29), the playback session with other audio lowered and given
  back when a word ends (REQ-UI-30), its audio-session code for iOS only;
  behind an interface whose stand-in the tests use; no button without a
  US English voice.
- [x] The Listen button at the end of each American pronunciation's
  respelling line, on cards and on Favorites rows, an icon named
  "Listen", under the respelling at accessibility sizes, with no motion
  (REQ-UI-22, REQ-A11Y-1, -2, -4); "Listen" and "Speech check" in the
  String Catalog (REQ-UI-4).
- [x] The Debug-only Speech check row in Settings: table 6.1's 20 words
  and table 8.2's examples (REQ-UI-31, D-341).
- [x] The owner's check by ear during the build (D-338, D-339): the
  Speech check on the iOS 18.0 simulator and the iPhone; the result
  recorded in `docs/early-checks.md` §7, and a decision for each fallback
  that the check calls for (Worcester, Cairo, and Missouri's syllables;
  Fond du Lac and Grand Prix, the whole on the whole).
- [x] Documents: `README.md`, `CLAUDE.md`, and `TODO.md` (the deferred
  speech line removed; a recurring task to run the Speech check after
  each iOS update, D-341). The spec's "no audio" texts were rewritten in
  planning (D-342).

**Tests:** tables 8.1 and 8.2 row by row; a local pronunciation keeps
its vowel before ɹ in its speech form (*marry* ˈmæɹi is ˈmæ.ɹi); a
one-word, one-syllable pronunciation has no mark, and one word of one
syllable in a phrase keeps its mark (ˌma͡ʊnt); a dot that REQ-IPA-4
writes inside a syllable stays; the pairing's edges (empty pieces, an
apostrophe or a period inside a word, a digit, more and fewer IPA words
than spelling words); an original-language pronunciation has no speech
form; the player with a stand-in synthesizer: the text and each range's
IPA, a second tap stops the first, no US English voice means no button;
flow test REQ-UITEST-6 on the fixture (Peabody's card). The sound itself
is judged by ear, since the gate runs no UI tests (D-56).

**Decisions:** D-334 to D-342, from M25's planning (O-199 to O-207). Two
are settled by the owner's ear during the build: D-338's syllables and
D-339's whole-on-whole pairing, each with its fallback written.

**Setup:** the owner listens during the build, about 30 to 40 minutes,
on the iPhone 16 simulator with iOS 18.0 and on the iPhone; the build
pauses there with a notification, and the commit waits for the verdict.

**Manual verification:** in a Debug build, Settings › Speech check, each
word and example by ear, on both devices; on a card, Listen with the
phone on silent while music plays (the music lowers and comes back); a
second tap while a word plays (it starts over); VoiceOver over a card
("Common US, PEE-buh-dee", "IPA, ˈpibədi", "Listen, button"); the
largest text size (the button under the respelling); a Favorites row
(Listen speaks, a tap elsewhere opens the search); a guess's card (its
Listen button, its "May be wrong"); an original-language pronunciation
(no button).

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [x] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [x] Committed on `main` (no push)
- [x] Report given (§2.3)

### R4 — Final review

Per §4, over everything, before the app meets the public. Special
attention: security and privacy (`09` §3, §4); the licensing table of
`09` §2, row by row; accessibility; the checks on bulk AI answers; and
every document against the code. It runs as six reviewers at once, one
for each area, with about six web pages read, and every finding is
reproduced before it enters the report (D-348). The dictionary is
rebuilt at the start with all 719 accepted chunks, the bulk run being
finished (D-349). The screens are checked by reading and in the
Simulator at the largest text size and in dark mode; VoiceOver stays a
check for the owner on the iPhone (D-350). O-157 was settled in
planning: version 1 keeps the rule for stress marks (D-347).

- [x] The dictionary rebuilt with every accepted chunk at the start
  (D-349)
- [x] Whole codebase reviewed against the §4.1 checklist
- [x] `docs/reviews/R4.md` written and presented; spec problems added
  to `OPEN_QUESTIONS.md`
- [x] Small findings fixed with regression tests after the go-ahead
  (except any rejected)
- [x] Each large finding asked about; approved fixes made
- [x] `make check` green, each finding's outcome recorded, committed
  (`R4: review fixes`)

### M26 — One card for each sound, and search that does not read the kind

**Goal:** a search shows one card for each way a spelling is said, with
everything it names, and no rule of the lookup depends on an entry's
kind, so that M28 can change the kinds without changing a search.

**Spec:** `04` §1 (REQ-ENT-2, -9), §5 (REQ-USR-2); `05` §4 (REQ-MRG-11,
-12), §5 (REQ-IDX-1 to -3); `06` §3, §5 (REQ-UI-9 to -14, -17); `07` §1,
§3 (REQ-FLOW-4, REQ-WF-1, -3 to -5); `03` §3.4; D-394 to D-398, D-400 to
D-402; P-ENT-1, P-ENT-5, P-MRG-1, P-MRG-2, P-CAT-7.

- [x] `PronounceKit`: the twelve kinds and `topic`; contexts optional;
  plain entries (REQ-ENT-9), which the word forms use; the same-sound
  test over a group with ɝ read as ɚ.
- [x] `PronounceFlow`: cards by sound, their meanings, labels, sources,
  and order; favorites by spelling and sound; the copied line; the
  phrases and compounds from plain entries.
- [x] The app: the card with its lines of meanings and "N more", the
  Favorites row, VoiceOver, and the largest text sizes.
- [x] The pipeline: possessives left out; words cut from longer names;
  Wikipedia's optional (j); popularity and context keys without the
  kind; table 3.2's new rows.
- [x] The dictionary rebuilt, with a list of lookups (plurals,
  possessives, phrases, compounds, typos, popular names) compared before
  and after, every difference intended.

**Decisions:** settled in planning on December 21, 2026: D-394 to D-405.

**Setup:** none.

**Manual verification:** on the phone, with M28 and M29: *Koch*, *Lima*,
*Worcester*, *bass*, *Texas*, *Massachusetts*; a star on a card with
several meanings, then the same search again.

**Exit:** the boxes of §2.3.

### M27 — Faster suggestions

**Goal:** suggestions within P-DEV-3 on the owner's iPhone again.

**Spec:** `04` §3, §4 (REQ-DB-2, -5, REQ-READ-2, -6); `05` §5
(REQ-IDX-5); `07` §2 (REQ-SRCH-1, -2, -4); D-404; P-DEV-3, P-DEV-6.

- [x] `search_key.listed`, schema version 2, the reads, and the key list
  without the keys that are not listed.
- [x] Prefix matches ranked together from the list and the dictionary,
  the same as before; typo matches from the list alone; every question
  whether a word is a key also asked of the dictionary.
- [x] The benchmark on the Mac before and after (p95 14.65 ms before,
  11.96 ms with M29's dictionary). The phone's Timing check is R6's.

**Decisions, setup:** none.

**Exit:** the boxes of §2.3.

### M28 — Categories

**Goal:** every entry has the right one of twelve kinds, its main
meaning first, and well-known places and brands have the meaning people
look for.

**Spec:** `05` §4.1 (REQ-CAT-1 to -8), §5 (REQ-IDX-3); `08` §2; D-394,
D-399; P-CAT-1 to -7.

- [x] The kinds the sources and the lists decide.
- [x] `build` writes what is left to ask; `categories` and
  `check-categories`, with hidden lines; `data/categories/`, its
  instructions, its log, and `series.tsv`.
- [x] The answers applied at the end of the merge.
- [x] A pilot of 10 chunks, and the owner's look at 50 results.
- [x] The full run, and the dictionary rebuilt.

**Decisions:** the pilot's results (D-399).

**Exit:** the boxes of §2.3.

### M29 — Fictional names

**Goal:** the names of the major fictional worlds, each with its series.

**Spec:** `08` §1 to §3 (REQ-GEN-1 to -5, REQ-EVAL-1, -5); `05` §4.1
(REQ-CAT-7); `09` §2; D-403; P-GEN-5, P-EVAL-2, P-CAT-6.

- [x] The lists: Wikidata by narrative universe and its Pokémon species,
  MTGJSON's Magic names, and `data/fictional-names.tsv`, in the
  manifest and in `licenses/DATA.md`.
- [x] The `fictional-names` list of `gaps`, with each line's series and
  detail, and the generator's instructions for it.
- [x] At least 40 fictional names in the evaluation set, the generator
  scored on them, and the owner's look at the figure.
- [x] The run, `fiction` meanings for names the dictionary has, and the
  dictionary rebuilt.

**Decisions:** the score (D-403).

**Exit:** the boxes of §2.3.

### R6 — Review: cards, categories, and fictional names (M26–M29)

Per §4, over everything M26 to M29 touched and whatever it reaches, then
the build on the owner's iPhone for testing (D-405). Special attention:
searches that got worse, wrong kinds among popular spellings, and what a
description says about a real person.

- [x] `docs/reviews/R6.md` written and presented
- [x] Approved fixes made with regression tests; the gate green
- [x] The phone's Timing check on the final dictionary (P-DEV-3, M27): p95 15.44 ms
- [x] The Release build installed on the owner's iPhone, with exact
  steps to test; nothing uploaded or pushed (D-405)

### M30 — Clear cards: which meaning a sound belongs to

**Goal:** a card says at a glance which meaning its sound belongs to, and
shows nothing the reader did not ask for.

**Spec:** `04` §1, §3, §5 (REQ-ENT-1, -2, -5, REQ-DB-1, -2, REQ-USR-2,
-5); `05` §1, §4, §5 (REQ-MRG-3, -6, -11, REQ-IDX-3) and a new §4.2, the
review (REQ-REV-1 to -4); `06` §3, §5, §7 to §9 (REQ-UI-9 to -15, -17 to
-19, -27, REQ-A11Y-1, -3, flows 1, 3, 4, 5); `07` §1, §3 (REQ-FLOW-9,
-10, REQ-WF-1, -3); `09` §1 to §3 (REQ-LIC-6, REQ-PRIV-4); D-430 to
D-432, D-437 to D-441; P-ENT-1, P-ENT-2, P-CAT-7, and new values. The rules change
when the milestone begins; until then the spec describes the app as it
is.

- [x] The rules above rewritten.
- [x] **An entry for each meaning that is said its own way.** An entry has
  a `sense`, its parts of speech ("verb", for *read* "verb, past tense"),
  schema version 3: a `word` whose sound depends on the part of speech is
  one entry for each, the one most people mean first, so each has a card
  of its own (*affect*, *bow*, *lead*). A hint word (*fish*, *metal*)
  stands beside it where the sources give one (D-437). A form is built
  from the entry that fits its ending: *record's* from the noun,
  "-ed" and "-ing" from the verb. An old favorite's copy still reads.
- [x] **The noun and verb check** (D-432): the command `review` with its
  first list, `senses`, for 3,429 words in 18 batches, and 38 more in a small one: the words whose
  labels differ or that have a hint, the popular ones that have several
  meanings, and those with two origins in Wiktionary. The AI says which
  sounds go with which parts of speech, which comes first, and which of
  the sources' hint words fits; it writes no definition and no
  pronunciation. Hidden lines in each batch, a pass mark, instructions,
  and a log, in `data/review/`; a reviewer agent of its own, whose only
  tool writes its answers.
- [x] **The cards** (D-430), in `PronounceFlow` and the app: a tag with
  the category, outlined (D-440), beside it what it names, for such a
  word its uses ("noun (fish), verb"), and the first one's description
  under it; the entry much larger, the pronunciation the only bold text, and the
  context small (D-441); the other sounds under one heading, "Also said", in one row
  each, saying whose the sound is when the first meaning is not said so
  (*Nancy*, France), at most four and then "N more".
- [x] **Labels and sources** (D-431): "Common US", "American English",
  "Also heard", and "From its parts" are not shown; the sources in a
  sheet, opened by a button beside each card's star and from its long
  press (D-439, which took the place of a switch in Settings), so that
  each entry still links to its article; the AI's marks always shown.
- [x] **Possessives** typed without an apostrophe show again when they are
  another word, said as their base makes them (*karens*: Karen's); those
  that only repeat the word, and the odd ones out (*months'*, mɑnθs),
  leave the dictionary (it changes D-424).
- [x] **Notes in plain words:** "strong form" reads "when stressed",
  "prevocalic" "before vowels"; *the* has the override list's order and
  notes (D-438); a surname no longer carries its word's hint (*Bass*,
  "fish").
- [x] The texts that describe the old cards corrected: `PRIVACY.md`, and
  `docs/release.md`'s listing, notes for App Review, and recording script
  (nothing is sent).
- [x] The dictionary rebuilt, the 20,000 most popular searches compared
  with today's, and every difference intended.

**Tests:** the split of a word by its answer, and a word of one meaning
left whole; schema 3; an old favorite's copy; the review's check at its
pass mark; which labels show; whose a sound is; the tags' names, shown
and spoken; a word's uses beside its tag, on one line, and the article
that explains one; the tag's color, with no fill; the one bold text; the privacy
manifest, which declares nothing; a planted fault for the review's data.

**Decisions:** settled in planning on December 22, 2026: D-430 to D-432,
and in a second pass that day D-437 and D-438 (O-254, O-255); O-253's
other rules wait for M31. The agent's own choices, which the owner can
overturn before the start: "Also heard" and "From its parts" go too; the
"Checked" mark shows with the sources; "Sources" in the long press; four
other sounds, then "N more", with the original-language ones always
shown; a guess without a "Word" tag; notes in plain words; a person's
years only in the full list; the possessives as above. On seeing the
cards the owner asked for a Sources button in place of the switch, short
and outlined tags, and one bold text (D-439 to D-441).

**Setup:** none before the start. At the end the owner's iPhone, unlocked
and connected, for the test build. The agent runs the 18 batches on the
owner's subscription, about 1.1 million tokens.

**Manual verification:** on the phone: *affect*, *bow*, *bass*, *lead*,
*read*, *koch*, *lebron*, *nancy*, *croissant*, *the*, *geralt*,
*blorpington*, *karens*; the book beside the star, and Sources in the long
press; a star on each card of *affect*, then Favorites; the largest text
size, dark appearance, and VoiceOver's headings; the Timing check
(P-DEV-3, -4).

**Done:** the review split 1,419 words and left 2,043 whole, with 188 of
190 hidden lines right; two words (*eh*, *bowing*) wait to be asked
again. Of the 20,000 most popular searches 51 begin with another sound,
247 have more cards, and none lost a sound. The noun and verb labels
agree with a private reference dictionary on 266 of 390 words (246
before); the first sound is right for 365 of the evaluation set's 430,
as before. The phone checks are the owner's.

**Exit:** the boxes of §2.3.

### M31 — The full AI review

**Goal:** every spelling has been looked at by the AI once: those with
several meanings begin with the right one, wrong contexts are corrected,
what the AI wrote about an entry is confirmed by a source or marked, the
missing words are in, and it is known how wrong the pronunciations are,
by category and by source.

**Spec:** `02` §1; `03` §5 (REQ-RSP-5, table 5.2); `05` §1, §4, §4.1,
§4.2, §5 (REQ-REV, REQ-MRG-3, REQ-CAT-4, REQ-IDX-3, -5); `06` §3, §5, §9
(REQ-UI-10, -11, -14, -17, -19, -27); `07` §1 (REQ-FLOW-4); `08` §2, §3
(REQ-GEN-1, REQ-EVAL); `09` §2; D-433 to D-435, D-442 to D-447; P-REV,
P-GEN-5. The rules change when the milestone begins.

| Checked | What happens |
|---|---|
| Which card, which sound of a card, and which person or place comes first | corrected, when two reviewers agree |
| Category, part of speech, series, description; a meaning on the wrong card, or that the spelling does not have | corrected, when two reviewers agree |
| A description that the AI wrote (20,157), and the new explainers | on the web (D-444): confirmed, its "(AI)" goes; wrong, corrected from the source, when two reviewers agree; nothing found, it keeps the mark |
| A well-known meaning that is missing | added with an AI sound, marked as one, when two reviewers agree |
| A use of a word that is said its own way, without an explainer (*address*, noun and verb) | a few words written for it (D-442), from Wiktionary's definitions |
| A pronunciation | measured; a doubtful one is left out or replaced when two reviewers agree (D-454; at first only listed) |

- [x] The rules above rewritten, and `CLAUDE.md` shortened: its milestone
  history moves to `docs/history.md`, since it goes into every batch.
- [x] **The "th" of *this*** written th with a line under it (D-443), on
  cards and in Favorites; in copied text the letters alone. Done first,
  with a picture for the owner. After the pilot also the vowel of *my*,
  written ī in place of y and eye (D-451).
- [x] `compare`: how near our pronunciations are to the two private
  reference dictionaries that the owner holds, outside the repository
  (D-434, D-445): the first sound, the best sound, the noun and verb
  cards, by category and source, and the words on which both references
  differ from us. Totals only are kept in the project; the words, and the
  table of each reference's symbols, stay beside the references. They are
  never shown to a reviewer, and no entry is changed to match them.
- [x] `review` gains three lists. `order`: a spelling's cards as the app
  makes them, shuffled, with everything they name. `say`: a spelling and
  its context alone, for which the reviewer writes the pronunciation
  without seeing ours, and the code measures the distance. `contexts`: a
  description the AI wrote, with what Wikipedia and Wiktionary say. Hidden
  lines in each batch; every proposed change asked again of a second
  reviewer, who is not told which version is today's.
- [x] **A pilot** of 24 batches: low and medium effort, small and large
  batches, our sound shown or not; scored on the hidden lines, the
  evaluation set, the private references, and, for the order, counts of
  how American books use a word and in how many languages Wikipedia
  writes about a person. With it, 2 batches of `contexts`, and 2 of the
  missing words, scored on the second reference (REQ-GEN-9). *Done on
  December 22, 2026, 34 batches with the second looks: low effort does as
  well as medium; the best-known person comes first for 69% of 62 shared
  names, 39% before; the missing words are 72% as the second reference;
  a blind reviewer notices half of the AI's wrong sounds.* Then a stop:
  the owner sees 50 results, the measured usage, the score of the missing
  words, and how many wrong AI sounds the blind reviewer finds, which says
  what stage C is worth.
- [x] **The AI's descriptions** (D-444): `fetch` asks Wikipedia for the
  20,157 titles, 50 a request, and for the pages of several meanings they
  lead to (about 460 requests); 101 batches compare; what they leave open,
  about 3,000, gets a web search each, by an agent whose only tools are
  the search and writing its answers. The link that settled each is kept.
  *Done December 23, 2026: 18,558 confirmed, 118 corrected, 1,479 left
  marked, about 1,400 of them because the session's 4,000 searches were
  used up; the box below goes on with them.*
- [x] **Stage A,** the 59,931 spellings with several meanings or sounds
  (300 batches): the order applied over the basic rules, which decide
  only what no review covers, and no longer who is famous (D-447); the
  dictionary rebuilt; the 20,000 most popular searches compared; the
  owner sees 50 (shown at the end of the whole review instead, since
  stage C took 20 minutes).
- [x] **An explainer for every use** of a word split by its parts of
  speech (D-442), in stage A: 1,386 of the 1,419 words lack one for some
  use. A few words, written by the reviewer from Wiktionary's definitions
  where no source gives one; the source's own stay (*bass*, "fish").
- [x] **The missing words in real use** (D-446): the 12,850 of the word
  frequency list, or of both references, that Wiktionary has too (65
  batches), answered as bulk answers are. A word that only the AI answers
  give and the frequency list lacks stays out of the key list.
- [x] **Stage B,** the 49,877 with one meaning that are popular or that
  the AI described (100 batches), and **stage C,** the other 575,186
  (1,151 batches), in groups of about 96, each checked and committed, so
  that the run can stop after any group.
- [x] **The other missing words** (D-446), about 36,000 that one reference
  and Wiktionary have (180 batches), and the missing meanings.
- [x] The report: how wrong, by category, source, and popularity, how far
  the reviewer can be trusted, and the list of doubtful pronunciations,
  for the owner to decide on: first those that both references say
  otherwise than any sound we show, most popular first.
- [x] The last build, the evaluation and `compare` again, and the budgets.
  *On the owner's iPhone, December 23, 2026: suggestions p95 12.49, 12.88,
  and 13.25 ms of 16 in three rounds, with 551,348 keys listed.*
- [x] **The doubtful pronunciations** (D-454, REQ-REV-15), at the owner's
  word after the large run ("install phone and finish searches and fix
  doubtful or wrong"): asked of a second reviewer in a new list,
  `sounds`, after a pilot on 1,400 of them scored on the private
  references. *Done December 23, 2026: 20,338 asked in 102 batches, 1,015
  of 1,020 hidden lines right; 5,885 replaced, 1,298 left out, 13,117
  found right. Where the second reference has the word, 271 changes are
  for the better and 24 for the worse.*
- [x] **The rest of the descriptions** (D-453): those not searched yet,
  and the 1,700 that the review itself had written, against Wikipedia and
  then by a web search. *Done December 23, 2026: every one asked;
  21,461 confirmed in all, 141 corrected, and 254 keep their "(AI)".*

**Done when:** every spelling is reviewed or listed as not; the first
pronunciation is right for at least 365 of the evaluation set's 430 items,
as today; the first sound matches each private reference more often than
today, 85.5% and 81.3% by rough scripts, of at most 91.0% and 86.3% that
order alone can give; at least 90% of the hidden lines are right; the file
is within P-DEV-5 (about 144 of 150 MB expected), and suggestions within
P-DEV-3 on the phone.

**Tests:** the underlined letters, in a respelling, on a card, in
Favorites, and gone from copied text; a line as the app shows it; the
order applied, for a query with and without a capital; a spelling no
review covers; an answer whose line has changed; two reviewers who
disagree; a description confirmed, corrected, and left open, and one
changed since it was confirmed; a link that is none; a rare word of the
AI's, found by its beginning and not in the key list; the measure's
classes; a reference's partial forms and half-given phrases; no line of a
private reference in a tracked file.

**Decisions:** settled in planning on December 22, 2026: D-433 to D-435,
D-442 on seeing M30's cards, and D-443 to D-447 in a second pass that
evening (O-253, O-257 to O-260). None is open.
The agent's own choices, which the owner can overturn before the start:
two reviewers for each change; shuffled lines; the pronunciation written
blind; a confirmed description keeps the AI's words, and a disputed place
its neutral ones; no legend for the underlined th; the words added here
measured, not reviewed again; for stage C only what differs from ours kept
in git, and one commit for each group (an exception to D-322).

**Setup:** the owner's: Claude Code's limit of 200 web searches a session
raised for this project; 50 results, the usage, and the two scores after
the pilot; 50 after stage A; the iPhone connected at the end. The agent's:
about 460 small requests to Wikipedia, 100 to Wikidata, and 40 to Google
Books' word counts, and about 3,000 web searches.

**Manual verification:** on the phone: *the*, *with*, *mouth*, *geralt*,
*address*, *lebron*, *mahler*, *assad*, *amor*, *live*, *object*, *hdmi*,
*weezer*, and ten searches of the owner's own; the Timing check.

**Exit:** the boxes of §2.3.

### R7 — Review: the cards and the AI review (M30, M31)

Per §4, over everything M30 and M31 touched and whatever it reaches, then
the build on the owner's iPhone. Special attention: popular searches whose
order got worse, two cards that read the same, a category or description
the review changed wrongly, a description whose "(AI)" went on a page about
something else, and anything of a private reference in the repository.

- [x] `docs/reviews/R7.md` written and presented
- [x] Approved fixes made with regression tests; the gate green

### M22 — Release

**Goal:** version 1 in the App Store, and the dictionary public. It waits
for M30, M31, and R7 (D-435), not for M32 (D-478); its screenshots and
its notes for App Review are then made again.

**Spec:** `09` §1 to §4 (REQ-LIC-2, -3, -4; REQ-PRIV-1, -4; REQ-SEC-1);
REQ-DEV-9; REQ-DB-8; REQ-SRC-2; REQ-GEN-10; REQ-PROD-10, -12; REQ-UI-24,
-32; P-DEV-3 to -6; P-FB-4; A-17; D-66, D-121, D-210, D-313, D-355,
D-356, D-368 to D-377.

- [ ] Every row of `09` §2 met: the license and notice texts on the
  Licenses screen, and the credits on Data sources (REQ-LIC-4).
- [x] The privacy policy written, published with the repository as
  `PRIVACY.md` at its root, the address About links to, naming the
  repository's issues as the contact (REQ-PRIV-4, D-250, D-374).
- [x] The dictionary file attached to the GitHub release `v1.0`, where
  Data sources links (`releases/latest`), so that downloads do not
  count against Git LFS's monthly limit (REQ-LIC-3, D-250, D-377).
- [ ] Every chunk of version 1's run accepted (D-313, REQ-GEN-10), and
  the final build, with all of them, committed. Every raw input behind
  it is kept in iCloud Drive (REQ-SRC-2, D-66, D-370).
- [x] The Timing check, a Debug-only row in Settings, and the lookup's
  time on the Debug lines, with the benchmark's searches moved into
  `PronounceFlow` for the Mac and the phone (REQ-UI-32, REQ-UI-24,
  D-369).
- [x] The budgets measured on the final dictionary: the sizes on the
  Mac, the times on the owner's iPhone 16 Pro Max against D-368's
  stand-in limits (REQ-DEV-9, P-DEV-3 to -6).
- [x] The repository ready for the public: the icons saved without an
  alpha channel, with a gate test; `ITSAppUsesNonExemptEncryption` set
  to NO; the pipeline's User-Agent with the repository's URL (D-210);
  `README.md` for the public; `docs/release.md` with the listing, the
  questionnaires' answers, the budgets, and the reading of Apple's
  standard license (D-356); the `Claude-Session` rule in `CLAUDE.md`
  (D-373).
- [x] The history rewritten with git-filter-repo after a backup, the
  account name, the old bundle identifier, and the `Claude-Session`
  lines removed, the old branches deleted, and the commit IDs the
  documents cite updated (D-355, D-372, D-373, D-381).
- [x] The repository created, pushed, and made public, with the
  dictionary through Git LFS, before the submission (REQ-LIC-2, -3,
  D-377).
- [ ] The App Store: the screenshots (D-376), the listing with the age
  rating 9+ (D-371), the issues as support URL (D-374), free in every
  region but China mainland (D-375), the privacy label "Data Not
  Collected" (REQ-PRIV-4), and the build uploaded (D-377) and
  submitted.
- [ ] The notes for App Review and the description checked, number by
  number, against the build that is uploaded (R6-25).

**Decisions:** settled in planning on December 20, 2026: D-368 to D-377
(O-22, O-244 to O-251). O-1 was answered by D-327. While building, after
the owner's checks on the iPhone: D-378 (the source line), D-379 (no "…"
menu), D-380 (P-DEV-4 met on the stand-in, answering O-252), and D-381
(the bundle identifier and the repository's name).

**Setup:** the owner's: the app's record and listing in App Store
Connect, the screenshots' upload, the raw inputs copied to iCloud Drive
(D-370), screen recording and accessibility for computer use (D-376),
the EU trader answer (D-375), the check on TestFlight, and the
submission. The agent's, each at the owner's word: the history rewrite,
the repository, the push, making it public, the release, and the upload
(D-377).

**Manual verification:** the release build on the owner's phone, from
TestFlight, with R4's screen checks; the Timing check's figures on the
owner's iPhone 16 Pro Max; the public repository cloned fresh, with the
dictionary pulled; the release's dictionary downloaded.

**Exit:**

- [x] Decisions asked and recorded (§2.1)
- [x] `make check` green, output shown (§3)
- [ ] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [ ] Committed on `main`, and pushed at the owner's word
- [ ] Report given (§2.3)

### M32 — Names from around the world

**Goal:** whoever types *Cixin*, *Strapáč*, or *Wojciechowska* sees the
nearest an American can come to it, and under it how the name's own
language writes and says it. A name that the app already has shows its
native form too, where Wiktionary or Wikidata has one.

**Spec:** `00` P-DEV-5, P-GEN-2 to -5, P-REV-10; `03` §6 (REQ-IPA-9);
`04` §1 to §3 (REQ-ENT-3, -7, REQ-REC-1 to -3, REQ-DB-1, -2, -8); `05`
§2, §3, §4, §4.2, §6 (REQ-SRC-3, the Wiktionary importer, REQ-MRG-7,
REQ-REV-5, -7, -10, -15, REQ-OUT-1); `06` §3, §5, §7 (REQ-UI-11, -12,
-19, REQ-A11Y-1); `08` §2, §3 (REQ-GEN-1, -2, -4, -5, REQ-EVAL-1); `09`
§2; D-470 to D-478. The rules change when the milestone begins; until
then the spec describes the app as it is.

What the line under a name says, and an example of each:

| What is known | The line |
|---|---|
| A spelling and a sound | "Japanese (original) 高橋 ta̠ka̠ha̠ɕi", *Takahashi* |
| Several spellings | "Chinese (original) 魏, 韦 (韋), 伟 (偉)", *Wei*, each followed by its own sound where that is known, since they differ in tone |
| A sound; the spelling is the card's | "Polish (original) kɔˈval.t͡ʂɘk", *Kowalczyk*, as today |
| A spelling, and no sound that is sure | "Ukrainian (original) Лісогор", *Lisohor* |
| Neither | "Slovak name", *Strapáč* |

The names (D-470), each counted once:

| Names | Where they come from |
|---|---|
| 305,393 | Wikidata's items for names that someone bears; the app has nothing under that spelling |
| 71,716 | the names of people from countries for which Wikidata seldom records a family name (Indonesia, India, Nigeria, Thailand, Greece); two or more bearers each |
| 30,845 | Wiktionary only, in Latin letters |
| 30,421 | the titles of English Wikipedia's articles about people with articles in 10 or more Wikipedias |
| 26,224 | Wikidata's items for names; the app has the spelling only as something else (*Dieter*, *He*, *Jakub*) |
| 15,698 | given names, mostly Chinese, of people for whom Wikidata records only a family name; two or more bearers each |
| **480,297** | |

- [x] The rules of D-470 to D-478 written, and the size limit gone from
  the spec, the build, and its tests (D-471).
- [x] **The native form** (D-472 to D-474): a language, with a spelling,
  its traditional form, and a sound, each of which may be missing. It is
  stored (the record format, the entry, schema version 4), merged, and
  shown: one line for each language, a sound after the spelling it
  belongs to, and a spelling only where it differs from the card's in
  more than capitals. Japanese and Chinese characters are drawn as each
  writes them, Arabic and Hebrew keep their place in the line, and
  VoiceOver reads the spelling in its own language. A picture for the
  owner first: *Takahashi*, *Wei*, *Lisohor*, *Strapáč*, *Goncalves*,
  *Hakim*, *sushi*.
- [x] **The names the app has** (D-475), without the AI: Wiktionary's
  sections of other languages read for names, and native spellings with
  their bearers from a pinned answer of Wikidata. The AI then checks
  Wikidata's spellings, and two reviewers strike one out, since it has
  slips: *Rizwan* has راجہ, which is Raja.
- [x] **The list** `world-names` (D-470): `gaps` takes it from pinned
  answers of Wikidata and from Wiktionary's extract. Well-known people's
  names come first, then the most borne, then Wiktionary's; one line for
  each search key, in the spelling most of its bearers have. Left out are
  initials and names built from words the app has.
- [x] **The generator's instructions,** version 7, in the wording that
  planning tested: the nearest an American can come after hearing the
  name, with rules for the sounds and groups of consonants that English
  lacks; then the native form, its sound only when sure of it; none for
  an English name. `check-generated` checks the native form too: a
  language the system can name, that language's script, a Latin spelling
  with the line's own search key, and a sound that `03` §6 accepts.
- [x] **The pilot:** the 283 test names, in git with what each guide
  says, scored (D-477); chunks of 200 and of 400 lines compared in score,
  failures, and usage; and about 1,000 foreign names that two families
  give, asked twice, for the canaries. Its score starts the run or stops
  it. *196 of 283, under the 201 of P-GEN-11; 209 with the wording
  changed, and the owner then started the run.*
- [x] **The run:** 2,402 chunks of 200 lines, or half as many of 400,
  committed in groups, so that it can stop after any group and go on
  after the weekly limit. *2,440 chunks, 477,452 names; eight failed
  three times and are left out (`docs/history.md`).*
- [x] **The second look** (D-476): `say` for every new name (1,201
  chunks), asked for the nearest American form and not for what most
  Americans say, which gave *Goncalves* its gohn-KAHL-vehs; `sounds` for
  the names where the two are two or more sounds apart or stressed
  elsewhere (about 340); and `order` for the 26,224 spellings that gain a
  name beside what they are today (132).
- [x] **The older names that gain a native sound:** the 16,176 whose
  American form only the AI gave are asked again in the new wording (81
  chunks), and a second reviewer decides where the new one is far from
  ours, since beside the native sound a wrong one shows.
- [x] **The build:** the whole dictionary and the 20,000 most popular
  searches compared with today's, each change explained; the evaluation
  and `compare` again; the budgets; 100 new cards read, drawn at random. *374 of
  430 and 398, where the same count gave 373 and 397 before; Mac p95
  12.21 ms. The iPhone is timed when the owner has the build.*
- [x] Data Sources says in a sentence how these names were made
  (REQ-UI-19); `README.md`, `licenses/DATA.md`, `docs/history.md`, and
  `CLAUDE.md` follow.

**Done when:** every name of the list has an accepted answer or stands in
the report as failed; the first pronunciation is right for at least 379
of the evaluation set's 430 items, and for at least 397 when unstressed
vowels may differ a little, as today; no entry, sound, or first place of
today's dictionary is lost without a reason in the report; and
suggestions stay within P-DEV-3 on the phone (on the Mac, p95 12.36 ms
with 487,000 more names in a trial, 12.32 ms today).

**Tests:** a native form with every part, without its sound, without its
spelling, and with its language alone, through the record, the store, and
the card; a spelling that differs from the card's only in capitals; three
spellings of four, and one that fewer than a tenth of the bearers have; a
sound that stays with its spelling; a traditional form, and one that is
the same; a Japanese name left as Japan writes it; the AI's native form
beside a source's; a name with four languages; the rule of D-475 on
*Nguyen*, *Martin*, and *Robert*, whose "Germanic" is not German; a wrong
script, a language the system cannot name, and a Latin spelling of
another name, each refused; a name whose spelling is only a word today,
and one that has a `name` entry; an initial; a built name; an accepted
review answer that a native form leaves in force; a line with Arabic; the
VoiceOver text; copied text unchanged; a build of any size.

**Decisions:** settled in planning on December 24, 2026: D-470 to D-478
(O-277 to O-287); D-479 to D-484 followed while it was built. O-288 and
O-289, two marks that a native form may not hold yet, wait for R8.
The agent's own choices, which the owner can overturn before the start:
Wikidata (CC0), until now a source of lists and descriptions, also gives
native spellings, and Wikipedia's titles also give names; one card for
spellings that differ only in accents (*Böck* and *Bock*), under the one
most bearers have; what Wiktionary and Wikidata say of a native form
before what the AI says, whose own counts only where they name no other
language; at most three languages on a card, the one with the most
bearers first; three checks beyond D-476's, about 360 batches that the
questions did not count: Wikidata's spellings, the order of the 26,224
spellings, and the older names asked again; new names found when typed
whole or by their beginning, not through a typo, as rare AI-only names
are today (REQ-IDX-5); canaries that the generator got right twice in the
pilot, since with three in four right more than a third of the good
chunks would be rejected (REQ-GEN-2); chunks committed in groups, an
exception to D-322; and a fix that version 1.0 needs meanwhile built from
the tag `v1.0`.

**Setup:** the owner's: the subscription's usage, about 4,300 batches,
where December 23, 2026, the busiest day so far, had 2,340; the
picture of the native line looked at; the iPhone at the end; and, before a
release with this dictionary, the new raw inputs copied to iCloud Drive
(D-370). The agent's: about ten questions to QLever, a public service
that answers from Wikidata's data, about 700 MB in all.

**Manual verification:** on the phone: *Cixin*, *Droupadi*, *Strapáč* and
*strapac*, *Wojciechowska*, *Takahashi*, *Wei*, *Lisohor*, *Hakim*,
*Nguyen*, *Dieter*, *he*, *Martin*, *Goncalves*, *sushi*, and ten names of
the owner's own; VoiceOver on *Takahashi*; the largest text size on
*Wei*; the Timing check.

**Not in this milestone:** typing a name in another script, and the names
that have no Latin spelling on Wikidata or Wiktionary; a card for each
accented spelling of one key; native forms written by the AI for the other
255,000 names of the app (D-475); hearing the native sound (D-334).

**Exit:** the boxes of §2.3.

### M33 — Chinese names, full names, and corrections

**Goal:** a Chinese name is said as Chinese has it, a full name is said as
it was typed, and the app no longer puts another name in the place of a
rare one. No name is added (the owner, December 24, 2026).

| Typed | Today | After |
|---|---|---|
| *Ci* | see-Ī | TSUH |
| *Cao Cao* | Río Caonillas | TSOW TSOW |
| *su shi* | sushi | SOO SHUR |
| *Liu Bang* | LOO BANG | LYOH BAHNG |
| *Wang* | WANG | WAHNG, also WANG |
| *John Kerry* | John Kerr | JAHN KAIR-ee, "Did you mean John Kerr" |
| *Park Chan-wook* | a guess | said from *Park*, *Chan*, and *wook* |
| *Ludwig II of Bavaria* | LUUD-wig EE-ee UV … | LUUD-wig thuh SEK-uhnd uv … |
| *Balgyn* | Balwyn | a guess for *Balgyn*, "Did you mean Balwyn" |
| *Dubois* | doob-WAH | doo-BWAH |

**Spec:** `00` §3, P-CONF, P-SRCH-5, P-WF, P-MRG; `02` §2; `03` §2, §3, §4,
§7 (REQ-IPA-7, REQ-CONV, REQ-SYL-3, -4); `05` §2, §4 (REQ-SRC-1, REQ-MRG);
`07` §1 to §3 (REQ-FLOW-3 to -5, REQ-SRCH-4, REQ-WF-5); `08` §2 (`gaps`);
`09` §2; D-485 to D-492. The rules change when the milestone begins; until
then the spec describes the app as it is.

- [x] The rules written: the table of pinyin syllables in `03` §3, the
  names it says in `05` §4, the order of the lookup for several words, and
  the names built from their words in `07`, with their values in `00`.
- [x] **The cut** (D-492): a mark that a source puts right before ts, dz,
  or a consonant with w or y stays there and opens the syllable, which
  gives no consonant to the one before. The review's answers stay in force
  though a mark moves.
- [x] **The table** (D-485, D-486) in `PronounceKit`: the syllables of a
  spelling, as many as its Chinese characters where they are known, and
  their sound with its stress.
- [x] **The names** (D-485, D-487) in the pipeline, after the review's
  answers: the source `pinyin`, "Pinyin rules"; the table's sound for each
  name with a Chinese form and each entry of `data/pinyin.tsv`, the list
  checked by hand; the AI's sound of them left out; which sound is first,
  by the Census's share of Asian bearers and the hand list for names that
  other languages share; the plain mistakes on the drop list, each row in
  the report.
- [x] **Names built from their words** (D-488, D-491): Chinese names by
  the table, hyphenated words split, numerals as ranks, and little words
  without stress.
- [x] **The order for several words** (D-489): the entry named just so;
  a slip in a phrase; the name as typed, with entries that have its words
  after it; then as today.
- [x] **Corrections** (D-490): P-SRCH-5 for a common word or a tiny slip.
- [x] **An unknown word in pinyin** (D-488), said by the table before the
  small model is asked, marked as a guess. `gaps` decides what is missing
  as the app does.
- [x] **The build:** the whole dictionary, the 20,000 most popular
  searches, 7,585 well-known people, slips in common words and phrases, the
  evaluation, and `compare`, each before and after, every change explained;
  the budgets of P-DEV on the Mac.
- [x] Data Sources, `licenses/DATA.md`, `docs/history.md`, `README.md`,
  `TODO.md`, and `CLAUDE.md` follow.

**Done when:** each of the 16,509 names that can be read as pinyin, and
each entry of the list, has the table's sound, first or, where D-487 says
so, second; the first sound is right for at least 374 of the evaluation
set's 430, and for at least 398 when unstressed vowels may differ a
little, as today; no first card of the 20,000 most popular searches
changes without a reason from D-485 to D-492; of the well-known people, none
shows someone or something else before the name typed, but for those the
report lists; and as many slips in common words are corrected as today.

**Tests:** the table against `03`'s, all 410 syllables; one, two, and three
syllables, an open uh before others, *Yuan* and *Yue*; an apostrophe, and a
spelling that can be split in two ways; *Hsien*, which is not pinyin; a
name the AI said, one a dictionary says otherwise, one that both say the
same, *Long* and *Le*, and a listed word that has no Chinese form; the cut
on *Baoxiang*, *Baocai*, *Dubois*, *feng shui*, *walkway*, *dishwasher*, and
*million*, each normalized twice; a fingerprint that a moved mark leaves as
it was; *Liu Bang* typed both ways, "she ran", *Ben Chen*, *Lin Dan*, and a
Chinese name with an unknown word; *Park Chan-wook*, *ad-Din* beside
*add-in*, *mother-in-law's* alone; *Ludwig II of Bavaria*, *Malcolm X*,
*Charles V, Holy Roman Emperor*, "final fantasy vii"; *Al Gore* and *Ali
al-Rida*, *Kim Le*; *su shi* and *sushi*, *mac book*, *John Lee*, *Osman
I*; *peabody ma*, *peabody mass*, *peabdoy massach*; *Dorothy Sayers*,
*Franklin Roosevelt*, *Simon Bolivar*; "ice crean", "new yor", and
"Search instead" after each; *Balgyn*, *owrcester*, *adress*; *Zhenyi*,
*Shaquan*, *nixin*; and `gaps` on the same queries.

**Decisions:** settled in planning on December 24, 2026: D-485 to D-492
(O-291 to O-298). The agent's own choices, which the owner can overturn
before the start: what counts as named just so, which includes a town typed
with the start of its region and a person typed without a middle name; one
word with the same letters stays first (*MacBook* for "mac book") unless
every word is a Chinese name, the last is a numeral, or the one word is a
name that only the AI gives; a slip in a phrase is corrected when the right
word is about three times as common as the typed one; the table's sound,
where it is second, has the note "Chinese name"; an entry that only the
table and the AI give counts as an AI-only one does today; in small letters
a full name is Chinese only when some word of it is mainly a name; the
lists of little words and of numerals; *Malcolm X* and *Lil Nas X* keep
their letter; and this milestone goes before R8, which then reviews both.

**Setup:** none for the owner.

**Manual verification:** on the phone: *Ci*, *Wang*, *Chen*, *Long*, *Cao
Cao*, *su shi*, *sushi*, *liu bang*, *Zhuge Liang*, *Xuanzang*, *John Kerry*,
*John Lee*, *mac book*, *Franklin Roosevelt*, *peabody mass*, *Park
Chan-wook*, *Ludwig II of Bavaria*, *Malcolm X*, *Balgyn*, *owrcester*, *ice
crean*, *Dubois*, *feng shui*, and ten names of the owner's own; the Timing
check.

**Not in this milestone:** more names from any language; the sounds of
Korean, Thai, or Kazakh names; Chinese names in other spellings (*Hsien*,
*Leung*); the cut of about 24,000 names of other languages whose answers no
longer say where the mark stood.

**Exit:** the boxes of §2.3.

### M34 — Every missing name: the code and a pilot

**Goal:** the app can take every name that the world's people bear, and
a pilot shows how good the new names will be. Two faults go with it: a
surname on the card of a word, and a typo that is itself a rare name.
The names themselves come with M35, after the review (D-500).

| Typed | Today | After |
|---|---|---|
| *yang* | one card, YANG, for the word and the surname | the word, YANG, then the surname, YAHNG, also YANG |
| *villa* | one card, VIL-uh | the word, then the surname, VEE-uh, also VIL-uh |
| *wiliam* | the rare name *Wiliam* alone | *Wiliam*, with "Did you mean William?" above it |
| *Nguyễn* | its sound in Huế | its sound in Hanoi, [ŋwiən˦ˀ˥] |
| *Khwarizmi*, *Nasywa* | a guess | the AI's answer, with the native form |
| *Karl Marx* | built from its two words | his entry: the sound of the whole name, and who he is |

The last two rows hold in M34 for the names of the pilot, and for all
others after M35.

What is missing, counted in planning (the lists and scripts are in
`data/work/m34/` on the owner's Mac, outside git):

| Names borne mostly | by someone with a Wikipedia article | by 2 or more people | by one person | no bearer known | To ask |
|---|---|---|---|---|---|
| outside the West | 208,854 | 936,485 | 1,070,724 | 1,333 | 2,217,396 |
| in a country no source gives | 73,059 | 259,779 | 1,480,457 | 46,310 | 1,859,605 |
| in the West and Latin America | 218,911 | 719,361 | 538,794 | | 1,477,066 |

Besides these, 28,580 names that only JMnedict has, 285,180 well-known
people without an entry (76,724 from outside the West), and 63,110 names
in pinyin, which M33's table says without the AI.

**Spec:** `00` §3, P-DEV-3, -6, P-GEN-1 to -5, -9, -11, -12, P-SRCH-5,
-11; `02` §2; `03` §6 (REQ-IPA-9); `04` §1 to §4 (REQ-REC-3, REQ-DB-1,
-2, REQ-READ-6); `05` §1 to §5 (REQ-SRC-1 to -3, REQ-IDX-5); `06` §3, §7
(REQ-UI-9, -19); `07` §1, §2 (REQ-FLOW-3); `08` §2, §3 (REQ-GEN-1 to -5,
-11, REQ-EVAL-1); `09` §2; D-494 to D-503. The rules change when the
milestone begins; until then the spec describes the app as it is.

- [x] The rules of D-494 to D-503 written, with their values in `00`.
- [x] **The card** (D-498): a surname or given name that has a card of
  its own stays on it, with all its sounds. *T'ang* stays with *Tang*.
- [x] **The hint** (D-497): a name that only the AI gives, one letter
  from a word or name at least ten times as common, is shown with "Did
  you mean …" above it.
- [x] **Three more marks in a native form** (D-499), and the names of
  Wiktionary that they give back their sound or spelling.
- [x] **A table for rare names,** schema version 5: one short row for
  each name that only the AI gives and that few people have, in place of
  an entry with its rows in five tables. Today's 521,560 move into it,
  which takes the file from 257 MB to about 170. They are found when
  typed whole; while typing, they are read only when fewer than eight
  other suggestions begin with the typed letters.
- [x] **The list of names** (D-494, D-496): pinned answers of Wikidata,
  a table made from OpenAlex's public files that keeps name words with
  their counts by country and nothing about any author, and JMnedict's
  Japanese names with their characters. Broken spellings, initials,
  names in pinyin, and names of one person one letter from a common word
  are left out. The well-known come first, then names of two or more
  people, then of one; the Western and Latin American ones come after
  all others, in the same order.
- [x] **The list of people** (D-495), each with Wikidata's description,
  as entries that suggestions find by their beginning. A person the app
  has under another spelling (*Dostoevsky*) gets no second entry.
- [x] **The instructions,** version 8: one for names and one for full
  names, answered in the short form `name|American|language|written|own`,
  with the bearers' country as a hint and "no name" as an answer.
  Planning's drafts are in `data/work/m34/models/`.
- [x] **The command for direct calls** (D-502): it starts `claude -p` for
  each chunk with the model of its list (D-501), no tools, and none of
  the project's files; checks each answer as `check-generated` does;
  asks again for lines that are missing or refused; reads from each call
  how much of the week's limit is used, and stops at the share it was
  given; and goes on where it stopped. The names reach the model as
  data, never as part of a command.
- [x] **Hidden names** for chunks of 500, and the mark a chunk must
  reach, set from the pilot so that a good chunk is hardly ever refused.
- [x] **The accepted answers in git,** in the short form, about 0.2 GB
  for the whole run where the present form would take 1 GB. A file that
  was checked once is known by its hash, so that the tests of
  `data/generated/` stay under a minute.
- [x] **The pilot:** the 283 test names; the 600 full names of planning,
  put in git with what the guide says; then 10,000 names from every
  group and region and 3,000 people. 50 names and 20 people drawn at
  random, with pictures of the new cards, go to the owner.
- [x] **A dictionary of full size** for a test: all names of the list
  with stand-in sounds, never committed, timed on the Mac and on the
  owner's iPhone before the large run. *Suggestions p95 12.8 to 13.1 ms
  on the Mac, and 15.91 ms of 16 on the iPhone (build 19, December 26,
  2026): it holds, with almost nothing to spare. Builds 15 to 18 lacked
  two of the Release build's settings and do not count.*
- [x] **The build:** the whole dictionary with the pilot's names. The
  20,000 most popular searches, slips in common words, the evaluation,
  and `compare`, each before and after, every change explained.
- [x] Data Sources, `licenses/`, `data/sources.json`, the `/generate`
  skill, `docs/history.md`, `README.md`, `TODO.md`, and `CLAUDE.md`
  follow.

**Done when:** Sonnet has at least 201 of the 283 test names right
(P-GEN-11; 212 to 218 in planning), and Opus at least 830 of the 1,304
words of the 600 full names (861 to 866); at most 2 of 100 lines of the
pilot are left without an answer after being asked again; the dictionary
of full size stays within P-DEV-3 and P-DEV-6 on the owner's iPhone; no
entry, sound, or first place of today's dictionary is lost without a
reason, and of the 20,000 most popular searches only those change that
D-497, D-498, or D-499 explains; the first sound is right for at least
374 of the evaluation set's 430, and for at least 398 when unstressed
vowels may differ a little, as today; and every one-letter slip that is
corrected today still leads to the right word, by itself or by the hint,
but where the name typed is itself almost as common.

**Tests:** the list: a name of one bearer, of two, and of someone with an
article; *SchrderMayra*, *Margatet*, an initial, a name in pinyin, one
the app has; a Japanese name with characters, one in katakana, and one of
no known kind; the order of the groups. The short form: every field, each
one missing, a wrong number of fields, "no name", a symbol of another
language in the American field, a native spelling in the wrong script, a
line answered twice, and an answer that ends after two lines. The
command, against a stand-in for `claude`: the model and effort of each
list, no tools, a name with quotes and a semicolon, missing lines asked
again, a stop at the share, at the limit, and at a failure, and going on
after each. The table: a round trip of every field, a rare name typed
whole, with accents, and by its beginning, eight others before it, one
with the key of an entry, and a file of schema 4 refused. A person with a
description, and one the app has under another spelling. The hint on
*wiliam* and *Zainib*, none for a name that a dictionary gives or whose
neighbor is less than ten times as common, and two that could be meant.
*yang*, *Yang*, *villa*, *T'ang*, and *vivat*. ˀ and both joiners in a
native form, and refused elsewhere. Data Sources with both new sources.

**Decisions:** settled in planning on December 25, 2026: D-494 to D-503
(O-288, O-289, O-299 to O-308). The agent's own choices, which the owner
can overturn before the start: the table for rare names, and that today's
move into it; rare names in suggestions only when fewer than eight
others fit, the better known first; calls of 500 names or 300 people, 40
at once, stopping at 80% of the week's limit unless told otherwise; ten
hidden names in a call; at most two countries as the hint; a line asked
three times in all, then left out and listed; "no name" left out and
listed; JMnedict's characters before the AI's, and none of its names in
katakana, which are foreign, or of no known kind; well-known people not
in the key list, so that it stays under 30 MB; the hint for today's
18,800 rare names one letter from a much more common word too; and the
older lists of `/generate` left with their subagents.

**Setup:** the owner's: the week's limit, 97% used when planning ended,
which starts again on Monday, December 28, 2026, at 20:00 PST; the 50
names, 20 people, and pictures looked at; and a test build with the
dictionary of full size on the iPhone, with the Timing check run once.
The agent's: OpenAlex's public files read once from its server, 74 GB in
about 40 minutes, keeping only the counts; about 50 questions to QLever,
1.9 GB; and JMnedict's file.

**Manual verification:** on the phone: *yang*, *Yang*, *villa*, *sun*,
*wiliam*, *jospeh*, *wrigth*, *Nguyễn*, *Khwarizmi*, *Nasywa*, *Karl
Marx*, and ten names of the owner's own; the Timing check.

**Not in this milestone:** the large run (M35); a second look at the new
names (D-503); the Russian list (D-496); typing a name in another
script; and hearing the native sound (D-334).

**Exit:** the boxes of §2.3.

### R8 — Review: names from around the world, full names, and every missing name (M32 to M34)

Per §4, over everything M32 to M34 touched and whatever it reaches, then
the last build on the owner's iPhone. It comes before the large run of
M35, so what it finds in how names are asked, checked, stored, or shown
is put right before millions of them are made (D-500). Special attention: a native form in the wrong
language or script, or on an English name; a sound beside a spelling it
does not belong to; an American form that does not fit the native one;
everyday words that now stand beside a name (*he*, *dieter*); lines too
long for a small iPhone or the largest text; the licenses and pinned
downloads of the new data; a name of another language that the table of
pinyin says; a query of several words that no longer finds its entry; the
command that starts another program with names from outside, and what it
does with an answer that is not one; a rare name that hides an entry, or
an entry that hides a rare name; a hint where none belongs; and what
JMnedict's license asks of every later update (D-496).

- [x] `docs/reviews/R8.md` written and presented: 45 findings, 13 of them large
- [x] Everyday words with their accents (D-508), built with the fixes: *café*,
  *fiancé*, *résumé* beside *resume*; every changed spelling listed, and no
  description, kind, or sound of theirs lost. *106 words have one now, and
  names have theirs as English text writes them (D-512); `build` lists each in
  `data/out/accents.tsv`*
- [x] Approved fixes made with regression tests; the gate green. *All but R8-34,
  which M35's planning takes; what the owner chose for R8-11 is built but for a
  part that contradicted itself, which the owner has since dropped (D-522)*
- [ ] After the owner's test, each at the owner's word: the push, the new
  build on TestFlight, and version 1.0's first update, with the numbers of its
  listing and the dictionary attached to a release (REQ-LIC-3)

**Decisions:** D-508 (O-310), settled in planning on December 28, 2026.

**Setup:** the owner's: test build 21 on the iPhone after the fixes, the
Timing check run once, and a list of searches tried, about 15 minutes. The
agent's, all confirmed: about five public pages on the licenses of JMnedict,
OpenAlex, and Wikidata read, and the newest JMnedict downloaded, 12 MB, before
the last build, since its license asks every update to carry it (D-496).

### M35 — Every missing name: the run

**Goal:** the 5,562,903 names and about 282,000 well-known people that
M34's pilot left are asked, and the dictionary holds them, on the phone
and on the Mac within their limits.

| Typed | Today | After |
|---|---|---|
| *Verdezoto*, *Yamukai* | a guess | the AI's answer, with the native form |
| "zainib" | corrected to *Zainab* | *Zainib*, with "Did you mean Zainab?" |
| "sergey lavrov" | from his two words, SAIR-gay LAV-rahv | *Sergey Lavrov*, ser-GAY lahv-RAWF, by Voice of America |
| "anne frank" | from her two words, then an asteroid | Anne Frank, and who she was |
| "albert e", typing | Albert Einstein second | Albert Einstein first |
| "michael jakson", typing | nothing | Michael Jackson |
| "barbara buhs" | BAR-bruh BUSS | the same, with "Did you mean Barbara Bush?" |
| "aldofo" | the rare name *Aldofo* | the same, with "Did you mean Adolfo?" |
| "lechitin", typing | *lecithin* fourth | *lecithin* first |

**Spec:** `00` P-SRCH-4, -7, -12, -13, P-GEN-13, P-DEV-3, -4, -6; `04` §3,
§4 (REQ-DB-5, -7, -11); `05` §1, §4, §5 (REQ-IDX-1 to -5); `07` §1, §2
(REQ-FLOW-3, -13, REQ-SRCH-2 to -4); `08` §2 (REQ-GEN-12, -14, -15);
D-494 to D-503, D-507, D-519 to D-521, D-523 to D-527. The rules change
as each part is built.

Planning tried on the Mac what was most likely to fail, all but the names
in batches (figures and trial code in `docs/prep/`, until the milestone is
done):

| | Today | In the trial |
|---|---|---|
| Suggestions at full size, p95, on the Mac | 13.3 ms | 3.9 ms, with D-507 and all the people in the key list |
| The walk over the keys alone, p95 | 12.4 ms | 1.0 ms, the same matches in 18,622 searches |
| The key list | 13.9 MB needed, 18.4 held | 26.8 MB with all the people, of 30 |
| `build`, peak memory | 18.7 GB | 16.5 GB with all the people in it |
| Three chunks of names by `ask` | | 1,500 answers, none missing, 29 of 30 hidden names close |

- [x] **The list of people** (D-523, D-526), first, since the run needs it:
  someone is left out only when the dictionary has the person, or a name
  or a myth of the very words; a numbered title is dropped for the
  question and kept in the context; a digit is no fault any more. The
  table `data/direct/same-people.tsv` names the 365 people whom a guide
  says under another spelling and the 103 whom the app has under their
  article's title, each pair read once more. Then both lists are written.
- [x] **The run** (D-527), by M34's command, from a folder of its own and
  a copy of the program, so that neither the gate nor a build disturbs
  it; it stops at 80% of the week's limit. In four parts: the people from
  outside the West and of unknown countries (about 280 calls), the names
  from there (8,230), the Western people (660), the Western and Latin
  American names (2,900). It can stop after any part. After the first
  hour the owner hears how much of the week a million names take. *Done:
  parts 1 to 3 on December 29, part 4 by API credits (D-532) and on the
  plan, at the owner's word up to 91% of the week (89% used)*
- [x] A look at 50 answers of each part as it is done, drawn at random,
  with the part's hidden names. (The plan had asked for each region of the
  world, but the hidden names have no country.)
- [x] The lines without an answer asked a last time, by a new option of
  `ask`, then listed in the report with those that the AI calls no name.
- [x] **A search several times faster:** once every edit is used up, the
  walk over the keys (`TypoWalk`) looks only at the few letters that go
  on with the query, and no longer at every key beside them. It has to
  give the matches it gives today.
- [x] **A letter typed two places from where it belongs** counts as one
  edit of cost 1.0 (D-507): in suggestions and corrections, in a phrase,
  and for the hint above a rare name (D-524).
- [x] **The well-known people in the search** (D-525): a popularity by the
  number of Wikipedias, all of them in the key list, whose room is
  reserved once, and the person's text for a key that a rare name has too.
- [x] **One card for a person in two spellings** (D-523), joined after the
  review, whose answers know an entry by its spelling.
- [x] **A build that fits the Mac:** what is read is freed as it goes
  (nothing drains an autorelease pool today, which costs 6 GB in
  Wiktionary's import alone); the names go through the same merge in
  batches and into `rare_name`, but for the about 80,000 that need an
  entry; the check of the written file reads one row at a time. With
  today's answers the file has to come out byte for byte.
- [x] Two faults that planning found: the well-known people wait for a
  second look by the review, 281,000 lines, though D-503 gives them none;
  and the gate's scan for secrets, two to four minutes today, would take
  twice as long with the new answers.
- [x] **The build:** the whole dictionary, compared with R8's as R8
  compared its own; the budgets on the Mac and the owner's iPhone; 100
  new cards read. The file is committed at most three times, since each
  version takes about 0.6 GB of the 10 that Git LFS gives, 4.3 of them
  used.
- [x] Data Sources, `licenses/DATA.md`, `docs/history.md`, `README.md`,
  `TODO.md`, and `CLAUDE.md` follow.

**Done when:** every name and person of the lists has an accepted answer
or stands in the report with the reason; the hidden names of the whole
run are right as often as in the pilot (195 of 200 names, 66 of 100
people), within 3 of 100; nothing that R8's dictionary had is lost without
a reason; the evaluation's figures are at least R8's (383 of 430);
"albert e", "michael j", "john st", and "serena" suggest the best known
first; and P-DEV-3, -4, and -6 hold on the owner's iPhone.

**Tests:** those of M34, on the full data; the report's counts against
the lists. The list: Anne Frank, Xavi Hernández, Jesus Christ, *Sting*, 50
Cent, Arthur Wellesley, a date in a label, both spellings of Lavrov. The
walk against the plain reference of the matcher's tests, for prefixes and
whole keys, with 0 to 2 edits, letters of several bytes, and a cancelled
task. D-507's cost at a word's beginning, middle, and end, in three
letters, beside a swap, in a phrase, and above a rare name; none for a
word typed right. A person's popularity at 9, 10, 100, and 336
Wikipedias, without a number, and never the 110 of a common word; *Karl
Marx* beside *Karlmarx*, and *Hanfei*, a name of its own. One card for
Lavrov, found by both spellings, with his sound once; two entries of a
guide for one person; a pair whose entry is gone, which stops the build.
The batches: the same file with one batch, with many, and without any; a
name with two keys, one that shares its key with a person, and one with a
Chinese form. The last asking: an answered name is not asked again. A
person gets no line of `say`.

**Decisions:** settled in planning on December 29, 2026: D-523 to D-527
(O-312 to O-315). The agent's own choices, which the owner can overturn:
the popularity 64 + 30 × log10(n ÷ 10) for n Wikipedias, at most 109, so
that no person counts as a common word; in the text index the people whom
only the AI says after the others, best known first; no person of several
words as a hint above a name of one; "bruce lee" shows his card, then the
rare name *Brucelee*; and batches of names on several cores.

**Setup:** the owner's: about half of one week's limit (6% used when
planning ended; the week starts again on January 4, 2027, at 20:00 PST),
the Mac on power, awake, and online for about 8 hours, the iPhone at the
end, and, before a release with this dictionary, the new raw inputs copied
to iCloud Drive (D-370). The agent's: about 12,100 calls, 294 hours one
after another, 7.4 hours with 40 at once, worth about $2,530 at list
price.

**Manual verification:** on the phone: ten names of the owner's own from
each part of the world, *Khwarizmi*, *Verdezoto*, *Yamukai*, *Zainib*,
*wrigth*, *aldofo*, *lechitin*, *Karl Marx*, *Lionel Messi*, *Mother
Teresa*, *Abebe Bikila*, "sergey lavrov" and "sergei lavrov", "anne
frank", "duke of wellington"; typed slowly, "albert e", "michael j", and
"michael jakson"; the Timing check; and the app's size in Settings.

**Not in this milestone:** a second look at the new names (D-503); the
well-known people of one word who have an entry of that word (*Sting*);
and new code, but for the boxes above and what the run shows to be wrong.

**Exit:** the boxes of §2.3.

### M23 — Bring your own key for AI answers (after version 1)

**Goal:** a user who has their own key for OpenAI, Anthropic (Claude),
or Google (Gemini) can have that service answer a word the dictionary
lacks, with the model and effort they choose (D-71).

**Spec:** D-71; O-30. Not written yet: this milestone first writes and
gets approved the rules it changes, which version 1 keeps as they are.
They include D-28 and D-49 (no model call from the app beyond the
phone), REQ-ARCH-4 and REQ-PRIV-3 (no network request of the app's
own), REQ-PRIV-2 (what the user types stays on the phone), REQ-PRIV-4
(the privacy label), REQ-SEC-1 (no secret in the app), REQ-USR-5 (no
stored setting), and `07` §4 (the engines).

- [ ] The spec for the feature written and approved by the owner:
  - which providers, models, and efforts are offered, and the defaults;
  - how a key is entered, checked, kept, and removed;
  - when a lookup reaches the service, and how its answer is labeled and
    combined with the on-phone guesses (REQ-FB-6);
  - what the privacy policy and the App Store label say.
- [ ] One engine for each provider in `PronounceFallback`, behind the
  one interface of REQ-FB-1. Answers are checked by `08` §1 (REQ-ANS),
  with a time limit and the retry rule of REQ-FB-9.
- [ ] Settings: add, check, and remove a key for each provider, and
  choose its model and effort.
- [ ] The key kept only in the Keychain, never logged, and never in the
  repository.
- [ ] The privacy policy and the App Store label updated.

**Tests:** each engine against a stub of the network layer, since the
gate makes no network request (REQ-DEV-5):
- a valid answer, accepted;
- an invalid answer, discarded;
- an error, a timeout, a refusal, and a missing key, each giving
  nothing;
- the key never in a log.

A flow test below the screen (D-59): a word the dictionary lacks,
answered by a stub of a key-based engine and shown with its label.

**Decisions:** the providers and models offered; the default model and
effort; whether answers are saved (REQ-SAVE); the label shown; O-30
(speech with the same key).

**Setup:** the owner's own key for each provider, to check by hand. The
owner pays for its use.

**Manual verification:** on the phone, add a real key, look up a word
the dictionary lacks, and see the answer with its label; then remove the
key and see the lookup fall back to the on-phone guesses.

**Exit:**

- [ ] Decisions asked and recorded (§2.1)
- [ ] `make check` green, output shown (§3)
- [ ] `PLAN.md`, `CLAUDE.md`, and `OPEN_QUESTIONS.md` updated
- [ ] Committed on `main`, and pushed at the owner's word
- [ ] Report given (§2.3)

### R5 — Review: bring your own key (M23)

Per §4, over everything M23 touched and whatever it reaches. Special
attention: how the key is kept, that it never reaches a log or the
repository, what leaves the phone and when, that answers from a service
pass the same checks as every other answer, and the privacy policy
against the code.

- [ ] Whole codebase reviewed against the §4.1 checklist
- [ ] `docs/reviews/R5.md` written and presented; spec problems added
  to `OPEN_QUESTIONS.md`
- [ ] Small findings fixed with regression tests after the go-ahead
  (except any rejected)
- [ ] Each large finding asked about; approved fixes made
- [ ] `make check` green, each finding's outcome recorded, committed
  (`R5: review fixes`)

## 7. Coverage map (spec → milestone)

| Spec | Milestones |
|---|---|
| `00` parameters | each in the milestone that first uses it; the provisional ones settled in M19 |
| REQ-PROD-1 to -12 | the product as a whole: M2 and M8 (-1), M5 to M12 (-2, -11), M3 and M8 (-3), M9 (-4), M6 and M8 (-5), M8, M13, and M16 (-6), M13 and M14 (-7), M16 and M17 (-8), M15, M21, and M25 (-9), M8 and M22 (-10), M15 and M22 (-12), M32 (-4), M34 and M35 (-4) |
| REQ-ARCH-1 to -7 | M0 (-1, -3, -5), M2 (-1, -6), M4 (-6, as does each new package), M8 (-4, -5), M17 (-7); -2 in every milestone and review |
| REQ-DEV-1 to -10 | M0 (-1 to -7, -10), M7 (-8), M12 (-9), M13 (-9), M22 (-9), M32 (-9, no size limit, D-471) |
| REQ-KEY, REQ-IPA, REQ-SYL, REQ-RSP | M2; M10 (P-KEY-2's ʻokina, D-164); M14 (REQ-IPA-10 for built pronunciations, D-243); M31 (REQ-RSP-5, D-443, D-451); R7 (REQ-IPA-11, D-459); M32 (REQ-IPA-9, D-472); M33 (REQ-IPA-7, REQ-SYL-3, -4, D-492); M34 (REQ-IPA-9, D-499) |
| REQ-SPK-1 to -3 | M25 |
| REQ-CONV-1 to -7 | M3 (-1 to -3), M9 (-1), M10 (-1, -4), M11 (-5, -6), M33 (-7, the table of pinyin, D-485, D-486) |
| REQ-ENT-1 to -9, REQ-REC-1 to -3 | M3; M26 (REQ-ENT-1, -2, -9); M4 (-3, the references of D-92); M10 (REQ-REC-2, -3: the field `ref` and format characters, D-158, D-164); M30 (REQ-ENT-1, -2, -5); R7 (REQ-ENT-2, D-458); M32 (REQ-ENT-3, -7, REQ-REC-1 to -3, the native form); M34 (REQ-REC-3, D-499) |
| REQ-DB-1 to -10 | M4 (-1 to -7, -10), M7 (-7, -8, -9), M8 (-3), M10 (-10), M12 (-8), M22 (-8), M30 (-1, -2, schema version 3), M32 (-1, -2, schema version 4; -8, D-471), M34 (-1, -2, schema version 5), M35 (-5, D-525) |
| REQ-READ-1 to -6 | M4 (-1 to -5), M13 (-6, D-235), M34 (-6, the rare names) |
| REQ-USR-1 to -7 | M15 (-1 to -7), M16 (-3), M30 (-2, -5), R7 (-2, D-463) |
| REQ-PIPE-1 to -4 | M5 (-1, -3, -4), M7 (-2, -3), M11 (-1) |
| REQ-SRC-1 to -4 | M5 (-1 to -4), M1 (-2, -4), M7 (-1), M9 (-1), M10 (-1, -2, -4), M11 (-1, -2), M20 (-1), M22 (-2), M32 (-1, -3, native spellings from Wikidata), M33 (-1, the source `pinyin`), M34 (-1 to -3, OpenAlex and JMnedict, D-496) |
| REQ-IMP-1 to -5 | M5 (-1 to -3), M6 (-5), M7 (-2), M10 (-4), M11 (-4) |
| REQ-MRG-1 to -14, REQ-IDX-1 to -5 | M6; M26 (REQ-MRG-11, -12; REQ-IDX-1 to -3), M27 (REQ-IDX-5); M10 (REQ-MRG-2, references, D-158); M13 (REQ-IDX-4, D-238); R2 (REQ-MRG-10, D-188); R4 (REQ-MRG-3, D-360; REQ-IDX-3, D-362; REQ-IDX-4, D-363); M31 (REQ-MRG-3, REQ-IDX-3, -5); R7 (REQ-MRG-6 to -8, REQ-IDX-4, D-457, D-459); M32 (REQ-MRG-7); M33 (REQ-MRG-3, -10, the Chinese names, D-487); M34 (REQ-IDX-5, the rare names and well-known people), M35 (REQ-IDX-1 to -5, D-523, D-525) |
| REQ-OUT-1 to -4 | M7 (-1 to -4), M9 (-3), M10 (-2, the infobox kinds), M12 (-1, -2), M32 (-1, D-471) |
| REQ-UI-1 to -32 | M8 (-1, -2, -4, -5, -8 to -12, -16, -23), M10 (-11, -13), M12 (-12), M13 (-3, -6, -24), M14 (-12, -15), M15 (-1, -7, -13, -14, -17 to -20), M16 (-12, -16), M21 (-3, -4, -25 to -27), M1 (-21; -22 removed by D-70), M25 (-17, -21, -22 back by D-333, -28 to -31), M22 (-24, -32), M30 (-9 to -15, -17 to -19, -27), M31 (-10, -11, -14, -17, -19, -27), R7 (-9, -11, -14, D-463, D-464), M32 (-11, -12, -19, D-472 to D-474), M34 (-9, D-498; -19) |
| REQ-A11Y-1 to -4 | M8 (-1 to -3), and built into each app milestone after it; M21 (-1 to -4), checked as a whole; M25 (-1, -2, -4, the Listen button); M32 (-1, a native spelling) |
| REQ-UITEST-1 to -6 (`06` §8, flow tests 1 to 6) | M8 (1), M14 (2), M16 (3), M15 (4), M17 (5), M25 (6) |
| REQ-FLOW-1 to -13 | M8 (-1, -2, -4, -7, -8), M14 (-3, -5, -6), M16 (-7), M26 (-9), R6 (-10), R7 (-4, D-460), M33 (-3, -5, -11 to -13, D-489), M34 (-3, D-497), M35 (-3, -13, D-524) |
| REQ-SRCH-1 to -5 | M13 (-1, -2, -3, -5), M14 (-4), M33 (-4, D-490), M35 (-2 to -4, D-507, D-525) |
| REQ-WF-1 to -9 | M14; M30 (-1, -3); R7 (-3); M33 (-5, -7 to -9, D-488, D-491) |
| REQ-FB-1 to -11 | M16 (-1, -2, -5, -7, -9), M17 (-3, -5, -6, -8, -10, -11), M19 (-10); -4 was removed by D-49 |
| REQ-SAVE-1 to -3 | M16 (-1 to -3), M17 (-2) |
| REQ-ANS-1 to -6 | M16 (-1 to -5), M20 (-6) |
| REQ-CAT-1 to -8 | M28; M29 (-7); R6 (D-415, D-421, D-423, D-425) |
| REQ-REV-1 to -15 | M30 (-1 to -4, the noun and verb check), M31 (-5 to -15: the order, the descriptions, the second look, the doubtful pronunciations), R7 (-3 to -5, -7, -8, -10, -12, -13, -15, D-455 to D-458, D-465), M32 (-5, -7, -10, -15, the new names, D-476) |
| REQ-GEN-1 to -10 | M19 (-3, -9), M20 (-1 to -10), R4 (-2, -4, D-351, D-352), M29 (-1 to -5, the fictional names), M31 (-1, -4, the missing words), R7 (-1, the missing initialisms, D-461), M32 (-1, -2, -4, -5, the names from around the world), M33 (-1, `gaps` after the new lookup), M34 (-1 to -5, -11, the direct calls and the pilot), M35 (the run; -12, -14, D-523, D-526) |
| REQ-EVAL-1 to -7 | M18 (-1, -3, -4), M19 (-2, -5, -6), M29 (-1, -5), M31 (-7), R7 (-7, D-462), M32 (-1, the test of D-477), M34 (-1, the full names) |
| REQ-LIC-1 to -6 | M0 (-1), M7 (-2), M15 (-4), M21 (-1, D-332), M22 (-2, -3, -4); -5 in every milestone that adds a source or a package; R2 (-6, D-205) |
| REQ-PRIV-1 to -6 | M8 (-2, -3, -6), M15 (-5), M25 (-2, speech), M22 (-1, -4) |
| REQ-SEC-1 to -5 | M0 (-2), M4 (-2, -3, -4), M5 (-5), M8 (-3, -4), M11 (-5), M15 (-3), M22 (-1); -1 and -2 in every review |
| `05` §1 commands | M5 `fetch`, `import`; M7 `build`, `fixture`, `report`; M18 `evaluate`; M20 `gaps`, `check-generated`; M28 `categories`, `check-categories`; M30 `review`, `check-review`; M31 `compare`, `review-evidence`, and `fetch evidence`; M34 the command for direct calls |
| `05` §3 sources | M5 `amepd`, `cmudict`, `misaki_gold`, `misaki_silver`; M7 and M12 `override`; M9 `wiktionary`; M10 `wikipedia`; M11 `sayhow`, `voa`, `moby`; M20 `generated`; M33 `pinyin`; M34 `openalex`, `jmnedict` |
| `07` §1 lookup steps | M8 step 1; M14 steps 2 to 5; M16 steps 6 and 7; M17 Apple's on-phone model in step 7; M33 the order for several words, and unknown words in pinyin; M34 the hint above a rare name |

## Change log

| Date | Change |
|---|---|
| 2026-12-12 | First version, approved by the owner: the order (D-46), the commands' efforts (D-47), and commits on `main` (D-48). Written with the `/prep`, `/go`, and `/go-review` commands (D-45). |
| 2026-12-12 | Apple's cloud model and the Settings switch leave version 1 (D-49, D-50). M1 no longer asks Apple for the entitlement. M17 is Apple's on-phone model only, and its smoke test 5 changes. M15's Settings has no switch. M19 no longer scores a cloud model. O-10 and O-27 are gone. |
| 2026-12-12 | M0's planning (D-51 to D-62). The gate runs no UI tests (D-56): M0 builds no UI test target, and its app lane only builds the app; the UI smoke tests of M8, M14, M15, M16, and M17 become flow tests below the screen (D-59), and M21's checks of text size and appearance are done by hand. M0 gains the `PronounceGate` package with swift-syntax (D-51, D-57), the gate's version check (D-58), and the `licenses/` folder (D-62). §3 and §3.1 updated to match. M8 no longer asks how the app under test is given the fixture dictionary. |
| 2026-12-12 | M0 built. D-63, asked while building: the gate also runs SwiftLint's analyzer rules, on a full rebuild (§3). |
| 2026-12-12 | M1's planning (D-64 to D-68): the audio test's words, devices, and timing; A-14's pass mark confirmed; snapshots kept in iCloud Drive, answering O-7 (M1 and M22 now cite D-66); the VOA snapshot taken now, pages only; what M1 does if swift-bart-g2p fails on iOS 18. O-28 added for M17 and M19. |
| 2026-12-12 | M1 built. Asked while building: D-69 (the audio test's words) and D-70 (audio leaves version 1, as D-15 provides). M21 loses the speak button and "audio" from its title; M22 no longer repeats the audio test. The checks answered O-9 and O-13; the schema check found O-29, for M4. |
| 2026-12-12 | Bring your own key for AI answers added after the release as M23, followed by the review R5 (D-71). §1 and §4 now count to M23 and R5. Speech through the same key is O-30, for M23. |
| 2026-12-12 | M2's planning (D-72 to D-83): twelve gaps in `03` answered, A-3 and A-5 confirmed, and A-4 confirmed except for local, own, and override pronunciations (REQ-IPA-10). M2's entry now cites REQ-IPA-10, P-KEY-5, and P-ENT-6, and its tests cover the new rules. O-41 added for M3, O-45 for M10, and O-46 for M14. |
| 2026-12-12 | M3's planning (D-84 to D-88): the entry model and the record format live in `PronounceKit`, answering O-15; P-CONV-1 answers O-41; the record writer's layout (REQ-REC-2) and the reader's strict checks (REQ-REC-3) answer O-47 and O-48, found while reading `04` §2; A-1, A-2, and A-6 confirmed. M3's entry cites the new IDs and gains a setup line. M5 gains the check of A-6 on the Misaki files. M6's comparison now names `PronounceKit`. |
| 2026-12-13 | M4's planning (D-89 to D-94): GRDB on its 7.12 line; the full-text table holds folded words (O-29); full-text matches in `sort` order (O-17); `pron_source.ref` for a Wikipedia article's title (O-18); `meta` read at opening (O-50, found while reading); the same bytes for the same SQLite version (O-49, from a note the owner forwarded). M4's entry cites the new IDs and gains the entry model's references and the new tests. O-26 moves to M13, at the owner's choice. O-51 added for M5, O-52 for M13, and O-53 and O-54 for M10; M5, M7, M10, and M13 updated to match. The coverage map counts REQ-DB-10 and REQ-READ-5. |
| 2026-12-13 | M5's planning (D-95 to D-103): swift-argument-parser on its 1.8 line; the name lists from the 2020 Census, last names and first names (O-55); the manifest's `date` (O-51). Reading the real AmEPD and Misaki files found six gaps, answered as D-98 to D-103 (O-56 to O-61). M5's entry cites the new IDs and gains P-ENT-3's new tags in `PronounceKit`, the Census lists, the new tests, and a smaller setup. |
| 2026-12-13 | After M5, at the owner's request: questions stand on their own, with plain context, the technical facts, and every ID explained (D-105, §2.0); `/go` and `/go-review` no longer hand an item to each other but stop and name the right command (D-104). |
| 2026-12-13 | M7's planning (D-115 to D-123): the word frequency list is wordfreq's (O-5); the coverage table uses the design notes' own lists, which planning traced (O-19); the `source` table credits the lists the merge uses (O-72), a disagreement is defined (O-73), the fixture's inputs are set, with a small manifest of its own (O-74, O-76), and `PronounceStore` gains a whole-file check (O-75), all four found while reading; the repository goes on GitHub, private until M22 (O-6, O-11); a rebuilt dictionary is committed by every milestone that rebuilds it (O-20), so §2.3 says so and M9 no longer defers to M7. M7's entry cites the new IDs and gains the test lists, the whole-file check, the new tests, and its setup. M15 and M22 cite D-121 in place of O-6. |
| 2026-12-13 | M8's planning (D-124 to D-130): the lookup, the screen's state, and the cards live in a new package, `PronounceFlow` (O-16), which M8 sets up; when a word and a name share a card (O-77); sources shown on every pronunciation (O-78); REQ-FLOW-4's order (O-79); A-18 confirmed, with the content area kept while typing until M13 (O-81); how the label `original` names its language (O-80); the screen texts the spec did not give (O-82). M8's entry cites them, gains the package's setup, and tests the new rules. |
| 2026-12-15 | R1's planning (D-131, D-132): Misaki gold's names are checked against the Census name lists (O-70), so R1's entry gains that change, made with the approved fixes, and M9's entry names the same test for Wiktionary's proper nouns; R1 runs as six reviewers at once (D-132). O-83 added for M13. |
| 2026-12-15 | R1 done: its findings fixed (`docs/reviews/R1.md`), D-133 to D-138 from its answers, O-83 to O-94 for later milestones. M8's box no longer claims P-DEV-4, which M22 measures (R1-29). M9's Decisions name D-131's test for Wiktionary. |
| 2026-12-15 | M10's planning (D-154 to D-168), after a sample of 2,035 Wikipedia leads was fetched and measured: the User-Agent's contact (O-8); one compressed snapshot (O-103); SwiftSoup on its 2.15 line for the HTML inside wikitext; a person's context is the article's title (O-53); the record field `ref` (O-54); the card's article line (O-105); names without context or detail (O-104); variants, partial forms, and six tokens of `{{IPAc-en}}` (O-106); the English `{{IPA}}` templates read (O-107); a local ær and ʌr kept (O-45); the ʻokina and format characters (O-87); REQ-IMP-4's table and additions (O-108); templates in infobox fields (O-109); the kinds of table 3.2 (O-110, A-21); no slashes on originals and US places unchanged (O-91). M10's entry cites them and gains boxes for SwiftSoup, the record field, the folding and text checks, the originals' display, and the report's infobox list. Its `local` fixture becomes Worcester, with Boise, since Peabody's article has no local label, and its count of articles is the measured 51,212. |
| 2026-12-16 | R2's planning (D-186 to D-189): R2 runs as six reviewers at once, with about ten small web reads (D-186); its entry gains a box for the decisions made with the approved fixes: the Wikipedia reader's nasal rule (O-122, part 1), the drop list `data/drops.tsv` (O-122, part 2), and the capitals rule of REQ-MRG-1 (O-102). |
| 2026-12-16 | R2 done: its findings fixed (`docs/reviews/R2.md`), and its 31 spec problems decided with the owner (D-190 to D-234, O-83 answered by D-226). The drop list holds 38 rows. R2's entry notes that no spec problem was left for `OPEN_QUESTIONS.md`. |
| 2026-12-18 | M13's planning (D-235 to D-241), after the suggestions were measured on the full dictionary: the prefix read REQ-READ-6 (O-26); edits and costs, with P-SRCH-9's neighbors (O-124); full-text matches as exact, and no text twice (O-52, O-125); a name's text before a possessive's in a key's display text, so M13 changes the pipeline and rebuilds the dictionary (O-90 (a), O-126); P-SRCH-7 kept (O-90 (b)); measured on the owner's iPhone 16 Pro Max and the Mac, with a Debug-only line, the A12 waiting for M22 (O-22, O-128); `06`'s unwritten rules written (O-92, O-127). M13's entry gains boxes for the display text with the rebuild and for the Debug line; its Spec, Tests, Decisions, and Manual verification match. |
| 2026-12-18 | M13 done: the matcher, the key list, suggestions with full-text matches, the Debug line, and the display rule of D-238 (435 keys changed in the rebuilt dictionary). Measured on the Mac: p95 8.9 ms, the key list 11.3 MB. |
| 2026-12-18 | M14's planning (D-242 to D-249), after the lookup's rules were measured on the full dictionary: stress for built pronunciations (O-129); their vowel before ɹ (O-46); REQ-WF-1's base order and words before names (O-130); P-SRCH-5 with a popularity floor of 64 (O-131); a compound's split by its parts' popularity (O-132); A-10 confirmed; built entries' details and no "Checked" mark on them (O-133, O-134); the lookup screen's details (O-134). M14's entry now cites the decisions, REQ-IPA-10, and REQ-UI-12. O-135 added for M19. |
| 2026-12-18 | M14 done: steps 2 to 5 of the lookup (full text, word forms, typo correction, compounds and names), "Search instead", and flow test 2. |
| 2026-12-18 | M15's planning (D-250 to D-257): the repository's and the privacy policy's addresses, the user file's backups, damaged files set aside, the copied line, and M15's screen texts. |
| 2026-12-18 | M15 done: recent searches, favorites (a full copy each), Settings, Data Sources, Licenses, and About, and flow test 4. |
| 2026-12-18 | M16's planning (D-258 to D-262), after the small model was run on 8,000 words and names: which words reach it, its stress clean-ups, and P-FB-5's eviction. |
| 2026-12-18 | M16 done: the small model, the answer checks, saved answers, and flow test 3. |
| 2026-12-18 | M17's planning (D-263 to D-271), after Apple's on-phone model was run on a Mac: the guided shape, the prompt, greedy then a seeded retry, the time limit, and how both engines' answers make one card. |
| 2026-12-18 | M17 done, and its follow-up after the owner's check on the iPhone (D-272, D-273): Apple's model warms up when typing starts, 10 s for its whole answer, and M19 makes Apple's answers on an iPhone, so M19's entry changed. |
| 2026-12-18 | R3's planning (D-274, D-275): R3 runs as six reviewers at once, as R1 and R2 did, with no web page read; the screen is checked by reading, with exact steps in the report for what the owner checks on the iPhone. |
| 2026-12-18 | R3 done: 37 findings (none high, 9 medium, 28 low), all fixed with regression tests; D-276 to D-286 with the owner; the dictionary rebuilt without one wrong row, data version 2026-12-18; `make check-faults` now covers PronounceFallback's lanes, the Release build, and the Swift version. |
| 2026-12-18 | M18's planning (D-287 to D-292): who checks the evaluation set and against what, how items are chosen, same-spelling items, close and stress, the pronunciation scored, and three readings. M18 gains a box for the build report's slang and loanword rows (D-116), and its manual check runs the real small model. |
| 2026-12-18 | M18 done: the evaluation set (361 items, approved by the owner), the scores, `evaluate`, and the report's slang and loanword rows; D-293 while building (the place lists continue from the most populous places; slang's list is Merriam-Webster's new-words releases). The small model's first figures: 51.5% exact, 67.3% close. |
| 2026-12-19 | M19 done (D-294 to D-302 from its planning, D-303 to D-310 from its figures), a line added in M24's planning, where it was found missing: Apple's on-phone model is off in every build (D-303), and M24, a trial of DeepPhonemizer, joins the plan before M20 (D-304). |
| 2026-12-19 | M24's planning (D-311): none of DeepPhonemizer's English models marks stress, so the owner ended the trial. M24 builds nothing and records the decision; its scope items for the engine, the evaluation, and the choice of which ships are dropped. |
| 2026-12-19 | M24 done: no build; D-311 recorded in the spec, this plan, and `CLAUDE.md`. M19's missing row for `data/generated/INSTRUCTIONS.md` in `licenses/DATA.md` added, which the gate's REQ-LIC-6 test required. |
| 2026-12-19 | M20's planning (D-312 to D-323): the answers are published without naming Anthropic or its models; version 1's run covers every place, surname, and given name the dictionary lacks and the 100,000 most frequent words, about 760 chunks across milestones; the generator writes in parts of 50 lines; the Census Bureau's city and town estimates with townships; how `check-generated` counts; canaries of each kind; the generator's labels dropped; rebuilds in batches; chunk commits without the full gate, run by `/generate`. M20's scope gains the parts, the skill, the label fix, the card's flag, and five chunks with a rebuild; M22 waits for the whole run (D-313); §2.3 step 4 notes the chunk commits. |
| 2026-12-19 | M21's planning (D-327 to D-332): the name Say Me (O-1); the icon, the schwa with a stress mark between slashes, drawn from simple shapes, and an accent color from it, with the system's fonts (O-21); O-31's check of the IPA in Apple's own style runs while M21 is built, and a pass brings speech back in a milestone of its own before R4 (D-330); VoiceOver's four extras (O-197); the name and icon reserved from the MIT license (O-198). M21's entry gains boxes for each, a setup line for the owner's listening, and tests for the catalog, the accent color's contrast, the name, and Reduce Motion; its manual check uses an iPad simulator with iOS 27.3. The coverage map counts REQ-UI-25 to -27 and REQ-LIC-1 for M21. |
| 2026-12-19 | While M21 was built: O-31's check passed (D-333), so M25, speech with the IPA in Apple's style, joins the plan after M21 and before R4, as D-330 provided; its rules are written in its own planning. |
| 2026-12-19 | M25's planning (D-334 to D-342): every American English pronunciation can be heard, guesses and AI answers included, and no original-language one; a speaker button named "Listen" at the end of each respelling line, on cards and on Favorites rows; speech plays on silent and lowers other audio while it plays; the speech form's dots follow the syllables of `03` §4, and each of its words goes on a word of the spelling, both checked by ear during the build; the converter in `PronounceKit` and the player in `PronounceFlow`; a Debug-only Speech check; the smaller rules. The M25 entry was rewritten: Spec, scope, Tests, Decisions, Setup, and Manual verification. |
| 2026-12-19 | R4's planning (D-347 to D-350): O-157 settled without a change for version 1 (D-347); R4 runs as six reviewers at once with about six web reads (D-348); the dictionary is rebuilt at R4's start with all 719 accepted chunks, the bulk run being finished, and committed with the fixes (D-349), so R4's entry gains a box for it; the screens are also checked in the Simulator (D-350). |
| 2026-12-19 | R4 done: 47 findings (none high, 11 medium, 36 low) and 34 spec problems, decided with the owner as D-351 to D-366 (D-362 and D-363 narrowed after their first build), all fixed with regression tests by four agents in parallel; the dictionary rebuilt twice, data version 2026-12-19.5; `make check-faults` gains `check-faults-inputs`. Two answers wait for `/generate 2` before M22. |
| 2026-12-20 | M22's planning (D-368 to D-377): with no A12 iPhone at hand, the times are measured on the owner's iPhone 16 Pro Max against stand-in limits, by a Debug-only Timing check; every raw input is kept; the age rating is 9+; the history rewrite uses git-filter-repo, removes the account name from all three places and the `Claude-Session` lines; the issues are the contact; free everywhere but China mainland; the agent takes the screenshots and carries out the outward steps at the owner's word. M22's entry gains boxes for the Timing check, the repository's readiness for the public, and the history rewrite; its Spec, Decisions, Setup, and Manual verification lines are rewritten; the coverage map counts REQ-UI-24 and -32 for M22. |
| 2026-12-21 | M26's to M29's planning, in one round with the owner (D-394 to D-405): twelve kinds, one card for each sound, about 19,000 fictional names, and faster suggestions, all before 1.0, after App Review rejected build 2. M22 waits for them and R6. |
| 2026-12-21 | M26 to M29 built together, since they share schema version 2 and one dictionary, and committed as one: twelve kinds, one card for each sound, the key list without rare AI-only names, the category pass (557 chunks) and the fictional names (79 chunks). Their chunks were committed with the code that reads them, not one by one, an exception to D-322. The owner looked at 50 results of the category pilot and at the generator's score on fictional names, and had both runs go on. D-406 to D-413 were added while building. The category pass ran 67 chunks more than the 490 planned: *Germany* and other frequent words that the dictionary had only as names had not been asked (P-CAT-1). |
| 2026-12-22 | R6 done: 39 findings (7 high, 18 medium, 14 low), all fixed with regression tests, decided with the owner as D-414 to D-423: an article never takes over a word, two dictionaries before Wikipedia alone, everyday words in phrases, a star for each sound, and 102 drop rows and 18 override lines. Comparing the 20,000 most popular searches with the version before M26 then gave D-424 to D-427 and D-429, which the agent decided and the owner has still to confirm (O-253): possessives only with their apostrophe, a famous person's own sound first, ties by the source's own order, one entry for the dictionaries' word and the article of its title, and, for a query in small letters, what most people mean first. D-428 followed the owner's question about *Hawaii* on the iPhone. The dictionary has 722,601 entries, data version 2026-12-22.2. |
| 2026-12-22 | M30, clear cards, and M31, the full AI review, planned with the owner after they tried build 6 on the iPhone (D-430 to D-435), followed by R7. Neither is started: each begins at the owner's word. Version 1.0 waits for both (D-435), so M22 comes after R7. O-253's five rules are taken up there: the possessives in M30, the order in M31. |
| 2026-12-22 | M30's second planning pass (`/prep`), against the spec, the code, and the dictionary. The noun and verb check asks about 3,400 words in 18 batches, since the first rule missed *mow* and *axes*; one hint word shows beside a part of speech (D-437); *the* keeps the override list's order and notes (D-438); M30's entry gains the forms built from a noun or a verb, notes in plain words, and the release texts that describe the old cards. O-253 waits for M31, but for the possessives and *affect*. The generator answers with Claude Opus 5.6 from now on (D-436), without a new score, at the owner's word. The four skills name Claude Opus 5.6 too, by its full ID, and §2.0 lists the latest models, at the owner's request. |
| 2026-12-22 | M30 done. A possessive is another word unless it is said nearly as the word, or as no plain entry of its bases would have it (REQ-MRG-11). |
| 2026-12-22 | M30's cards changed at the owner's wish, on seeing them: D-439 to D-441, in a second commit. |
| 2026-12-22 | M31 gains an explainer for every use of a split word (D-442, O-257), at the owner's wish. |
| 2026-12-22 | M31's second planning pass (`/prep`), with the owner: the "th" of *this* underlined (D-443); what the AI wrote about an entry checked on the web, a confirmed one without its mark, the new explainers too (D-444); a second private reference (D-445); every missing word, about 48,800 to generate (D-446), more than the 1,152 planned and than the agent recommended; and the review's order over the rules (D-447). The most useful work comes first: the descriptions, stage A, the missing words in real use, then stages B and C, then the other missing words. |
| 2026-12-22 | M31 begun and its pilot done: the underlined th, `compare`, the review's lists, 34 batches, a page of 50 results. The owner had the whole review go on (D-450), kept the famous person's rule for its gaps (D-448), and chose a second round to Wikipedia before the web searches (D-449). |
| 2026-12-23 | M31's large run: every spelling reviewed but 17 without a vowel, 50,920 entries added, the AI's descriptions checked in two rounds and 1,795 of them searched for, and the dictionary built (data version 2026-12-23.2). `say` went from 1,000 lines a chunk to 400 (P-REV-10). |
| 2026-12-23 | After M31's large run, the owner's answers (D-453, D-454): build 8 on the iPhone, the doubtful pronunciations put right when two reviewers agree (a new list, `sounds`), and the rest of the descriptions checked, about 790 of which wait for more web searches. Two faults of M31 found on the way and fixed: a correction of a description that the review itself had written was never put to the second reviewer, and its descriptions were not counted in the report. The dictionary is data version 2026-12-23.3, in build 9. |
| 2026-12-23 | M31 done: the last descriptions searched for in 24 chunks (254 of all keep their "(AI)"), five corrected with a second reviewer's agreement, and the suggestions measured on the owner's iPhone, p95 12.5 to 13.3 ms of 16. The dictionary is data version 2026-12-23.4, in build 10. R7 is next. |
| 2026-12-23 | R7 done: 47 findings (5 high, 17 medium, 25 low), 46 of them fixed with regression tests, decided with the owner as D-455 to D-465: the plain word heads a line of the review, two things of one kind stand side by side, the letters of an initialism stand apart, the first card without accents, one card for one person, 4,663 initialisms that were missing, and 20,174 pronunciations checked by a second reviewer. R7-47, about 1,060 phrases that one old word list says wrong, waits for the owner (O-275), and so do two rows for the drop list (O-276). The run took 308 chunks where the owner had been told of about 195: answers under another heading, the new initialisms' kinds and descriptions, and small last rounds. The dictionary is data version 2026-12-23.6, in build 11. Next is the owner's test of it, then the rest of M22. |
| 2026-12-23 | After R7, the owner's answers to O-275 and O-276 (D-466, D-467): R7-47, the last finding, is fixed. A second reviewer was asked about 1,539 phrases that Moby says otherwise than their words are said alone, and 886 changed; *shoebox* and *dumbass* lost a wrong sound. Data version 2026-12-23.7, build 12 on the iPhone. |
| 2026-12-24 | M32, names from around the world, and its review R8 planned with the owner while build 12 waits for TestFlight's review: 480,297 names, each with the nearest an American can come to it and its native form under it in place of a warning (D-470 to D-477). It is not started: it begins at the owner's word. Version 1.0 does not wait for it (D-478). |
| 2026-12-24 | M32 done: 477,452 names from around the world answered in 2,440 chunks and looked at a second time in 2,010, and the native form on the cards. The owner decided D-479 to D-484 on the way. The dictionary is data version 2026-12-24, 256 MB. R8 is next; the times on the iPhone wait for the owner's check of a build. |
| 2026-12-24 | §2.3: SwiftLint's analyzer rules run on the changed packages before the full gate, as format and lint do, at the owner's word: M32's first gate failed after 20 minutes on six of their findings and nothing else. |
| 2026-12-24 | M33, Chinese names, full names, and corrections, planned with the owner after build 13 on the iPhone (D-485 to D-492). The owner found *Balgyn* and well-known people of Chinese history missing, saw how many names each language still lacks, and chose to add none, but to fix how the app says the names it has: every name in pinyin by one table, a full name as it was typed, fewer corrections by themselves, and a syllable cut. It is not started. It is proposed before R8, which would then review M32 and M33 together. |
| 2026-12-25 | M33 done. The hand list has 921 rows instead of about 450, since it also names the characters, gods, and places that only the AI said; the drop list's rows for Chinese names are applied to the finished entries (REQ-MRG-10). The dictionary is data version 2026-12-25, 256.5 MB. R8 is next. On the owner's iPhone (build 14) suggestions take p95 12.79 ms of 16. |
| 2026-12-25 | M34, every missing name, and M35, its large run, planned with the owner (D-494 to D-503); R8, between them, now reviews M32 to M34. Planning counted 5,554,067 missing names of real people and 285,180 well-known people without an entry, and the owner chose all of them. Asked by the owner whether a cheaper model would do, planning tested four: Claude Sonnet 5.6 is as good as Claude Opus 5.6 on names, direct calls with short answers cost about a quarter of what subagents do with the same model, and the second look of M32 gains nothing that can be measured, so the whole run takes about half of one week's limit, where M32's way would take over four weeks. Neither is started: M34 begins at the owner's word. |
| 2026-12-26 | Outside a milestone, at the owner's word: a slip of the first letter to a neighboring key costs no more than elsewhere (D-506), found with *atore*. M35 gains a box for a letter typed two places from where it belongs (D-507, *lechitin*), after its box for a faster search. |
| 2026-12-28 | R8 planned with the owner: everyday words get their accents where many people write them so (D-508), a box of its own built with the fixes; the last build carries the newest JMnedict, and build 21 goes on the iPhone. A copy built from the same inputs is the committed dictionary byte for byte; it took 14.5 minutes and 18 GB of memory. |
| 2026-12-29 | R8 done: 45 findings, 44 of them fixed, with D-508 to D-521. M35 gains a box for the 361 leaders spelled in two ways (R8-34), and its lists are right for the run: 5,562,892 names, 9,400 double ones among them, and 278,253 people. The review sees its lines as they were when its answers were given, so a change to a card keeps an older form for it. |
| 2026-12-29 | M35 planned with the owner (D-523 to D-527). The run no longer waits for the build that fits the Mac and for the faster search: both were tried in planning, and it starts beside them. New boxes for what planning found while testing at full size: the well-known people would have hidden each other in the suggestions and their misspelled names gone unnoticed, 3,771 of them were left out of the list by its rule, they waited for a second look that they are not to get, and the gate's scan for secrets would have taken twice as long. The leaders spelled in two ways are 368, not 361, and get one card. |
| 2026-12-29 | M35, part 1, built beside the run: the search, the people, and the build in batches. 365 people of the guides and not 368 have one card, since three pairs were two people each. The run takes about twice the share of the week that planning said (a million names, 15%), so at the owner's 80% (D-527) about 1.4 million Western names will wait for the next week. |
| 2026-12-29 | M35, part 2: the run stopped at 80% of the week's limit with all the people and 4.0 million names answered; the dictionary built with them, and its search on the Mac within every limit. Open: 1,477,140 names, nearly all Western (part 4, at the owner's word), the last asking, and the check on the owner's iPhone. D-530 and D-531 came with it. |
| 2026-12-30 | M35, part 3: 932,000 more names and 9,200 people by the owner's API credits (D-532 to D-537). 573,385 names are left, at the owner's word; open too are the last asking and the check on the owner's iPhone. |
| 2026-12-30 | M35, part 4: the last 541,885 names, on the plan, and the last asking. With it, at the owner's word: misspellings out (D-538), slower speech (D-539), Leo Tolstoy (D-540), and words with several main sounds (D-541). The owner checked build 25 on the iPhone ("all good", without the Timing check's figures): M35 is done. |
