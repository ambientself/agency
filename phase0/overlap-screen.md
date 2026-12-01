# Step c: overlap screen

Checks whether the teammate meets the problems the seed experiences already
solve. Spec: DESIGN.md "Build plan > Phase 0" step c.

**Gate: 0 matches: stop. 1 match: replay inconclusive; skip d and go to live
use (e) with the bar raised to 3 helped. 2 or more: go to blind replay (d).**

## Rules

1. The teammate writes the list **without seeing** the experiences,
   `INDEX.md` or the audit sheet, and without being told their topics.
2. List 10 to 12 recent debugging or upgrade incidents (roughly the last
   two or three months), in their own words. Include the error text or
   alert name if they still have it. No secrets, customer names, account
   ids or internal hostnames.
3. Fix the list (commit it, or send it and keep the timestamp) **before**
   anyone compares it with the experiences. No edits afterwards.
4. Then the author and the teammate judge each incident against the
   experiences together. An incident **matches** a report when both hold:
   - the report's `applies_when` held for the incident, as far as the
     teammate can tell;
   - the report's cause is the incident's cause, and its "What to do"
     would have fixed it or saved real time.

   Matching symptom text is supporting evidence, not a requirement: the
   teammate may no longer have the exact error. If the two judges disagree,
   it is not a match.

   Near misses (same area, different cause) are **not** matches. Mark them
   so they can serve as distractors.

## Form

Teammate: ________  List fixed on (date and time): ________

| # | Incident (teammate's words) | Error text / alert | Repo(s) | When | Matching experience id | Match? yes / near / no | Judged by | Notes |
|---|-----------------------------|--------------------|---------|------|------------------------|------------------------|-----------|-------|
| 1 | | | | | | | | |
| 2 | | | | | | | | |
| 3 | | | | | | | | |
| 4 | | | | | | | | |
| 5 | | | | | | | | |
| 6 | | | | | | | | |
| 7 | | | | | | | | |
| 8 | | | | | | | | |
| 9 | | | | | | | | |
| 10 | | | | | | | | |
| 11 | | | | | | | | |
| 12 | | | | | | | | |

## Result

| | |
|---|---|
| Incidents listed (10 to 12) | |
| Matches | |
| Cross-repo matches (incident repo differs from the experience's `repo:` anchor) | |
| **Outcome** (0: stop / 1: inconclusive, go to e with bar 3 / ≥ 2: go to d) | |
| Date | |
