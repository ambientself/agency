# Step e: live-use log

Ten working days of normal work with the same setup as the replay's *with*
arm: the store clone, the one `AGENTS.md` line and `rg`. Spec: DESIGN.md
"Build plan > Phase 0" step e.

**Pass: at least 2 helped (3 if the replay was inconclusive), and the
teammate asks to keep using it.**

## Rules

- Log **every** debugging or upgrade incident, including the ones where no
  report existed. The misses are the point.
- Fill the row the same day. Paraphrase; no secrets, customer names,
  account ids or internal hostnames.
- **Existed**: a report in the store matched the incident (judged after the
  fact by the author and the teammate together, with the overlap screen's
  definition of a match).
- **Found**: the agent, or the teammate on their own, searched the store
  and opened or quoted that report. Being pointed at it by the author does
  not count. Write who found it (agent / teammate).
- **Helped**: only for a found report: it changed what happened for the
  better: correct diagnosis sooner, a dead end avoided, or a fix that
  worked. Write what it changed.
- If a report misled the agent, mark it in the last column; stop using
  that report and review it. This does not change the live gate.
- New experiences written during the test are fine, but go through the
  same secret check, and only count as "existed" for incidents after they
  were added to the store.
- Solo use by the author on their own machines does not count.

## Log

Teammate: ________  Live use started: ________  Bar: 2 / 3 (circle)

| Day | Date | Incident (paraphrase) | Repo | Existed? id | Found? | Helped? what it changed | Misled? |
|-----|------|-----------------------|------|-------------|--------|-------------------------|---------|
| 1 | | | | | | | |
| 2 | | | | | | | |
| 3 | | | | | | | |
| 4 | | | | | | | |
| 5 | | | | | | | |
| 6 | | | | | | | |
| 7 | | | | | | | |
| 8 | | | | | | | |
| 9 | | | | | | | |
| 10 | | | | | | | |

Add a row per incident; several incidents can share a day, and a day with
none gets one row saying "none".

## Result

| | |
|---|---|
| Incidents | |
| Existed | |
| Found (of existed) | |
| Helped | |
| Misled | |
| Cross-repo existed, searched but not found (would a `dep:` anchor have caught it?); advisory, and the only `dep:` evidence when the replay was skipped | |
| Teammate asks to keep using it? Ask once, at the end, with the neutral question "Do you want to keep the store and the AGENTS.md line?" and write their words verbatim, with the date | |
| **Outcome** (pass / fail) | |
