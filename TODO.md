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
      address is `https://github.com/advskel/pronunciationdict`, which the
      app's links use (D-250).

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
- [ ] Save every raw input of each released dictionary, each new snapshot and
      every other download, as a compressed archive in iCloud Drive,
      `pronunciation-dict/snapshots` (D-66, D-370). The owner copies it there in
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
- Faster suggestions (D-392): leave the keys whose entries are all AI-only names out of the
  in-memory key list, so the typo search no longer walks them, and find their prefixes by
  REQ-READ-6's database read. Measured on the Mac on December 21, 2026: p95 10.68 ms against
  14.65 ms (about 15 ms on the iPhone 16 Pro Max against 20.46 ms, budget 16). Drugs, brands,
  words, and places keep typo help. A milestone: schema, pipeline, matcher, suggestion search.
- Syllable splits in compounds (O-157, D-347): version 1 puts every stress mark at the start of
  the longest legal onset, so *walkway* respells WAW-kway, *lifeline* LY-flyn, *Antwerp*
  AN-twurp, and *Pittsfield* PIT-sfeeld. Measured on December 19, 2026: Wiktionary marks the
  split elsewhere in 2,904 of its 157,018 American pronunciations (1.8%, such as /ˈwɔkˌweɪ/);
  CMUdict, Misaki, Moby, and AmEPD mark no syllables and would outvote it in the stored text
  (REQ-MRG-2) unless that vote changed; no source marks *Pittsfield*'s split, which would need
  the spelling's parts.
- Vowelless queries (D-345, D-366 (r)): `gaps` leaves out every frequent word with no vowel
  letter, so 322 initialisms such as *mlb*, *vpn*, and *npc* have no answer in the rebuilt
  dictionary. Reading such a query letter by letter in the lookup would answer them (R4, S-27).
- The generator's instructions, version 4 (D-366 (t), (u)): say how to answer abbreviations and
  initialisms (3,272 of the 7,469 AI word answers are letter names), Roman numerals (25 of 74 read
  as numbers), and misspellings (answered as the intended word, so misspelled Census names such as
  *Wiliam* and *Jospeh* became entries that stop the correction to the real name) (R4, S-31, S-32).
- One place name, one stress (D-366 (w)): 427 AI place names are written with other stress marks
  or sounds in different states, 34 of them with other sounds (R4, S-34).
