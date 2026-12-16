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
      first push, which uploads the dictionary through Git LFS. M15's
      About screen needs its address.
- [ ] Before the release, copy `data/raw/wiktionary/raw-wiktextract-data.jsonl.gz`
      (3.1 GB, the Wiktionary dump of October 1, 2026, D-139) into iCloud
      Drive, `pronunciation-dict/snapshots`, as `wiktionary-2026-10-01.jsonl.gz`.
      kaikki.org replaces the file at the same address, so this copy is
      the only way to rebuild the dictionary (D-66). The terminal cannot
      write to iCloud Drive; copy it in Finder.

- [ ] Copy `data/raw/wikipedia/wikipedia-2026-12-15.jsonl.gz` (66 MB, the Wikipedia crawl of
      December 15, 2026, D-155) into iCloud Drive, `pronunciation-dict/snapshots`, in Finder.
      A crawl cannot be fetched again, so this copy is the only way to rebuild the dictionary
      (D-66).

## Any time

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

## Deferred past version 1

- A server, and Claude answers at run time (`08` §4).
- Apple's cloud model, Private Cloud Compute (D-49).
- "Suggest a fix" (D-34).
- Speaking pronunciations aloud: the system voice could not speak IPA in
  M1's test (D-70). Whether IPA in Apple's own style fixes it is O-31;
  a voice from a service the user holds a key for is O-30.
- Accents other than American English (D-1).
- Android (D-2).
- Searching by sound.
