# Phase 0 kit

Everything needed to run the Phase 0 demand test by hand. There is no
product code here: Phase 0 is a manual test of whether a teammate hits
problems another person already solved. The spec is DESIGN.md "Build plan >
Phase 0" and [ADR 0005](../docs/adr/0005-demand-test-before-code.md); where
this kit disagrees with them, they win.

**Hard stop: 2027-01-15.** Track progress in
[gate-checklist.md](gate-checklist.md).

## Steps

| Step | Use | Gate |
|------|-----|------|
| a. Audit your private memories | [memory-audit.md](memory-audit.md), [experience-template.md](experience-template.md), `secret-check.sh` | ≥ 10 target; < 6 stop |
| b. Recruit a named teammate | [gate-checklist.md](gate-checklist.md) | by 2026-12-15, or stop |
| c. Overlap screen | [overlap-screen.md](overlap-screen.md) | 0 stop; 1 inconclusive → e, bar 3; ≥ 2 → d |
| d. Blind replay | [blind-replay.md](blind-replay.md), [index-and-recall.md](index-and-recall.md) | ≥ 2 found unaided and ≥ 3 min faster; no materially worse advice |
| e. Live use (10 working days, start by about 2026-12-29) | [live-use-log.md](live-use-log.md) | ≥ 2 helped (3 if inconclusive); teammate asks to keep it |

## Files

- `experience-template.md`: one experience in the DESIGN.md record format.
  [examples/](examples/) has a filled-in one.
- `index-and-recall.md`: the hand-kept `INDEX.md` format and the one-line
  `AGENTS.md` recall rule for the teammate.
- `secret-check.sh`, `patterns.toml`, `secret-check-selftest.sh`: the manual
  secret check every seed experience passes before it leaves your machine.
- The worksheets for each step, listed above. Fill them in a private copy;
  they will hold incident details that do not belong in this repo.

## Secret check

Every experience, and `INDEX.md`, passes this before any commit to the
store, branch or push ([ADR 0010](../docs/adr/0010-local-secret-gate-blocks-before-push.md)).

1. Install gitleaks **8.30.1** exactly (the script refuses other
   versions). From https://github.com/gitleaks/gitleaks/releases/tag/v8.30.1
   download the archive for your platform and `gitleaks_8.30.1_checksums.txt`,
   check it with `sha256sum -c --ignore-missing gitleaks_8.30.1_checksums.txt`
   (macOS: `shasum -a 256 -c`), and put `gitleaks` on your `PATH`, or point
   `$GITLEAKS` at it.
2. Get the denylist of sensitive literals (customer names and the like) from
   whoever distributes it (DESIGN.md open decision 3). Keep it outside every
   repo. One literal per line; `#` starts a comment.
3. Run `phase0/secret-check-selftest.sh` once. It must end with
   "all checks behaved as expected".
4. Check each file or directory before it goes to the store:

   ```sh
   phase0/secret-check.sh --denylist ~/agency-denylist.txt experiences/ INDEX.md
   ```

   or set `AGENCY_DENYLIST` instead of `--denylist`.

What it does:

- gitleaks' built-in rules, then [patterns.toml](patterns.toml) in its own
  pass (AWS ARNs and account ids, emails, private IPv4 addresses and CIDRs,
  internal host name shapes), so gitleaks' default allowlist does not hide
  them. Files are scanned under neutral names, so gitleaks' path allowlists
  (`.svg`, `node_modules`, ...), `gitleaks:allow` comments, `.gitleaksignore`
  files and gitleaks config files in the scanned text change nothing.
- every denylist entry, ASCII case-insensitive, with runs of whitespace and
  line breaks treated as one space. Letters outside ASCII must match in
  case, so add both forms of such a name.
- a canary built at run time is appended to every scanned file, and each
  gitleaks pass must flag it in every file. gitleaks skips files whose
  bytes look like a tar, ISO or other binary format; such a file, or a
  broken binary or config, then blocks instead of reporting clean.
- findings print the rule and `file:line` only, never the matched text.
  For the denylist the rule is `denylist:entry-N`, where N is the entry's
  line in the denylist.

Exit 0 means clean. Exit 1 means findings; exit 2 means the check could not
run in full: no denylist, an empty or non-UTF-8 one, gitleaks missing or
the wrong version, a scanner error or failed canary, or a file that is not
UTF-8 text or is too big (the limit, just under 100,000 bytes, keeps
each file in one gitleaks chunk). Both block. There is no override: edit the
text and run it again. The generic patterns are expected to flag some
harmless text; reword it rather than weaken a pattern. `.git` directories
inside a scanned directory are skipped.

The script does not judge dangerous advice or private data that matches no
pattern; read each experience by hand as well (see `memory-audit.md`).
