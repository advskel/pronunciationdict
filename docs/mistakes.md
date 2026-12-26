# Mistakes, and how not to repeat them

The agent's own mistakes, newest milestone first (D-493). It is read before a milestone or review is planned or
begun. An entry is added as soon as the mistake is found, not at the end, and says what happened, why, and what to do
instead. A mistake that happens again changes its entry: the rule did not work, so it is made stronger, best of all
into a check that a command makes.

What belongs here is a wrong step in the work: a claim that was not checked, a check that was skipped or misread, a
tool used wrongly, a rule of the repository passed over. A fault in the app is a finding of a review
(`docs/reviews/`), and a gap in the spec a question (`OPEN_QUESTIONS.md`). No line of a private reference dictionary
is ever written here (D-434).

## M34's planning (December 25, 2026)

- **A costly step was put to the owner by how much it changes, not by whether the change is right.** The question said
  that a second AI changes 3.0% of the sounds, and the owner chose it for 2.7 million names and people. Tested
  afterwards against published guides, it had turned as many right sounds wrong as wrong ones right, so the owner had
  to be asked again.
  **Instead:** before a step is offered, measure on items whose right answer is known (`data/eval/`, a guide in
  `data/work/`) how many it puts right and how many it spoils, and give the owner both numbers. "It changed n%" is no
  reason for it.
- **A large run was planned at the cost of the last one.** The plan spoke of 38,800 batches and one to four weeks. The
  owner asked whether a cheaper model would do, and a test for a few dollars found a way that costs a ninth.
  **Instead:** before a run of more than about 100 batches, try the cheaper model, a shorter answer, and a direct call
  in place of a subagent on the test names, and price each from the tokens it used.

## M33 (December 25, 2026)

- **The gate was started on a tree that failed lint.** A comment line had 102 characters. `make lint` ran right
  before, but its output was cut to two lines and joined to the gate with `;`, so nobody saw that it had failed, and
  the gate ran 50 minutes for nothing.
  **Instead:** join them with `&&`: `make format && make lint && make check`. Never pipe a check into `tail` or `grep`
  without printing its exit code too. Lint again after the last edit, a comment included.
  **Again the same day:** a script that edited four documents stopped at the last, and the commit after it ran all the
  same, without `PLAN.md`. The correction then changed M32's row, which ends in the same words, and was caught in the
  diff. **So, for every command and not only checks:** a step that relies on the one before is joined with `&&`, a
  commit above all; and an edit by script names the row it means and stops unless it finds exactly one.
  **And in M34's planning:** eight calls to a model were started after the script that writes their instructions had
  failed; only the missing file kept them from being asked for nothing. **So** a command of more than one step begins
  with `set -e`, in scratch work too.
- **A long run was started without looking at the battery.** The power gate runs once, when a command begins, and the
  Mac ran out hours later, in the middle of the gate.
  **Instead:** run `.claude/scripts/power-gate.sh` again before each run of more than ten minutes (a dictionary build,
  an analyzer, the gate), and read the battery line: "OK" is also what it says at 3% while charging.
- **The dictionary was built three times.** The first build showed that the new drop rows removed *Ci*, *Ge*,
  *Xudong*, and the brand *GE*; the second, that Wikidata spells one of them *Xùdōng*, so that comparing exact text
  missed it.
  **Instead:** before a full build, look up in `data/work/*.jsonl` every record that a new data row or rule touches, in
  each source's own spelling, and test those records. Compare names by merge key, as the merge does, never by text.
- **The analyzer was cut off twice, then failed on files edited while it ran.** Its timeout was shorter than its run,
  which takes over 15 minutes for the pipeline.
  **Instead:** run `make analyze-PronouncePipeline` in the background without a timeout, not beside a build, and leave
  that package's files alone until it ends.
- **A figure was written into the history before it was checked.** It said that only *maxune* was no longer corrected;
  the count then showed *dixue* too.
  **Instead:** run the count first and copy the number from its output. A sentence with "only", "every", or "none"
  needs a query that would have shown the exception. **Planning notes count too:** in M34's, "no first sound changes"
  and "the rule would answer *Wiliam*" stood without a query, and both were wrong.
- **A rule of the app's cards changed what the review's answers do.** M34's first part changed `CardShare` (D-498) and
  passed the gate, but `ReviewCards` in the pipeline builds its questions with the same code. The next build gave 26
  names another first sound (*Math*, *Arena*), which only the comparison of every entry with the last dictionary showed.
  **Instead:** before changing shared code, `grep` for every package that uses it, `PronouncePipeline` included; and
  compare every entry and sound of a new dictionary with the last one's, not only a list of searches.
