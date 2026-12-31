# 06 — The app

The SwiftUI app, target `PronunciationDict`, called Say Me on the home
screen (REQ-UI-25, D-327): iOS 18 or later, iPhone and iPad, Swift 6
language mode (D-23). It links `PronounceFlow`, which holds the logic
behind its screens (D-124), and `PronounceKit`, `PronounceStore`, and
`PronounceFallback`.

## 1. Screens (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-1 | The app has three screens. **Search** is the root: a search field with one content area below it. **Favorites** and **Settings** open from buttons on Search. Settings leads to Data sources, Licenses, and About. |
| REQ-UI-2 | The content area shows one thing at a time: recent searches (empty field), suggestions (while typing), or a result (after a submit). |
| REQ-UI-3 | On iPad the same screens are used, with the content kept to a readable width. Every orientation is supported. Each window has its own search field and content area; the key list of REQ-SRCH-1 is loaded once and shared by every window (D-241). |
| REQ-UI-4 | Version 1 is in English. Every string is in a String Catalog. |

## 2. Searching (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-5 | The search field has autocorrection and autocapitalization off, a clear button, and a return key labeled Search. Its placeholder is "Word or name" (D-130). |
| REQ-UI-6 | While the user types, the area shows suggestions (REQ-SRCH-2), computed after the pause of P-SRCH-1; during the pause it keeps what it showed until the new suggestions arrive, and when nothing matches it shows nothing. Tapping one submits it: its text goes in the field, cut to P-FB-1, and the lookup runs on the whole text (D-241). |
| REQ-UI-7 | With an empty field, the area shows recent searches (REQ-USR-1). Tapping one submits it. A swipe deletes one, and a Clear button deletes all without asking (D-253). |
| REQ-UI-8 | A submit runs the lookup flow (`07` §1) and meets P-DEV-4 when the dictionary has the word. |
| REQ-UI-24 | In Debug builds only, a line under the suggestions shows the time of the last suggestion search (P-DEV-3) and the key list's load time and size (P-DEV-6), and a line under the cards shows the last lookup's time from the submit until its first card is on screen (P-DEV-4, D-369), so they can be read on a phone. A Release build never shows them, and nothing is logged (REQ-PRIV-6, D-240). |
| REQ-UI-32 | **The Timing check.** In a Debug build only, Settings has a row "Timing check", beside "Run evaluation" (D-294) and "Speech check" (REQ-UI-31). Once the key list is loaded, it runs the suggestion searches of P-DEV-3's benchmark, in their groups, and a set of exact lookups, on the full dictionary, through the same code as the search screen, and shows each group's 50th, 95th, and 99th percentiles and the key list's load time and size (P-DEV-6), which can be copied or shared. The searches and the figures live once, in `PronounceFlow`, for the Mac's benchmark and the screen. A Release build never shows it, and nothing is logged (D-369). |

