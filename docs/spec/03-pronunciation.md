# 03 — Pronunciation rules

Everything here is implemented once, in `PronounceKit`, and used by the
app, the pipeline, and the models. Section 7 lists test vectors, and §8
has its own; every row is a required test.

## 1. Folding a spelling (REQ-KEY)

There are two foldings (A-3). The **search key** is loose: it decides
what a typed query matches. The **merge key** is strict: it decides
whether two sources mean the same spelling.

| ID | Rule |
|---|---|
| REQ-KEY-1 | Search key: (1) apply Unicode NFKD; (2) replace the letters of P-KEY-1, in either case (D-72); (3) remove combining marks; (4) lowercase; (5) delete the characters of P-KEY-2; (6) delete every character that is not a letter or a digit. |
| REQ-KEY-2 | An empty search key matches nothing. |
| REQ-KEY-3 | Alternate key: a spelling containing ä, ö, or ü, in either case, also gets the key made by applying P-KEY-3 before step 1 (D-72). |
| REQ-KEY-4 | Merge key: every apostrophe of P-KEY-2 first becomes `'` (D-72); then steps 1 to 4 of REQ-KEY-1; then every run of spaces or hyphens (P-KEY-5) becomes one space, and spaces at either end are removed, except that a hyphen starting or ending the spelling stays, written `-`, so *-able* and *able* stay apart (D-146). Nothing else is deleted, so *we're* and *were* stay apart. |
| REQ-KEY-5 | Tokens: a query is split into words at spaces, commas, hyphens, and slashes before folding, with spaces and hyphens as in P-KEY-5. Each word's search key is a token; a word whose search key is empty is dropped (D-73). |

## 2. American English IPA (REQ-IPA)

| ID | Rule |
|---|---|
| REQ-IPA-1 | The symbol set. Vowels: i ɪ eɪ ɛ æ ɑ ɔ oʊ ʊ u ʌ ə aɪ aʊ ɔɪ ɝ ɚ. Consonants: p b t d k ɡ f v θ ð s z ʃ ʒ h tʃ dʒ m n ŋ l ɹ j w. Stress: ˈ (primary) and ˌ (secondary). The `ɡ` is U+0261. ɜ is an input-only symbol: table 2.1 rewrites it (D-152). |
| REQ-IPA-2 | A pronunciation is the phonemes of each word in order, with one space between words and a stress mark directly before the first phoneme of each stressed syllable (syllables per REQ-SYL-1 to -3 and -5; REQ-SYL-4 changes only the respelling, D-77). It has no slashes, brackets, length marks, tie bars, or other characters. |
| REQ-IPA-3 | Two-letter phonemes are read greedily: eɪ aɪ aʊ oʊ ɔɪ tʃ dʒ. |
| REQ-IPA-4 | A dot is written between t and ʃ, d and ʒ, or ɔ and ɪ when they are separate phonemes with no stress mark between them (*courtship* ˈkɔɹt.ʃɪp, *drawing* ˈdɹɔ.ɪŋ). A dot appears nowhere else. |
| REQ-IPA-5 | A one-word, one-syllable pronunciation has no stress mark. In a pronunciation of several words, each stressed word keeps its marks. |
| REQ-IPA-6 | Every word has at least one vowel. A pronunciation of two or more syllables has at least one primary stress (D-78). A word has more than one primary stress only if its source gave more than one. |
| REQ-IPA-7 | The sequences of table 2.1 are always written in their canonical form. A stress mark between two symbols blocks a row, judged where the mark stands after normalizing: a row is blocked exactly when its ɹ directly precedes a stressed vowel (D-76), or opens a stressed syllable with a w or a j by REQ-SYL-3's rule for a marked pair (*Borui* ˌboʊˈɹweɪ, D-492). |
| REQ-IPA-8 | `normalize` turns any string of these symbols into this form (stress marks moved to syllable starts, table 2.1 and rules 4 and 5 applied) or fails. A string is valid exactly when normalizing it changes nothing. It fails on a stress mark with no vowel after it in its word, on two stress marks before one vowel, and on an empty string; it trims and collapses extra spaces and drops a dot that rule 4 does not call for, a lone dot included (D-79, D-152). A one-word pronunciation without a stress mark whose vowels are aɪ, aʊ, or ɔɪ and then ɚ, written so or made so by table 2.1, takes its primary stress on the first: *fire* /faɪɹ/ is ˈfaɪɚ, *hour* /aʊɚ/ is ˈaʊɚ (D-152). |
| REQ-IPA-10 | A pronunciation labeled `local` or `self`, and every pronunciation the override list gives, keeps the vowel its source gives before ɹ: the rows of table 2.1 that merge sounds do not apply to it, and it is normalized and checked without them (D-75). *marry* ˈmæɹi and *hurry* ˈhʌɹi stay as given. A pronunciation the lookup builds from such a pronunciation keeps the vowel too, and a composed one keeps it when any of its parts does (`07` §3, D-243): *Harry's* from a local ˈhæɹi is ˈhæɹiz. Every other rule applies. |
| REQ-IPA-11 | **The letters of an initialism stand apart** (D-459). Where a spelling, or a word of it, is said by the names of its letters (P-CONV-3), each name is a word of its own: *DNA* ˌdi ˌɛn ˈeɪ, *MIT* ˌɛm ˌaɪ ˈti, *SD card* ˌɛs ˈdi ˌkɑɹd. Otherwise REQ-SYL-3 would cut a name in two, and *DNA* would be dee-eh-NAY. The word's letters, digits, and & are read in order, its marks passed over (*a.m.*); the small s of a plural is no name (*TVs* ˌti ˈviz). A word written without a second capital or a period is read so only when its last name has the primary stress, as an initialism's has: *ok* oʊ ˈkeɪ, but not the bird *emu* or the moon *Io*. Each name keeps its stress, and of several primary ones only the last stays primary. The build writes the letters apart as its last step, so an importer and an answer of the review keep the form their source has; REQ-MRG-2 counts the two forms as one sound. |

