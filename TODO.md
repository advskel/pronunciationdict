# TODO

Tasks that are not build steps and need no decision. Anything undecided
is in `OPEN_QUESTIONS.md`. Delete a task when it is done. IDs refer to
the spec in `docs/spec/`.

## Setup on the Mac, before the first milestone

- [ ] Install Git LFS and SwiftLint: `brew install git-lfs swiftlint`,
      then `git lfs install` (REQ-DEV-10). Neither is installed today.

## With a build step

- [ ] Before the VOA importer: take a snapshot of the VOA Pronunciation
      Guide. The site has not changed since about March 2025 and may
      go away.
- [ ] Before the Wikipedia importer: set the contact address for the
      User-Agent (O-8).
- [ ] Before Apple's cloud model: request the Private Cloud Compute
      entitlement from Apple (O-10).
- [ ] Before the first bulk run: write `data/generated/INSTRUCTIONS.md`
      (REQ-GEN-3) and confirm the subscription's terms (O-12).
- [ ] With the first milestone: add the MIT `LICENSE` file (D-41) and
      move the app target to the Swift 6 language mode (D-23).

## Before launch

- [ ] Meet every obligation in the licensing table (`09` §2): license
      and notice files for Misaki, AmEPD, CMUdict, swift-bart-g2p, and
      GRDB; credits for Wikipedia, Wiktionary, kaikki.org, Say How?, and
      VOA.
- [ ] Publish the privacy policy and make the repository public
      (REQ-PRIV-4, REQ-LIC-3).
- [ ] Run the audio test (REQ-UI-21).
- [ ] Measure the speed and size budgets against the full dictionary
      (REQ-DEV-9).

## Recurring, once the app is live

- [ ] Check AI answers that shipped unreviewed, and copy the good ones
      into the override list (REQ-GEN-8).
- [ ] Refresh the Wikipedia and Wiktionary snapshots and rebuild the
      dictionary.
- [ ] If audio ships, repeat the audio test on each new iOS release
      (REQ-UI-21).

## Deferred past version 1

- A server, and Claude answers at run time (`08` §4).
- "Suggest a fix" (D-34).
- Accents other than American English (D-1).
- Android (D-2).
- Searching by sound.
