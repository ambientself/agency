# Phase 0 gate checklist

One page for the whole test. Tick each line and write the date. Failing a
gate means stop, or fix the specific failure; it never means add features
(DESIGN.md "Build plan"). **Hard stop: 2027-01-15.** If Phase 0 has not
passed by then, it has failed.

| Step | Deadline | Gate | Done (date) | Result |
|------|----------|------|-------------|--------|
| a. Audit (`memory-audit.md`) | before recruiting | ≥ 10 target; < 6 stop | | |
| b. Recruit | **2026-12-15** | a named teammate commits to the test, or stop | | |
| c. Overlap screen (`overlap-screen.md`) | soon after b | 0 stop; 1 inconclusive → e with bar 3; ≥ 2 → d | | |
| d. Blind replay (`blind-replay.md`) | before e | ≥ 2 matching cases found unaided and ≥ 3:00 faster, 0 with materially worse advice | | |
| e. Live use (`live-use-log.md`) | **start by about 2026-12-29**; 10 working days; finish by **2027-01-15** | ≥ 2 helped (3 if inconclusive), teammate asks to keep it | | |

Ten working days from 2026-12-29 end around 2027-01-12 if 2027-01-01 is a
holiday, which leaves little slack: a later start must still finish by
2027-01-15.

## Before any seed experience reaches the store

- [ ] gitleaks 8.30.1 installed; `secret-check-selftest.sh` passes
- [ ] denylist received from its distributor (DESIGN.md open decision 3),
      kept outside every repo
- [ ] every experience and `INDEX.md` passed `secret-check.sh`
- [ ] every experience read by hand for private data and dangerous advice
- [ ] store repo created as a private repo readable only by the test's
      audience (DESIGN.md open decision 2)

## Teammate setup (before c's results are used)

- [ ] teammate named: ________ (committed on ________)
- [ ] overlap list fixed before they saw any report
- [ ] store cloned at ________
- [ ] `AGENTS.md` line added (`index-and-recall.md`)

## Decisions recorded at the end

- [ ] Phase 0 passed / stopped (date, step)
- [ ] `dep:` anchor in Phase 1: yes / no (from the replay's cross-repo
      misses; the live log's only if the replay was skipped)
- [ ] teammate's words on keeping it