**Table 2.1. Canonical sequences**

| Written | Canonical | When | Example |
|---|---|---|---|
| ɜɹ, ɜ, ʌɹ | ɝ | always | *nurse* nɝs, *hurry* ˈhɝi |
| ɝɹ, ɚɹ | ɝ, ɚ | the ɹ is not followed by a vowel (D-135) | *sirs* sɝz |
| əɹ | ɚ | the ɹ is not followed by a vowel | *letter* ˈlɛtɚ |
| ɚ | əɹ | a vowel follows | *arrive* əˈɹaɪv, *memory* ˈmɛməɹi |
| iɹ | ɪɹ | always | *hero* ˈhɪɹoʊ |
| eɪɹ, æɹ | ɛɹ | always | *carry* ˈkɛɹi |
| uɹ | ʊɹ | always | *tour* tʊɹ |
| oʊɹ | ɔɹ | always | *story* ˈstɔɹi |
| aɪɹ, aʊɹ, ɔɪɹ | aɪɚ, aʊɚ, ɔɪɚ | the ɹ is not followed by a vowel | *fire* ˈfaɪɚ |

The rows that merge sounds (ʌɹ, æɹ, and the tense vowels before ɹ)
follow General American (A-4). They do not apply to a pronunciation of
REQ-IPA-10, which keeps its source's vowel before ɹ (D-75).

## 3. Reading other notations (REQ-CONV)

Every reader below ends by normalizing (REQ-IPA-8). A reader never
guesses: an input it cannot read is rejected.

### 3.1 General IPA (REQ-CONV-1)

Used for Wiktionary, for Wikipedia's `{{IPA|en|…}}` strings, and for
model answers. These variants are accepted; any other symbol rejects the
string. The pipeline counts rejections by symbol (`05` §6), so this
table grows from evidence.

| Input | Read as |
|---|---|
| `/ /` or `[ ]` around the string | removed |
| two transcriptions joined by `~`, as in `/ˈɑ.θɚ/ ~ /ˈɒ.θɚ/` | each read on its own (D-143) |
| g; r, ɻ | ɡ; ɹ |
| o before ɹ | ɔ (D-143) |
| ː | removed |
| a tie bar; ʧ, ʤ | removed; tʃ, dʒ |
| the non-syllabic mark (as in aɪ̯) | removed |
| l̩ n̩ m̩; ɹ̩ | əl ən əm; ɝ if stressed, else ɚ |
| ɫ; ʍ, hw | l; w |
| ɒ | ɑ |
| ɜ˞, ɜː | ɝ |
| ˞ after a vowel other than ɜ | ɹ (D-143) |
| ɪɚ ɛɚ ʊɚ ɔɚ ɑɚ | ɪɹ ɛɹ ʊɹ ɔɹ ɑɹ |
| ɪər ɛər ʊər, the r optional or not | ɪɹ ɛɹ ʊɹ (*Saoirse* /ˈsɪəɹʃə/ is ˈsɪɹʃə, *square* /skwɛə(ɹ)/ skwɛɹ, D-216); after aɪ, aʊ, or another vowel ending in ɪ or ʊ, ə stays its own vowel (*Irish* ˈaɪəɹɪʃ) |
| ᵻ, ɨ; ᵿ | ɪ; ʊ |
| the nasal mark (as in ɑ̃) | removed before m, n, or ŋ; elsewhere ɑ̃ and ɒ̃ are ɑn and æ̃ is æn, as in §3.4, and any other nasal vowel rejects the string (D-143) |
| ʰ | removed (D-143) |
| x; ʔ | k; t before a syllabic n, l, or m (ʔn̩), and otherwise removed (D-153) |
| `'` and `,` used as stress marks | ˈ and ˌ |
| `‿` and `\|` between words | a space (D-143) |
| `.` | a syllable boundary: it keeps t.ʃ, d.ʒ, and ɔ.ɪ apart, and the sounds of a row of this table and h.w as well (D-153, D-366: *drawer* /ˈdɹɔ.ɚ/ is ˈdɹɔɚ, in two syllables), and is otherwise dropped; table 2.1 still applies across it (/ˈhiː.ɹoʊ/ is ˈhɪɹoʊ) |
| `(ɹ)` or `(r)` after a vowel | ɹ: the r that a transcription for both rhotic and non-rhotic accents marks as optional (D-141) |
| `(x)` | two readings, with and without x; at most P-CONV-1 distinct readings per string (D-85, D-153); a reading that is not valid is left out when another is valid (D-153) |
| `(ə)` before n, l, or m | one reading, with ə (D-199: *Russian* /ˈɹʌʃ(ə)n/ is ˈɹʌʃən only) |

Before the Wiktionary importer reads a transcription, it refuses one
written for another accent (D-141, D-198), and logs the evidence:

