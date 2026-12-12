# TODO

Tasks that are not build steps and need no decision. Anything undecided
is in `OPEN_QUESTIONS.md`. Delete a task when it is done. IDs refer to
the spec in `docs/spec/`.

Tasks that belong to a build step moved into `PLAN.md` on December 12,
2026, where each milestone's planning lists them: the `LICENSE` file and
the Swift 6 language mode (M0); the VOA snapshot (M1); the contact
address for Wikipedia (M10); the generation instructions (M19) and the
subscription's terms (M20); the licensing obligations, the privacy
policy, the public repository, and the budgets (M22). The audio test
runs early, in M1 (D-15).

## Any time, the sooner the better

- [ ] Ask Apple for the Private Cloud Compute entitlement (O-10). The
      answer may take a while. M1 asks for it at the latest, and M17
      uses it.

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