## 3. Results (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-9 | **One card for each sound** (D-396). Every matching entry is shown, but one that says no more than a kind, without a context or a detail (`Entry.isBare`), when another entry of the spelling is of that kind and says which, and the other entries give the same pronunciations, each with every source it has there (D-428, D-465): the dictionaries' *Valdez*, vælˈdɛz, is a surname and "a place", and the place is Valdez, Alaska, vælˈdiz. The entries whose spellings have one merge key (REQ-KEY-4), alike apart from capitals and accents, and with the ʻokina left out (*Hawaiʻi* is *Hawaii*, D-428), are a group, and in a group each sound that is some entry's first `en-US` pronunciation has a card. Two pronunciations have the same sound as REQ-MRG-2 decides over all of the group's (D-215), with ɝ read as ɚ, and two that are respelled alike, in letters, capitals, and the line under a voiced th, are one too, directly or through others (D-464): *the* ðə and ðʌ are both THUH. Each `en-US` pronunciation of each entry goes on the card of its own sound when that sound has one, and else on the card of its entry's first; an original-language one goes on the card of its entry's first. A `name` without a context keeps to its own card a sound whose card only a `word` in small letters without a context makes (D-498): "yang" shows the word, YANG, then the surname, YAHNG and also YANG, and *Villa*, VEE-uh and also VIL-uh, is not on the card of *villa*. So an entry is on the card of each such sound it has: *Lima* has a card for Peru's ˈlimə and one for Ohio's ˈlaɪmə, and the surname, said both ways, is on both. The cards stand in the order of the first entry, in REQ-FLOW-4's order, whose first pronunciation they hold. A card that would only repeat an earlier one of its group is not shown: its pronunciations, and what it names, go on that card (D-412, D-428). The card keeps its place, each of its entries has its pronunciations in the entry's own order, and the card's own sound is the first of its first entry's (D-463): *Even*, typed with a capital, shows the word's EE-vuhn, then uh-VEN. A card that took in nothing keeps the sound it stands for. It would when each of its entries is on that card already; is a bare one of a kind that the earlier card names one of, as *Warhol*, a person, beside Andy Warhol (D-465); or is a `name` without a context, when something other than a `name` is on both cards, as the pastry *croissant* is, said both ways, or when the two cards' own sounds are nearly the same (REQ-CAT-5), with as many syllables and no weak diphthong that the other lacks: *Merkel* ˈmɝkəl, the surname, joins Angela Merkel, ˈmɛɹkəl, and *ally* ˈælaɪ keeps its card beside the name ˈæli. A card of another group whose spellings have the same letters (REQ-KEY-1) is not shown when its own sound is the same as an earlier card's (REQ-MRG-2) or respelled like it (D-464), and it names nothing that card does not: *O'Brien* beside *Obrien*, *Dr.* beside *Dr* (D-428); a name that keeps that card's sound on its own card (D-498) counts as named there, so *T'ang* stays with *Tang*. An entry without a sense or a detail names no more than any of its kind and context, so *viz.* is not shown beside *viz*, the adverb (D-455); beside a word split by its senses, the earlier cards must also have all of its sounds, so *secondhand* keeps its card beside *second hand*. A place or a person that is named keeps its card however little its sound differs: the surname Peabody is ˈpiˌbɑdi and Peabody, Massachusetts, ˈpibədi. *Washington*, whose state and surname are each said ˈwɔʃɪŋtən and ˈwɑʃɪŋtən, has one card with both; *Lima* keeps two, since each names a city that the other does not. |
| REQ-UI-10 | A card shows the spelling of its first entry in `sort` order, which is of the spelling's main kind (REQ-IDX-3); what it names; then its pronunciations. **What it names** is one meaning for each entry: its kind (named as P-ENT-1 shows it), sense, context, and detail. There is one line for each kind, in the order of the entries. A line begins with a **tag**, the kind and nothing else (D-440): "Word", "Place". Beside the tag of a word split by its senses stand its **uses**, one for each entry with a sense, joined by commas (D-430, D-440): the parts of speech, joined by commas too, of a verb's form only the form, and in parentheses its detail, which says which use it is: "noun (fish)", "noun, adjective (sound)", "noun, verb", "past tense". The first article that shares the line, a `word` with a context, explains the first use that is a noun and has no detail, or has the same: its context stands in the parentheses, or only the part of it that is in parentheses when the rest is the spelling ("Mate (drink)" would make "noun (drink)" of a bare "noun"), and its detail under the line; any other article is named there after "also", as "also Mate (drink)" is under *mate*, "noun (a South American tea)". Beside any other tag stands what names the line's first meaning: its context ("Peabody, Massachusetts"), or its detail when the context is empty or is the spelling itself ("U.S. state", "fish"), a `fiction` one its series. When the first meaning is no `word` and its spelling differs from the card's in capitals alone, that spelling stands first, before a "·", unless what names it has it already: "Name: Route · surname" on the card of *route*, but "Polish Mountain" on that of *polish*; alone when nothing names it; and beside the tag of the open full list (D-530). Under it stand the first meaning's detail, if it is not shown yet, without a last part in parentheses that holds a digit ("American basketball player", not "(born 1984)"), and "also" with the names of the next, P-CAT-7 meanings in all, joined by "; ". A button "N more" under the line opens the full list of that line's meanings, each with its whole detail, and closes it again. A meaning without a context or a detail is not listed when another of its line is on the card, nor is one that would read as another does, nor a `person` without them beside a `name` (D-412). A detail the AI wrote has "(AI)" after it, unless a source confirmed it (D-406, D-444). A guess that says only `word` has no line: nothing tells what it is (D-431). |
| REQ-UI-11 | **A card's pronunciations** are its own sound first, then its entries' other sounds in the order of the entries, then the original-language ones. The same sound from several entries is one pronunciation, in the text most of their sources give, each source counted once; of texts that as many give, the one from the highest-ranked source, then the first in code-point order. Only texts that are the same sound as the first entry's by REQ-MRG-2, with ɝ read as ɚ, count for this, not one that only reads the same (D-464). It has all their sources and references, and each of their notes once, one that only ends another left out, joined by "; " (D-396). Its label is the one its entries give it when they agree, an entry's `ai` or `guess` counting only when no other entry has the sound; when they do not agree, `american` on a card with an original-language pronunciation, else `common` for the card's own sound and `also` for another. Only the card's own sound is `common`: another that its entries call so is `also`, or `american` beside an original-language one (D-422). A `local` or `self` label that the card's own sound so loses stands after its own meaning's context: "Worcester, Massachusetts (local)", "Ed Koch (own pronunciation)". Any other sound that an entry labels `local` or `self` keeps that label, which its row says after the meanings that give it so: *Lancaster*'s ˈlæŋkstɚ is "Lancaster, Ohio (local)" (D-422), the mark once, and only for a sound that the entry itself labels so, or "Local" alone on a card with one meaning. The card's own sound stands first: its respelling (`03` §5), the only bold text on the card (D-441), with a line under the th of *this* wherever a respelling is shown (D-443), its IPA between slashes, and its note; above it "Local" or "Own pronunciation" when that is its label. The labels `common`, `also`, `american`, and `derived` are not shown (D-431). Every other sound is a row under one heading, **"Also said"**: its respelling, its IPA, and then, joined by "; ", whose it is, when the card's first meaning is not said so (the names of up to P-CAT-7 meanings that have it, a word's sense for a word: *Raleigh* ˈɹæli "Walter Raleigh", *ally* əˈlaɪ "verb", a meaning that is only its kind named only when no other is, D-455), and its note. At most P-UI-2 American English ones show, then a button "N more"; the original-language ones always show, last (REQ-PROD-4), each with its label and its IPA, without slashes, respelling, or note (D-168). Its label names the language in English, from the system's locale data, without region or script ("Italian (original)"); a code the system cannot name is shown as the code (D-129). **The native form** (D-472 to D-474) has one row for each language: the label, then each native spelling, a Chinese one's traditional form in parentheses after it, followed by its own sound where that is known, the spellings joined by ", ": "Japanese (original) 高橋 ta̠ka̠ha̠ɕi", "Chinese (original) 魏, 韦 (韋), 伟 (偉)". A spelling that differs from the card's in no more than capitals is not repeated: "Polish (original) kɔˈval.t͡ʂɘk". A sound without a spelling is left out where another form of the row has it with one; of two spellings that differ in capitals alone and sound alike only the first stays (D-521). Where neither a spelling nor a sound is known, the row says only the language: "Slovak name". The heading "Also said" stands only where a sound is under it. Characters are drawn as the row's language writes them, and a spelling written from right to left keeps its place in the row. Nothing on the card says that the pronunciation above is only the nearest that English comes; the row says it by itself. |
| REQ-UI-12 | **Weak answers are flagged, and only they are** (D-36). In the sheet that a card's Sources button opens (REQ-UI-14), and only there, every pronunciation, an original-language one included, shows its source line: "Source: " and the name, or "Sources: " and the names in rank order (P-SRC), joined by commas (D-126, D-130, D-378). A guess's sources are the engines that gave it, named in words in P-FB-3's order: the small model is "Small on-phone model" (D-259), and Apple's on-phone model "Apple Intelligence" (D-267). A pronunciation labeled `ai` or `guess`, or an original-language one that is not reviewed (D-320), always shows a clear warning in words, with an icon: "AI answer, may be wrong"; for a guess, whose word the dictionary does not have, "Not in the dictionary. This pronunciation is an AI guess and may be wrong." (D-529); or for an original-language one "May be wrong" (D-130, D-431). A `derived` sound with a part that only the AI gives has the AI answer's warning too (D-535). The warning stands on the card itself, under its sound. A sound that any source but `generated` gives on the card is not `ai` (REQ-UI-11), and an AI-written description has its own mark (REQ-UI-10, D-406). A pronunciation that has the override list among its sources adds a small "Checked" mark where its source line shows, unless it is `derived`: nobody checked a form the lookup built (D-248). Nothing else is added. |
| REQ-UI-13 | No source name opens a screen; Data sources is in Settings (D-378). The name Wikipedia is a link to the pronunciation's article, which opens in the browser at `https://en.wikipedia.org/wiki/` followed by the title, its spaces written as underscores and percent-encoded; with several articles, the one of the card's first meaning that has one (D-159, D-378, D-396). |
| REQ-UI-14 | Each card has a Sources button, a favorite button, and Copy and Share actions (D-14, D-439): at its top right a book, named "Sources", and a star, and a long press on the card offers all four (D-254, D-379). Sources opens a sheet with the card's sounds and the source line of each, so that every entry leads to its article (`09` §2). A card whose every sound is a guess has no Sources button, there or in the long press, since no source gave it (D-529). The copied and shared text is one line, with the card's first pronunciation only: the spelling, the context in parentheses when the card has one meaning and it has a context other than the spelling (D-396), or, without one, the uses its card names for a word split by its senses ("affect (verb)", "address (noun, verb)"), a colon, the IPA between slashes, a comma, and the respelling, its letters alone (D-443), as in `Worcester (Worcester County, Maryland): /ˈwʊɹstɚ/, WOOR-ster` and `fish: /fɪʃ/, FISH`. A pronunciation labeled `ai` or `guess` ends the line with " (may be wrong)" (D-252). The star is on when a favorite has the card's spelling and sound (REQ-USR-2, D-397). When a guess's card is replaced by a later engine's answer while it is shown, a favorite of the earlier card becomes the new card (D-280). |
| REQ-UI-15 | A derived result names what it was built from ("from *delulu*"). A corrected result has a line above it: "Showing results for *Worcester*. Search instead for *worcseter*."; the field keeps the query as typed (REQ-FLOW-6, D-249). A "Did you mean" list shows its words as buttons; tapping one puts it in the field, cut to P-FB-1, and looks it up whole, as tapping a suggestion does (D-249). |