- a vowel pair of P-CONV-2 that American English lacks (əʊ, ɛə, ʌɪ, ɔʊ,
  ɛɪ, ɑɪ, ɑʊ, ʌʊ: *close* ˈklɔʊz, *hyphen* ˈhʌɪfən), with length marks,
  tie bars, the non-syllabic mark, and parentheses ignored inside it,
  and never from the second vowel of aɪ, aʊ, eɪ, oʊ, or ɔɪ (*fiery*
  ˈfaɪəɹi). ɛə is refused anywhere except before an r that no vowel
  follows;
- ɪə, ʊə, or ɛə before an r that a vowel follows (*precarious*
  pɹɪˈkɛəɹiəs, *serious* ˈsɪəɹiəs). Before an r that no vowel follows,
  they are read by the row for ɪər, ɛər, and ʊər above (D-216), and ɪə
  and ʊə without an r are two vowels American English has (*theater*);
- a word whose spelling has an r after a vowel and whose transcription
  has no r sound, judged word by word (*Northern Cyprus* ˌnɔðən
  ˈsaɪpɹəs), or over the whole string when the two do not have the same
  number of words.

### 3.2 Misaki (REQ-CONV-2)

Used for the Misaki dictionaries and for the small model's output.

| Misaki | IPA | Misaki | IPA | Misaki | IPA |
|---|---|---|---|---|---|
| A | eɪ | ʤ | dʒ | ɾ, T | t |
| I | aɪ | ʧ | tʃ | ʔn | tən |
| O | oʊ | ᵊ | ə | ʔ | t |
| W | aʊ | ᵻ | ɪ | ɜɹ | ɝ |
| Y | ɔɪ | ɐ | ə | əɹ | ɚ |

- A stress mark applies to the next vowel, wherever it stands. The
  dictionaries put it directly before the vowel; the small model's
  override table sometimes puts it before the consonants.
- Several stress marks before one vowel count as one mark, the primary
  if any of them is: the small model writes *Druck* as dɹˈˌʌk and *Ray*
  as ɹˈˈA. The dictionaries have none (D-261).
- The flap is always t. In the dictionary files it never stands for d
  (A-6).
- h followed by w is w (D-133), as in §3.1.
- The British-only symbols (a, Q, ɒ, ː) reject the string.

### 3.3 ARPAbet (REQ-CONV-3)

Used for CMUdict and AmEPD.

- Vowels: AA ɑ, AE æ, AH ʌ (ə when its stress digit is 0), AO ɔ, AW aʊ,
  AX ə, AXR ɚ, AY aɪ, EH ɛ, ER ɝ (ɚ when 0), EY eɪ, IH ɪ, IY i, OW oʊ,
  OY ɔɪ, UH ʊ, UW u.
- Consonants: B b, CH tʃ, D d, DH ð, F f, G ɡ, HH h, JH dʒ, K k, L l,
  M m, N n, NG ŋ, P p, R ɹ, S s, SH ʃ, T t, TH θ, V v, W w, Y j, Z z,
  ZH ʒ.
- Stress digit 1 is ˈ, 2 is ˌ, and 0 or none is unstressed.
- HH followed by W is w (D-133), as in §3.1.

### 3.4 Wikipedia's accent-neutral code (REQ-CONV-4)

Used for `{{IPAc-en}}`. The tokens are the template's parameters, after
the aliases in Wikipedia's own module are resolved: those of
Module:IPAc-en/phonemes as read on December 15, 2026, 95 symbols and 216
aliases. Any other token rejects the variant it is in (D-161).

| Wikipedia | American |
|---|---|
| b d ð f ɡ h j k l m n ŋ p s ʃ t θ v w z ʒ dʒ tʃ | unchanged |
| r; hw; x | ɹ; w; k |
| tj dj nj lj sj zj θj | t d n l s z θ |
| ʔ | t before a syllabic consonant, əl, ən, or əm (*Houghton* `ˈ h oʊ ʔ n̩` is ˈhoʊtən), as §3.1 reads it (D-153); otherwise removed (D-222) |
| iː uː ɑː ɔː; ɒ | i u ɑ ɔ; ɑ |
| æ ɛ ɪ ʊ ʌ ə eɪ aɪ aʊ oʊ ɔɪ i u əl ən əm | unchanged |
| ɑːr; ɔːr | ɑɹ; ɔɹ |
| ɒr | ɔɹ; ɑɹ in exactly these five spellings, by search key: *borrow*, *morrow*, *sorrow*, *sorry*, *tomorrow*, and in no word that holds one (*Tomorrowland* has ɔɹ, D-366) |
| ær, ɛr, ɛər | ɛɹ; ær is æɹ in a `local` pronunciation (D-163) |
| ɪr, ɪər; ʊr, ʊər | ɪɹ; ʊɹ |
| ɛəˈr, ɛəˌr; ɪəˈr, ɪəˌr; ʊəˈr, ʊəˌr | ɛ ˈɹ, ɛ ˌɹ; ɪ ˈɹ, ɪ ˌɹ; ʊ ˈɹ, ʊ ˌɹ: the stress mark stands before the ɹ (D-161) |
| ɜːr, ʌr, ɜː; ər | ɝ; ɚ; ʌr is ʌɹ in a `local` pronunciation (D-163) |
| aɪər aʊər ɔɪər | aɪɚ aʊɚ ɔɪɚ |
| juː; jʊər | ju; jʊɹ |
| ɒ̃; æ̃ | ɑn; æn; before m, n, or ŋ, with only a stress mark or a `.` between, ɑ; æ (D-187) |

- `_` and `nbsp` are word spaces (D-161). `.` is a syllable boundary, as
  in §3.1. `#`, `!`, and `!!` are ignored.
