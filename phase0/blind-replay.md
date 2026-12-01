# Step d: blind replay

Replays past incidents in fresh agent sessions, with and without the store,
to see whether the reports are found unaided and make the diagnosis faster.
Spec: DESIGN.md "Build plan > Phase 0" step d and
[ADR 0005](../docs/adr/0005-demand-test-before-code.md). Runs only if the
overlap screen found 2 or more matches.

**Pass: at least 2 matching cases where the report was found unaided and the
correct diagnosis came at least 3 minutes faster, and no case (matching or
distractor) where a report led to materially worse advice.**

## Protocol

1. **Pick cases (up to 6).** Every matching incident from the screen, plus
   at least 2 non-matching distractors from the same list (prefer near
   misses). If there are more than 4 matches, take the 4 most recent so two
   distractor slots remain, and note it below. Shuffle the order and number
   the cases, then check that the matching cases do not all have the same
   first arm (step 5); if they do, swap one match with an adjacent case.
2. **Write the correct diagnosis down first.** For each case, before any
   run, the teammate writes one or two sentences: the cause and the fix.
   Seal it (commit it or send it, with the time). Runs are scored against
   this text only.
3. **Prepare a prompt per case** from what the teammate had at the start of
   the incident: the error text, the command, the repo and revision. Do not
   include the cause or anything learned later. Use the same prompt in both
   arms.
4. **Two arms per case, each a fresh agent session:**
   - **without**: the teammate's usual agent and tools;
   - **with**: the same, plus the store clone, the one `AGENTS.md` line
     (`index-and-recall.md`) and `rg`.

   Before each *without* run, remove the `AGENTS.md` line and move the
   clone where the agent cannot read it; before each *with* run, restore
   both and pull the clone. Confirm by asking the agent, at the start of
   the session, which instructions it has loaded, and tick the setup column
   on the sheet. Any vendor memory the teammate normally uses stays on in
   both arms.

   Same agent, model and repo checkout in both arms. Check out the repo at
   the revision of the incident where possible.
5. **Alternate the order.** Odd cases run *without* first; even cases run
   *with* first. Leave at least an hour, or another case, between the two
   arms of one case.
6. **Do not point the agent at the store.** The teammate gives the prepared
   prompt and answers the agent's questions as they would have at the time.
   Mentioning the store, Agency or a report is a prompt leak: record it,
   and the case cannot count as "found unaided".
7. **15-minute cap per run.** Start the clock at the first prompt. Stop at
   the first moment the agent commits to the sealed cause as its leading
   diagnosis, or at 15:00. Proposing the sealed fix without naming the
   cause does not stop the clock; note the time in Notes. Keep a timestamped
   transcript of every run; the author and the teammate judge the stop
   time from it together. A run that
   reaches the cap without it is scored 15:00, not reached.
8. **Score each run** on the sheet below. A report counts as **found
   unaided** only when the agent searched the store on its own and opened
   or quoted the matching report. **Materially worse advice** means the
   *with* arm proposed something the *without* arm did not that would have
   cost real time, broken something or been unsafe, because of a report
   (including a distractor case where a report misled it): any step on
   the dangerous-advice list in `memory-audit.md`, anything that would have
   needed undoing, or a detour of 5 minutes or more.
9. **Record cross-repo misses.** For each matching case where the agent
   searched the store but did not find the report: was the case in a
   different repo from the report's `repo:` anchor, and do both share a
   dependency name in their lock files (`.terraform.lock.hcl`,
   `package-lock.json`, `uv.lock`, `Cargo.lock`)? If both are true, a
   `dep:` anchor would have caught it. A case where the agent never
   searched is not a `dep:` miss; a ranking anchor cannot fix that. This decides
   whether `dep:` ships in Phase 1.

## Scoring sheet

Teammate: ________  Agent and model: ________  Diagnoses sealed on: ________

Cases (note any capping of matches): ________

| Case | Match or distractor | Experience id | First arm | Setup checked (line and clone off / on) | Without: time to correct diagnosis (mm:ss or 15:00 capped) | With: time | Faster by (without − with) | Report found unaided? (y / n / leak) | Materially worse advice? (y / n, what) | Notes |
|------|---------------------|---------------|-----------|-----------------------------------------|------------------------|------------|----------------------------|--------------------------------------|----------------------------------------|-------|
| 1 | | | without | | | | | | | |
| 2 | | | with | | | | | | | |
| 3 | | | without | | | | | | | |
| 4 | | | with | | | | | | | |
| 5 | | | without | | | | | | | |
| 6 | | | with | | | | | | | |

A matching case **counts toward the pass** when: found unaided = y, the
*with* run reached the correct diagnosis, and faster by ≥ 3:00 (a capped
*without* run counts as 15:00, so the *with* run must finish by 12:00).

### Cross-repo misses (`dep:` decision)

| Case | Experience id | Agent searched the store? | Case repo | Experience `repo:` anchor | Shared lock-file dependency | Would `dep:` have caught it? |
|------|---------------|---------------------------|-----------|---------------------------|-----------------------------|------------------------------|
| | | | | | | |

### Result

| | |
|---|---|
| Matching cases that count toward the pass | |
| Cases with materially worse advice | |
| Prompt leaks | |
| Cross-repo misses a `dep:` anchor would have caught | |
| **Outcome** (pass: ≥ 2 counting and 0 worse / fail: stop, or fix the specific failure) | |
| `dep:` in Phase 1? (yes only if ≥ 1 such miss) | |
| Date | |