## 4. States (REQ-UI)

| State | The area shows |
|---|---|
| Opening | A progress mark while the dictionary opens; search is disabled (D-241) |
| Empty field | Recent searches, or a one-line hint when there are none: "Type a word or a name, then tap Search." (D-130) |
| Typing | Suggestions, or nothing when none match (REQ-UI-6) |
| Found, derived, or saved | Entry cards |
| Corrected | The correction line, then entry cards |
| Guessing | A quiet progress mark while the small on-phone model answers, under any "Did you mean" words, then its card or "No pronunciation found" (D-269). Apple's on-phone model is off in every build (P-FB-4, D-303); were it on, the small model's card would show at once, the mark would stay while Apple's model answered, and cards would update in place (REQ-FB-6). The mark also shows while a saved guess is asked again (REQ-SAVE-2, D-269) |
| Nothing | "No pronunciation found", with any "Did you mean" words. Only when no step gave a result |
| Dictionary problem | A plain message that the dictionary is missing or too new for this version (REQ-DB-3): "This dictionary is too new for this version of the app. Update the app." when its schema version is newer than the app's, and otherwise "The dictionary is missing or damaged. Reinstall the app." (D-130). Search is disabled |

REQ-UI-16: the app shows no error from a model or from Apple's services
(REQ-FB-1). The only error the user can see is the dictionary problem,
shown too when a read fails in any step of the lookup, step 5's included,
unless the read was cancelled (REQ-FLOW-3, D-366 (q)).