- `,_` separates variants, and each variant is read as its own
  pronunciation (D-161).
- `(` and `)` mark an optional part and give two readings; a variant
  gives at most P-CONV-1 distinct readings (D-161). A `j` that is the
  whole optional part, right after t, d, n, s, z, θ, l, ɹ, tʃ, dʒ, ʃ, or
  ʒ and before uː or ʊ, is left out instead: most Americans do not say it
  there (*Massachusetts* `tʃ|(|j|)|uː`, D-402).
- A variant that holds `-` or `–` anywhere, or `...`, is a partial
  pronunciation and is skipped (D-161).
- A variant of several words, each of one syllable, with no stress
  mark at all stresses each word (D-216: *Hun Sen* `h ʊ n _ s ɛ n` is
  ˈhʊn ˈsɛn), as §3.5 does for Moby. A word of more syllables without a
  mark still rejects the variant (D-78).
- `t` `ʃ` and `d` `ʒ` written as two tokens become tʃ and dʒ once
  REQ-IMP-4 has chosen the spelling the pronunciation is for, unless
  that spelling has t before sh in one word (*courtship*), or d before
  zh, s, or g (D-190); a stress mark between them keeps them apart.
  `AmericanIPA.joiningAffricates(spelling:form:)` does it, for any
  reader whose notation writes the two sounds alike.

### 3.5 Moby (REQ-CONV-5)

Fixed against Moby's file in M11 (D-179).

- Vowels: `/&/` æ, `/(@)/` ɛ, `/A/` ɑ, `/eI/` eɪ, `/E/` ɛ, `/i/` i,
  `/I/` ɪ, `/aI/` aɪ, `/Oi/` ɔɪ, `/AU/` aʊ, `/O/` ɔ, `/oU/` oʊ, `/u/` u,
  `/U/` ʊ, `/-/` ə, `/ju/` ju; `/E//(@)/` is one vowel ɛ (*Mary*) and
  `/&//U/` is aʊ (*countermarch*, D-192). `/@/` is ʌ in a stressed
  syllable and ə otherwise. `/@r/` and `/[@]/r` are ɝ in a stressed
  syllable and ɚ otherwise.
- Consonants: `/tS/` tʃ, `/dZ/` dʒ, `/S/` ʃ, `/Z/` ʒ, `/T/` θ, `/D/` ð,
  `/N/` ŋ, `/hw/` w, `/j/` j, `/z/` z, `/x/` k (as §3.1 reads x). Bare
  b d f h k l m n p s t v w z are themselves; bare g is ɡ, bare r is ɹ,
  and bare sh is ʃ (*youngish*, D-192). A bare consonant letter written
  twice in a row is one sound (*donna* `nn`, *Herrera* `rr`, D-192), and
  a stress mark between the two does not part them.
- `t/S/` and `d/Z/` are tʃ and dʒ, as Moby writes the affricate in most
  of its lines (*charlie*), unless the headword spells t before sh in
  one word (*courtship*, *Wiltshire*) or d before zh, s, or g, where
  they stay two sounds (D-190). The reader is given the headword.
- Each symbol in slashes has its own pair of slashes, so two in a row
  are written `/eI//S/`. ɔɪ is written `//Oi//`.
- `'` is ˈ and `,` is ˌ, each applying to the next vowel. `_` is a word
  space. A word of one syllable with no mark is stressed: with the
  primary stress when it is alone or when no word of the pronunciation
  has a mark (*bass horn* `b/&/s_h/O/rn` is ˈbæs ˈhɔɹn, D-179), and with
  a secondary one inside a phrase that has a mark elsewhere (D-191). So
  its `/@/` is ʌ and its `/@r/` ɝ (*cup* is kʌp).
- Any other token rejects the row, including the foreign sounds. A
  slashed group that only begins a symbol of the table is named with
  the character after it (`/[@]/R`, R2-23).

### 3.6 Respelling keys (REQ-CONV-6)

Both sources write syllables with hyphens and put the stressed syllable
in capitals. The tables were fixed against M1's saved pages in M11
(D-173 to D-175). A syllable is read by taking the longest spelling of
its table first.

- **Say How?** ā eɪ, ä ɑ, a æ, â ɛ, ē i, e ɛ, ī aɪ, i ɪ, ō oʊ, o ɑ, ô ɔ,
  oo u, ü ʊ, u ʌ, ûr ɝ, yoo ju, ə ə, ər ɚ, ch tʃ, j dʒ, kh k, oi ɔɪ,
  ou aʊ, sh ʃ, zh ʒ, th θ, ng ŋ, g ɡ, y j, r ɹ; x ks and c k, and the
  look-alike schwas ǝ (U+01DD) and ә (U+04D9) are ə (D-174). Other
  consonant letters are themselves, except q, which rejects the row. A
  row marked [D], [N], or [R] is rejected.
