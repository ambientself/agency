# Step a: memory audit

Sort your private agent memories (Claude, Amp, Copilot, Cursor and similar
memory files, plus notes you keep for your agent) into three classes, then
write the middle class as experiences by hand. Spec: DESIGN.md "Build plan >
Phase 0" step a, [ADR 0005](../docs/adr/0005-demand-test-before-code.md) and
[ADR 0006](../docs/adr/0006-conditional-reports-not-standing-rules.md).

**Gate: target 10 experiences. Fewer than 6: stop Phase 0.**

## Classes

| Class | Test | Goes to |
|-------|------|---------|
| **S** standing single-repo rule | Always holds for one repo's code ("always pin X here", a convention, a gotcha that never expires) | That repo: comment, test, linter or nested `AGENTS.md`. Not Agency. |
| **E** cross-repo, operational or transient | Spans repos (provider, module, toolchain); has no repo (alerts, accounts, CI runners); or is transient, even about one repo (dead end, active regression, "until X is fixed") | Write it as an experience (`experience-template.md`). |
| **P** personal | About you: editor, shell, preferences, your own machines | Stays private. |

If a memory is both, split it: the standing part goes to the repo, the
conditional part becomes an experience. When unsure between S and E, ask:
"does it concern exactly one repo, and would it still be true and useful
in a year without any change elsewhere?" Yes to both is S.

## Worksheet

Paraphrase each memory in a few words. Do not paste secrets, customer
names, account ids or internal hostnames into this sheet either.

| # | Memory (paraphrase) | Source (agent / file) | Class S / E / P | Why | Repos involved | Experience id (E only) | Secret check passed (date) |
|---|---------------------|-----------------------|-----------------|-----|----------------|------------------------|----------------------------|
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
| 11 | | | | | | | |
| 12 | | | | | | | |
| 13 | | | | | | | |
| 14 | | | | | | | |
| 15 | | | | | | | |

Add rows as needed.

## Writing each E memory

1. Copy `experience-template.md` and fill it in. `symptoms` must hold the
   verbatim error text or alert name; that is what the teammate's `rg`
   will match.
2. Run `secret-check.sh` on it (see README). Any finding blocks: edit the
   text and run it again. There is no override.
3. Read it once more yourself for private data and dangerous advice
   (disabling TLS or signature checks, new package registries or keys,
   piping downloads to a shell, widening IAM or network access, deleting
   data). The script does not catch these.
4. Add its line to the store's `INDEX.md` (see `index-and-recall.md`).

## Tally

| | Count |
|---|---|
| S (moved to repos or dropped) | |
| E written as experiences and passed the check | |
| P (kept private) | |
| **Result** (E ≥ 10: pass; 6 to 9: pass below target; < 6: **stop**) | |

Date completed: ____