REQ-UI-23: a submitted query that no step of the lookup answers shows
the Nothing state: "No pronunciation found", with any "Did you mean"
words (REQ-FLOW-3, D-241).

## 5. Favorites, settings, and credits (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-17 | Favorites lists saved entries, newest first, each with its spelling, the first of its card's lines of what it names (REQ-UI-10), and its first pronunciation as a card shows it: its respelling, underlined as on a card (D-443), IPA, note, and any warning (D-251), and its Listen button, a target of its own (D-335). Tapping one runs a lookup of its spelling. A swipe removes one (REQ-USR-2). |
| REQ-UI-18 | Settings has a Clear History button, which deletes all recent searches and saved answers after a confirmation, and every damaged copy of `user.sqlite` set aside (REQ-USR-7, D-358); favorites are kept (D-257). It has one choice, the speaking speed (REQ-UI-33), and no switch: the sources are a button on each card (REQ-UI-14, D-439), and Apple's on-phone model is off in every build (P-FB-4, D-303). |
| REQ-UI-19 | Data sources lists every source from the dictionary's `source` table, with its license, named in words (D-257), and its credit and a link. It says that AI sorted part of the entries into their categories, that it told which sounds of some words go with which part of speech, that it chose what comes first for spellings with several meanings (D-447), and that a description it wrote is marked "(AI)" unless a source confirmed it (D-406, D-432, D-444). It says that AI wrote how most names from around the world are said, as near as American English comes, and how their own languages write and say them (D-470, D-472). It says that the dictionary is CC BY-SA 4.0 and where to download it, with a link to the repository's latest release (`09` §2, D-250). |
| REQ-UI-20 | About shows the app version, the dictionary's data version, and links to the repository and the privacy policy (D-250). Licenses shows the license text of each bundled package and data source: this app's code, each package in the app, and each data source that has a license text (D-257). |