- **VOA** ah ɑ, eh ɛ, ih ɪ, ay eɪ, ee i, eye aɪ, oh oʊ, yoo ju, aa æ,
  oo u, oy ɔɪ, ow aʊ, aw ɔ, ss s, zh ʒ, sh ʃ, ch tʃ, j dʒ, th θ, ng ŋ.
  "uh" is ʌ in a stressed syllable and ə otherwise. From VOA's own key:
  a syllable that is only *a* is eɪ, eee i, aah æ, sss s, and c k. Also
  gh ɡ, kh k, ck k, and air ɛɹ; er, err, ir, and ur are ɝ in a stressed
  syllable and ɚ otherwise; or is ɔɹ and ar ɑɹ. An h after a vowel that
  this key spells without one is silent (*OOH-tahr* is ˈutɑɹ, D-455); a
  second h after ah, eh, ih, oh, or uh is a sound. A vowel letter a, e, i,
  o, or u before a consonant letter other than h, r, w, or y in its
  syllable is æ, ɛ, ɪ, ɑ, or, as "uh" is, ʌ or ə; o that ends a syllable
  is oʊ. Other consonant letters are themselves, with g ɡ, r ɹ, and y j
  (D-173), except x and q, which reject the row (D-197). A y after a
  consonant in a syllable that has no other vowel is aɪ (*DRY-foos* is
  ˈdɹaɪfus, D-197); a syllable that is only *Y* is j. A hyphen with a
  space on each side is a hyphen inside a word: *SHAHRL duh - GOHL* is
  read as *SHAHRL duh-GOHL* (D-366). The key is informal, so a syllable
  that does not parse rejects the row.
