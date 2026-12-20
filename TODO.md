# TODO

Tasks that are not build steps and need no decision. Anything undecided
is in `OPEN_QUESTIONS.md`. Delete a task when it is done. IDs refer to
the spec in `docs/spec/`.

Tasks that belong to a build step moved into `PLAN.md` on December 12,
2026, where each milestone's planning lists them: the `LICENSE` file and
the Swift 6 language mode (M0); the contact address for Wikipedia
(M10); the generation instructions (M19) and the subscription's terms
(M20); the licensing obligations, the privacy policy, the public
repository, and the budgets (M22).

## When the owner chooses

- [ ] Create the GitHub repository under the owner's account, private
      until the release (D-121), add it as the remote, and approve the
      first push, which uploads the dictionary through Git LFS. Its
      address is `https://github.com/advskel/pronunciation-dict`, which the
      app's links use (D-250).

## Any time

- [ ] Look into AI-answer chunks `surnames-26` and `surnames-359`, set aside on December 19, 2026
      (the first by the owner, the second by the same rule) while the other chunks go on. `check-generated` rejected each three times in a row (P-GEN-8): each
      time all 205 lines were valid, but only 3 of 5 canaries were close (P-GEN-4 needs 4).
      A chunk's canaries are fixed by its name (D-319), so a retry tests the same five words.
      Compare them (`data/work/gaps/<chunk>.canaries.jsonl`) with the dictionary's
      pronunciations, without showing them to a generator, then retry the chunk or report.
- [ ] Look for second sources for the override list's candidates that M12's planning left out
      (D-182, D-185). Sources disagree for Raynham (rain-ham or rain-um), Mattapoisett, Tewksbury,
      Chelmsford, Harwich, Nahant, Petersham, Wareham, Monson, Marlborough, and Cotuit, and for
      *graham*, *Sharon*, *Joseph*, and *Chavez*. Only one acceptable source was found for Rehoboth,
      Assonet, Montague, Norfolk, Acushnet, Orleans, Truro, Whately, and Cochituate. None was found
      for Siasconset, Housatonic, Belchertown, Tisbury, and Leverett. *Jose* (hoʊˈzeɪ) left the list
      in R2 (R2-43): its sources were Behind the Name and Wiktionary, and no dictionary or news
      guide giving hoʊˈzeɪ for the given name was found on December 16, 2026 (Say How? writes most
      Joses hō-SĀ). The sources M12's planning found were not kept, so each search starts again; a
      line that passes goes in with its row in `data/overrides-sources.tsv` and a new data version
      in the manifest (D-183).

## Recurring, once the app is live

- [ ] Check AI answers that shipped unreviewed, and copy the good ones
      into the override list (REQ-GEN-8).
- [ ] Refresh the Wikipedia and Wiktionary snapshots and rebuild the
      dictionary.
- [ ] Save each new snapshot as a compressed archive in iCloud Drive,
      `pronunciation-dict/snapshots` (D-66). The owner copies it there in
      Finder: macOS does not let the terminal write to iCloud Drive.
- [ ] After each iOS update, run Settings › Speech check in a Debug build
      on the iPhone and listen to every row: Apple does not document how
      its voice reads IPA, and it changed between iOS versions for others
      (REQ-UI-31, D-341). Record the result in `docs/early-checks.md`.

## Deferred past version 1

- A server, and Claude answers at run time (`08` §4).
- Apple's cloud model, Private Cloud Compute (D-49).
- "Suggest a fix" (D-34).
- A voice from a service the user holds a key for (O-30, M23), and
  speaking original-language pronunciations (D-334).
- Accents other than American English (D-1).
- Android (D-2).
- Searching by sound.