## 6. Speech (REQ-UI)

Each American English pronunciation can be heard: the system's US
English voice speaks it from its IPA, written in Apple's style (`03` §8).
The test of REQ-UI-21 failed in M1 with the IPA as stored, given to the
whole spelling (D-70), and passed in M21 with the IPA in Apple's style,
given to each word (D-333, `docs/early-checks.md` §6).

| ID | Rule |
|---|---|
| REQ-UI-21 | **The test.** On iOS 18.0, on the iPhone 16 simulator, and on the current iOS, on the owner's iPhone (D-64), the system speech engine speaks the 20 words of table 6.1 from their IPA with the system's default US English voice, and the owner judges each by ear against the IPA. Speech passes if at least 18 are right on both (D-65). It failed with the IPA as stored (D-70) and passed with the speech form of `03` §8 (D-333); the Speech check repeats it (REQ-UI-31). |
| REQ-UI-22 | **The Listen button.** Each American English pronunciation, one labeled `ai` or `guess` included, has a button that speaks it: a speaker icon at the end of its respelling line, on a card and on a Favorites row, where it is a target of its own; at accessibility text sizes it stands under the respelling (D-334, D-335). It shows only its icon, and its name is "Listen" (D-336). An original-language pronunciation has none (`03` §6). Nothing else speaks: not the long-press menu, Copy and Share, suggestions, or recent searches (D-342). |
| REQ-UI-28 | **What it says.** The card's spelling, each of its words carrying its speech form as REQ-SPK-2 pairs them, in the system's US English voice (P-ENT-4) at the speed chosen in Settings (REQ-UI-33). When the phone has no US English voice, no Listen button shows (D-342). |
| REQ-UI-29 | **One at a time.** A tap stops any word being said and speaks the tapped pronunciation from its start, on the same button too. A word being said is not cut off when the user searches again or leaves the screen: it plays to its end (D-366). Nothing on screen moves or changes while it plays (REQ-A11Y-4, D-342). |
| REQ-UI-30 | **Sound.** Speech plays when the phone is set to silent: the app's audio session is the playback session. While a word is said, other apps' audio is lowered and spoken audio, such as a podcast, pauses; when it ends, the app gives the audio back, so that they return (D-337). |
| REQ-UI-31 | **The Speech check.** In a Debug build only, Settings has a row "Speech check", beside "Run evaluation" (D-294), that lists the 20 words of table 6.1 and the examples of table 8.2, each with a Listen button that uses the same converter and player. A Release build never shows it (D-341). |
| REQ-UI-33 | **The speaking speed** (D-528). Settings has a row "Speaking speed", with "Very slow", "Slow", "Normal", and "Fast" (P-UI-6); it is normal until the user chooses another. Every Listen button speaks at it from the next tap on, in every window, and it is kept (REQ-USR-5). |
| REQ-UI-34 | **Several main sounds** (D-541). Where the card's first entry has more than one sound labeled `common`, or `derived main` in a form that the lookup built (REQ-WF-11), each of them stands as the card's own sound does (REQ-UI-11), large and with its own Listen button, in the entry's order, and none under "Also said". A line under them counts them: "Both are common in the US", or "All 3 are common in the US". A favorite's row shows them all, and Copy and Share give them all, joined by semicolons. The star still follows the first (REQ-USR-2). |

**Table 6.1. The speech test's words** (D-64, D-69)

Together they cover every sound of `03` §2, both stress marks, both
uses of the dot, and three pronunciations of several words. Most are
names that a voice reading the spelling would get wrong, so a right
answer shows that the IPA was used. Rows 1 to 7 are from `03` §7.