- **Both** (D-174, D-175, D-197): a consonant sound read twice in a row,
  in a syllable or across a hyphen, is one, whether its letter is
  doubled (*JEFF*, *an-NEE*) or two spellings give it; tch is tʃ;
  n before k in the same syllable is ŋ (*BLANK*); hw is w, as in §3.1
  (*HWÄN* is wɑn). A capitalized syllable without a vowel adds no stress
  of its own (*T-ERR-K*), and every capitalized syllable of a word is a
  primary stress, so a word can have several (*GÔR-bä-CHOF*).
  A syllable that reads as no English syllable rejects the row (D-197):
  one with two vowels (Say How?'s au and ee, *SHAUN*, *LEE-sə*), one
  with h after a consonant inside it (VOA's wh and who, *who-lee-AHN*,
  *shh*), and one that begins with h after a consonant at a hyphen with
  no vowel yet in its word (*SH-HOW*, *TS-HOW*). An h at a hyphen after
  a syllable that has a vowel opens the next syllable (*HOR-hay*,
  *mihk-hah-EEL*).

### 3.7 Pinyin (REQ-CONV-7)

Pinyin is the standard spelling of Mandarin in Latin letters. Each of its
410 syllables is always said one way, so this table says every name spelled
in it, as near to the Chinese as an American can come (D-485, D-486). It is
the source `pinyin`. `05` §4 says which names it says (REQ-MRG-14), and `07`
§3 what it says on the phone (REQ-WF-7, D-488).

**Opening consonants.** b b, p p, m m, f f, d d, t t, n n, l l, g ɡ, k k,
h h, j dʒ, q tʃ, x ʃ, zh dʒ, ch tʃ, sh ʃ, r ɹ, z dz, c ts, s s. The h of hu
before a vowel stays, an exception to D-133: *Huang* is hwɑŋ, not wɑŋ.

**Finals.**

| Final | Sound | Final | Sound | Final | Sound |
|---|---|---|---|---|---|
| a | ɑ | i | i | u | u |
| o | oʊ | ia | jɑ | ua | wɑ |
| e | ʌ | ie | jɛ | uo | woʊ |
| ai | aɪ | iao | jaʊ | uai | waɪ |
| ei | eɪ | iu | joʊ | ui | weɪ |
| ao | aʊ | ian | jɛn | uan | wɑn |
| ou | oʊ | in | ɪn | un | ʊn |
| an | ɑn | iang | jɑŋ | uang | wɑŋ |
| en | ʌn | ing | ɪŋ | ü, v | u |
| ang | ɑŋ | iong | jʊŋ | üe, ue, ve | wɛ |
| eng | ʌŋ | ong | ʊŋ | | |

After j, q, and x, uan is wɛn and un is un. The i of *zhi*, *chi*, *shi*,
and *ri* is ɝ, and that of *zi*, *ci*, and *si* is ʌ.

**Syllables without a consonant.** a ɑ, o oʊ, e ʌ, ai aɪ, ei eɪ, ao aʊ,
ou oʊ, an ɑn, en ʌn, ang ɑŋ, er ɑɹ, yi ji, ya jɑ, ye jɛ, yao jaʊ, you joʊ,
yan jɛn, yin jɪn, yang jɑŋ, ying jɪŋ, yong jʊŋ, wu wu, wa wɑ, wo woʊ, wai
waɪ, wei weɪ, wan wɑn, wen wʌn, wang wɑŋ, weng wʌŋ, yu ju, yun jun; and, in
two English syllables, yue ju and ɛ, yuan ju and ɛn.

**Which finals each consonant has** is the list of Mandarin's syllables:
one that Mandarin lacks (*fi*, *shong*) is not pinyin.

**Stress.** The last syllable of a word has the primary stress and each
other the secondary. But a syllable that ends in ʌ before others is weak, ə
without a mark, when it is the first, or when its opening has no ts, dz, w,
or j: *Zemin* dzəˈmɪn, *Deguang* dəˈɡwɑŋ. A name of one syllable has no mark
(REQ-IPA-5). Each word of a name with a space has its own stress.

**Reading a spelling.** A spelling is read by its search key (REQ-KEY-1),
apart from where an apostrophe, a hyphen, or a space cuts it, as whole
syllables only, at most P-PIN-2 between two cuts: *Hsien* and *Tsai* are not
pinyin. Where the number of the name's Chinese characters is known, it has
as many syllables, and otherwise the fewest it can. Of several ways left,
the one nearest the known sound of the name is read (the AI's, who was given
the characters: *Changen* is chang-en), and then the one without an
apostrophe lacking, which pinyin writes before a syllable inside a word that
begins with a, o, or e: *Xi'an*, but *Xian*, and *Fangan* fan-gan.

## 4. Syllables (REQ-SYL)

| ID | Rule |
|---|---|
| REQ-SYL-1 | Each vowel is the nucleus of one syllable. |
| REQ-SYL-2 | A vowel ɑ, ɔ, ɛ, ɪ, or ʊ directly followed by ɹ takes that ɹ into its nucleus (ɑɹ ɔɹ ɛɹ ɪɹ ʊɹ), unless a stressed vowel directly follows the ɹ, or the ɹ opens the next syllable as part of a marked pair (REQ-SYL-3). In the respelling, when the vowel before the ɹ is stressed, only a primary stress after the ɹ stops it (D-134, D-137). |
| REQ-SYL-3 | Consonants before the first nucleus open the first syllable, and consonants after the last nucleus close the last. Between two nuclei, the longest run of consonants that ends the cluster and is a legal onset opens the next syllable; the rest close the previous one. Legal onsets: any single consonant except ŋ; pl pɹ bl bɹ tɹ dɹ kl kɹ ɡl ɡɹ fl fɹ θɹ ʃɹ sl; tw dw kw ɡw sw θw; sp st sk sm sn sf; spl spɹ stɹ skɹ skw; and, only before u or ʊ, pj bj fj vj kj ɡj mj hj spj skj. The rule holds across the parts of a compound too, where a source marks the split elsewhere: *walkway* is ˈwɔˌkweɪ, respelled WAW-kway (D-347). **A marked pair** (D-492): where the source puts its stress mark right before ts or dz, alone or with w or j after it, or before one other consonant (not ŋ, w, or j) with w or j after it, and the vowel follows, that run opens the syllable though it is no legal onset elsewhere: ˌbaʊˈʃjɑŋ (*Baoxiang*) is bow-SHYAHNG, duˈbwɑ (*Dubois*) doo-BWAH. Without a mark there nothing changes: *million*, *dishwasher*. The accepted answers of the review, given before this, know a sound by the cut without this rule, so the build applies the review to the entries in that form and then gives each sound its own text back (REQ-REV-5). |
| REQ-SYL-4 | If a stressed syllable's nucleus is ɪ, ɛ, æ, ʌ, or ʊ (with no ɹ) and rule 3 left it no closing consonant, it takes the first consonant of the next syllable, unless that consonant is h, j, w, or ɹ (D-80), or is the only consonant before a syllable with primary stress (D-214: *Des Moines* ˌdɛˈmɔɪn is deh-MOYN, *Brevoort* breh-VORT), or the next syllable begins with a marked pair, which stays whole (D-492: ˌmʌˈʃjɛn is muh-SHYEN). English syllables do not end in those vowels: this gives PIT, not PIH, in *epitome*. This rule changes only the respelling, not where stress marks stand (D-77). |
| REQ-SYL-5 | Syllables do not cross a word space. |

## 5. Respelling (REQ-RSP)

| ID | Rule |
|---|---|
| REQ-RSP-1 | A respelling is built one syllable at a time: the letters of the opening consonants, then the nucleus, then the closing consonants. Syllables of a word are joined with hyphens, and words with spaces. |
| REQ-RSP-2 | A syllable with primary stress is in capitals, and so is the only syllable of a one-word pronunciation (D-18). Every other syllable is in lower case, including one with secondary stress (D-17). |
| REQ-RSP-3 | Vowels are written per table 5.1. "Closed" means the syllable has a closing consonant. |
| REQ-RSP-4 | aɪ is ī in every syllable, the long i of printed dictionaries (U+012B, and Ī, U+012A, in a stressed one), so that *wind*, to turn, is WĪND and the moving air WIND (D-451). |
| REQ-RSP-5 | Consonants are written per table 5.2. The th of *this*, ð, has the letters of the th of *thin* and a line under them, the one mark a respelling has that is no letter (D-443): the converter gives the letters and says which of them are underlined, and the app draws the line; text alone, such as a copied line, has the letters without it. An s is "ss" when it is the syllable's only closing consonant. ŋ is "n" when k or ɡ follows it in the same syllable. A stressed æ or ʌ directly followed by an ɹ that starts an unstressed syllable takes that ɹ as its closing consonant, written "rr": *marry* ˈmæɹi is MARR-ee, *hurry* ˈhʌɹi is HURR-ee (D-81). Only a pronunciation of REQ-IPA-10 can meet this case. |
| REQ-RSP-6 | A respelling is made only for an American English pronunciation, and only by this converter. It is never stored and never taken from a source or a model. |

**Table 5.1. Vowels**

| IPA | Open | Closed | IPA | Always | IPA | Always |
|---|---|---|---|---|---|---|
| ɪ | ih | i | i | ee | aʊ | ow |
| ɛ | eh | e | eɪ | ay | ɔɪ | oy |
| ʌ | uh | u | ɑ | ah | ɝ | ur |
| æ | a | a | ɔ | aw | ɚ | er |
| ə | uh | uh | oʊ | oh | ɑɹ, ɔɹ | ar, or |
| ʊ | uu | uu | u | oo | ɛɹ, ɪɹ, ʊɹ | air, eer, oor |
| | | | aɪ | ī | | |

**Table 5.2. Consonants**

p b t d k f v z h m n l w are themselves. ɡ is g, θ is th, ð is th with a line under it (D-443),
ʃ is sh, ʒ is zh, tʃ is ch, dʒ is j, ŋ is ng, ɹ is r, j is y, s is s.

## 6. Original-language IPA (REQ-IPA-9)

A pronunciation in another language is stored as its source gives it:
the current IPA chart's letters and diacritics, its marks for stress,
length, and tone, the syllable dot, and the linking mark, and ˀ (U+02C0),
a catch in the throat, which Vietnamese needs (D-499: *Nguyễn*,
ŋwiən˦ˀ˥), with one space between words (D-82), `|` and `‖` refused (D-151); in Unicode NFC,
without slashes or brackets, and at most P-ENT-6 characters (D-83). Any other character rejects it, and the
pipeline counts rejections by symbol (`05` §6), so this list grows from
evidence. It is not normalized, never respelled, and never spoken
(D-334). A native form may have none: a sound that nobody is sure of is
left out (REQ-ENT-10, D-473).

## 7. Test vectors

**Respelling.** Each row checks normalizing, syllables, and respelling.

| Word | IPA | Respelling |
|---|---|---|
| Peabody | ˈpibədi | PEE-buh-dee |
| epitome | ɪˈpɪtəmi | ih-PIT-uh-mee |
| Leominster | ˈlɛmɪnstɚ | LEM-in-ster |
| Worcester | ˈwʊstɚ | WUUSS-ter |
| Massachusetts | ˌmæsəˈtʃusɪts | mass-uh-CHOO-sits |
| pronunciation | pɹəˌnʌnsiˈeɪʃən | pruh-nun-see-AY-shuhn |
| situationship | ˌsɪtʃuˈeɪʃənʃɪp | sich-oo-AY-shuhn-ship |
| electric | ɪˈlɛktɹɪk | ih-LEK-trik |
| Billerica | bɪlˈɹɪkə | bil-RIK-uh |
| Koch | kɑtʃ | KAHCH |
| price | pɹaɪs | PRĪSS |
| ice | aɪs | ĪSS |
| tiny | ˈtaɪni | TĪ-nee |
| idea | aɪˈdiə | ī-DEE-uh |
| Paris | ˈpɛɹɪs | PAIR-iss |
| story | ˈstɔɹi | STOR-ee |
| arrive | əˈɹaɪv | uh-RĪV |
| hurry | ˈhɝi | HUR-ee |
| fire | ˈfaɪɚ | FĪ-er |
| button | ˈbʌtən | BUT-uhn |
| think | θɪŋk | THINK |
| finger | ˈfɪŋɡɚ | FING-ger |
| music | ˈmjuzɪk | MYOO-zik |
| drawing | ˈdɹɔ.ɪŋ | DRAW-ing |
| courtship | ˈkɔɹt.ʃɪp | KORT-ship |
| Des Moines | dɪ ˈmɔɪn | dih MOYN |
| Brevoort | ˌbɹɛˈvɔɹt | breh-VORT |
| Dubois | duˈbwɑ | doo-BWAH |
| feng shui | ˌfʌŋˈʃweɪ | fung-SHWAY |
| walkway | ˈwɔˌkweɪ | WAW-kway |
| million | ˈmɪljən | MIL-yuhn |
| dishwasher | ˈdɪʃˌwɑʃɚ | DISH-wah-sher |

**Conversion.**

| Notation | Input | American IPA |
|---|---|---|
| Misaki | `bˈʌʔn` | ˈbʌtən |
| Misaki | `pˈibˌɑdi` | ˈpiˌbɑdi |
| Misaki | `ɹˈIɾəɹ` | ˈɹaɪtɚ |
| Misaki | `stɹˈɔŋ` | stɹɔŋ |
| ARPAbet | `ER0 AY1 V` | əˈɹaɪv |
| ARPAbet | `K AE1 R IY0` | ˈkɛɹi |
| ARPAbet | `F AY1 R` | ˈfaɪɚ |
| ARPAbet | `HH IY1 R OW0` | ˈhɪɹoʊ |
| ARPAbet | `K AO1 CH` | kɔtʃ |
| Wikipedia | `ˈ w ʊ s t ər` | ˈwʊstɚ |
| Wikipedia | `k ɒ tʃ` | kɑtʃ |
| General IPA | `/dɪˈluː.luː/` | dɪˈlulu |

**Pinyin** (REQ-CONV-7).

| Name | American IPA | Respelling |
|---|---|---|
| Ci | tsʌ | TSUH |
| Shi | ʃɝ | SHUR |
| Cao | tsaʊ | TSOW |
| Wang | wɑŋ | WAHNG |
| Huang | hwɑŋ | HWAHNG |
| Yuan | ˌjuˈɛn | yoo-EN |
| Zhuge | ˌdʒuˈɡʌ | joo-GUH |
| Xuanzang | ˌʃwɛnˈdzɑŋ | shwen-DZAHNG |
| Zemin | dzəˈmɪn | dzuh-MIN |
| Baocai | ˌbaʊˈtsaɪ | bow-TSĪ |

**Folding.**

| Spelling | Search key | Merge key |
|---|---|---|
| Einspänner | einspanner, and einspaenner | einspanner |
| O’Brien | obrien | o'brien |
| Wilkes-Barre | wilkesbarre | wilkes barre |
| St. Louis | stlouis | st. louis |
| -able | able | -able |
| we're | were | we're |
| Łódź | lodz | lodz |
| Kauaʻi | kauai | kaua'i |
| Geʽez | geez | ge'ez |

## 8. The speech form (REQ-SPK)

What the system's US English voice is given when it speaks an American
English pronunciation (`06` §6, D-333): the IPA in the style Apple's
voice reads, which M21's check found it says right
(`docs/early-checks.md` §6). Tables 8.1 and 8.2 are test vectors.

| ID | Rule |
|---|---|
| REQ-SPK-1 | The speech form of each word of a pronunciation writes its syllables (REQ-SYL-1 to -3 and -5, not REQ-SYL-4) with a dot between each two, and each stress mark where the pronunciation has it, at the start of its syllable, after the dot (D-338). A tie bar, U+0361, joins the two letters of each two-letter phoneme of REQ-IPA-3: e͡ɪ a͡ɪ a͡ʊ o͡ʊ ɔ͡ɪ t͡ʃ d͡ʒ. A dot that REQ-IPA-4 writes inside a syllable stays. Every other symbol is written as stored: ɹ and ɡ stay, since M21's check heard no difference with plain r and g. *Mount Desert* ˌmaʊnt dɪˈzɝt has the speech forms ˌma͡ʊnt and dɪ.ˈzɝt. |
| REQ-SPK-2 | Each word's speech form goes on one word of the spelling, in order (D-339): the spelling split at spaces (P-KEY-5), when that gives as many words as the pronunciation has; else split at every separator of REQ-KEY-5 (spaces, commas, hyphens, and slashes), empty pieces dropped, when that does; otherwise the pronunciation's speech forms, joined by spaces, go on the whole spelling. Each word gets its own, as Apple's developer forum advises: M1's test, which gave the IPA to the whole spelling, failed (D-70). |
| REQ-SPK-3 | A speech form is made only for an American English pronunciation, only by this converter, each time it is spoken. It is never stored (REQ-ENT-8, D-342). |

**Table 8.1. The speech forms of table 6.1's words** (D-338)

| # | Word | IPA | Speech form |
|---|---|---|---|
| 1 | Peabody | ˈpibədi | ˈpi.bə.di |
| 2 | Worcester | ˈwʊstɚ | ˈwʊ.stɚ |
| 3 | Leominster | ˈlɛmɪnstɚ | ˈlɛ.mɪn.stɚ |
| 4 | Billerica | bɪlˈɹɪkə | bɪl.ˈɹɪ.kə |
| 5 | Koch | kɑtʃ | kɑt͡ʃ |
| 6 | drawing | ˈdɹɔ.ɪŋ | ˈdɹɔ.ɪŋ |
| 7 | courtship | ˈkɔɹt.ʃɪp | ˈkɔɹt.ʃɪp |
| 8 | pho | fʌ | fʌ |
| 9 | Houston (the street in New York) | ˈhaʊstən | ˈha͡ʊ.stən |
| 10 | Yarmouth | ˈjɑɹməθ | ˈjɑɹ.məθ |
| 11 | Cairo (Illinois) | ˈkɛɹoʊ | ˈkɛɹ.o͡ʊ |
| 12 | Saoirse | ˈsɪɹʃə | ˈsɪɹ.ʃə |
| 13 | Missouri (the older local form) | mɪˈzʊɹə | mɪ.ˈzʊɹ.ə |
| 14 | Versailles (Kentucky) | vɚˈseɪlz | vɚ.ˈse͡ɪlz |
| 15 | Southwark | ˈsʌðɚk | ˈsʌ.ðɚk |
| 16 | La Jolla | lə ˈhɔɪə | lə ˈhɔ͡ɪ.ə |
| 17 | Mount Desert | ˌmaʊnt dɪˈzɝt | ˌma͡ʊnt dɪ.ˈzɝt |
| 18 | Baton Rouge | ˌbætən ˈɹuʒ | ˌbæ.tən ˈɹuʒ |
| 19 | Guyana | ɡaɪˈænə | ɡa͡ɪ.ˈæ.nə |
| 20 | Beijing | beɪˈdʒɪŋ | be͡ɪ.ˈd͡ʒɪŋ |
| 21 | Deutsch (the surname) | dɔɪt.ʃ | dɔ͡ɪt.ʃ |
| 22 | Weltschmerz | ˈvɛlt.ʃˌmɛɹts | ˈvɛlt.ʃ.ˌmɛɹts |

Rows 21 and 22 keep a dot inside a syllable (REQ-IPA-4): t then ʃ, not the affricate tʃ. They were added in R4 (D-366 (p)) and wait for the owner's ear in the Speech check; if the dot sounds like a break between syllables, that is decided then.

**Table 8.2. Pairing with the spelling** (REQ-SPK-2, D-339)

| Spelling | IPA | Each word of the spelling, with its speech form | Split at |
|---|---|---|---|
| Baton Rouge | ˌbætən ˈɹuʒ | *Baton* ˌbæ.tən; *Rouge* ˈɹuʒ | spaces |
| Wilkes-Barre | ˈwɪlksbɛɹi | *Wilkes-Barre* ˈwɪlks.bɛɹ.i | spaces |
| Aix-en-Provence | ˌeɪks ɑn pɹoʊˈvɑns | *Aix* ˌe͡ɪks; *en* ɑn; *Provence* pɹo͡ʊ.ˈvɑns | every separator |
| Fond du Lac | ˈfɑndəlæk | *Fond du Lac* ˈfɑn.də.læk | none: the whole |
| Grand Prix | ɡɹænˈpɹi | *Grand Prix* ɡɹæn.ˈpɹi | none: the whole |
| etc. | ɪt ˈsɛtɹə | *etc.* ɪt ˈsɛ.tɹə | none: the whole |
