# Prove demand with a no-code test before building anything

No Agency code is written until a named teammate, using plain markdown
experiences, a clone, one `AGENTS.md` line and `rg`, finds a report that
solves their problem faster than their usual tools, both on past incidents
and in live work, and asks to keep using it. The open question is not
whether the software can be built but whether teammates hit the problems
another person already solved, and a two-week MVP used by its author alone
answers nothing about that.

Phase 0 (hard stop 2027-01-15):

1. Audit the author's private memories; write the cross-repo, operational
   and transient ones as experiences. Target 10; fewer than 6 stops.
2. A named teammate commits by 2026-12-15, or stop.
3. The teammate lists 10 to 12 recent incidents blind. No match stops; one
   match makes the replay inconclusive and raises the live bar to 3.
4. Blind replay of up to 6 cases with distractors, 15-minute cap, diagnosis
   fixed in advance. Pass: at least 2 cases found unaided and at least 3
   minutes faster, and no case with materially worse advice.
5. Ten working days of live use. Pass: at least 2 helped incidents (3 after
   an inconclusive replay) and the teammate asks to keep it.

Seed reports pass the same secret gate as later shares.

## Considered Options

- **Build the MVP, gated on a second user installing it.** Rejected: the
  day-30 clock and the stop rule contradicted each other, and 3 confirmed
  experiences out of 10 in a month is unlikely and gameable.
- **Dogfood across the author's own machines.** Rejected as demand evidence:
  it tests sync, not whether anyone else needs the lessons.
- **Replay only.** Rejected: primed subjects over-search, and replay cannot
  show how often teammates meet the same problem.
- **Live use only.** Rejected: too few incidents in two weeks to judge search
  quality, and it cannot show whether symptom search misses cross-repo cases.