| # | Word | IPA |
|---|---|---|
| 1 | Peabody | ˈpibədi |
| 2 | Worcester | ˈwʊstɚ |
| 3 | Leominster | ˈlɛmɪnstɚ |
| 4 | Billerica | bɪlˈɹɪkə |
| 5 | Koch | kɑtʃ |
| 6 | drawing | ˈdɹɔ.ɪŋ |
| 7 | courtship | ˈkɔɹt.ʃɪp |
| 8 | pho | fʌ |
| 9 | Houston (the street in New York) | ˈhaʊstən |
| 10 | Yarmouth | ˈjɑɹməθ |
| 11 | Cairo (Illinois) | ˈkɛɹoʊ |
| 12 | Saoirse | ˈsɪɹʃə |
| 13 | Missouri (the older local form) | mɪˈzʊɹə |
| 14 | Versailles (Kentucky) | vɚˈseɪlz |
| 15 | Southwark | ˈsʌðɚk |
| 16 | La Jolla | lə ˈhɔɪə |
| 17 | Mount Desert | ˌmaʊnt dɪˈzɝt |
| 18 | Baton Rouge | ˌbætən ˈɹuʒ |
| 19 | Guyana | ɡaɪˈænə |
| 20 | Beijing | beɪˈdʒɪŋ |

## 7. Accessibility (REQ-A11Y)

| ID | Rule |
|---|---|
| REQ-A11Y-1 | Every control and card works with VoiceOver. A line of what a card names is read as one element, its tag first, without the tag's slash: "Language or people" (D-440). A pronunciation is read as any label, then its respelling, whose ī the voice is given as "igh" after a consonant and "eye" elsewhere, since it passes over the bar (D-451), and in a row of "Also said", itself a heading, whose it is; its IPA is a separate element, so VoiceOver does not read symbols in the middle of a sentence, and it is read as "IPA", then the IPA without its slashes ("IPA, ˈpibədi"). A native spelling is an element of its own, read in its own language (D-472); a Chinese name's traditional form is one too, after the simplified one, read as traditional (D-474). Its Listen button follows, read "Listen, button" (D-336). A card's spelling is a heading, so VoiceOver's rotor moves card to card. After a search, VoiceOver moves to the first card's spelling, the correction line, or "No pronunciation found" (D-331). |
| REQ-A11Y-2 | Text follows Dynamic Type through the largest accessibility sizes without being cut off. |
| REQ-A11Y-3 | No meaning is carried by color alone: a weak-answer flag has words and an icon. Light and dark appearance both meet system contrast, and the accent color meets P-UI-1 against each background it stands on (REQ-UI-27, D-329). |
| REQ-A11Y-4 | Reduce Motion is honored. |

## 8. Flow tests (REQ-UITEST)

The gate runs no UI tests (D-56). Each flow below is tested one level
below the screen instead: a Swift Testing test of the logic behind the
screen, in `PronounceFlow`, run on the Mac against the fixture
dictionary and stub engines (D-59, D-124). The screen itself is checked by hand, as exact steps in the
report of the milestone that builds the flow.

Each flow's ID is `REQ-UITEST-` followed by its number, so flow 1 is
REQ-UITEST-1 (D-241).

1. Type a word, submit, and see its card with IPA and respelling; for a
   word whose sound depends on its part of speech, a card for each.
2. Submit a word with one typo and see the correction line.
3. Submit a word the dictionary lacks and see a flagged guess.
4. Add a favorite, relaunch, and find it in Favorites.
5. Submit a word the dictionary lacks while a stub of Apple's on-phone
   model answers, and see its answer join the small model's guess
   (D-50).
6. Tap Listen on a card, and the stand-in voice is given the card's
   spelling with each word's speech form (D-342).

## 9. Name, icon, and look (REQ-UI)

| ID | Rule |
|---|---|
| REQ-UI-25 | The app's name on the home screen is P-VER-13, Say Me (D-327). |
| REQ-UI-26 | The app's icon is the pronunciation of *me*, the app's name's second word, as the app writes it, /mi/, drawn from simple shapes, with no font and no symbol, on a background of the accent color, in the light, dark, and tinted versions iOS shows, with wide clear space around it (D-328, D-367). |
| REQ-UI-27 | Buttons, links, the star, and the tags use the accent color, the icon's main color, with a light and a dark variant that each meet P-UI-1. A tag is its text and a thin border in that color, with nothing behind them (D-440). Every text is in the system font, the IPA included; no font is bundled (D-329). A card's texts have the styles of P-UI-5, so that each is found at a glance: the entry the largest, how it is said the only bold one, and what it names small (D-441). The line under the th of *this* (D-443) is the text's own underline, in the text's color. |
