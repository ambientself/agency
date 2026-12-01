# Phase 1 plan

Starts only after Phase 0 passes ([ADR 0005](adr/0005-demand-test-before-code.md)).
The stack and store CI decisions are in
[ADR 0011](adr/0011-phase1-stack-and-store-ci.md). [DESIGN.md](../DESIGN.md)
and the ADRs win over this plan.

## Order

```
1.1 record format, rev, release
 ├─ 1.2 anchors ──────────────┬──────────────────────┐
 ├─ 1.3 secret gate ──────────┼─ 1.6 write tools ────┤
 │   └─ 1.7 store CI ─────────┼──────(end to end)────┼─ 1.8 skill and install docs
 └─ 1.4 index (needs 1.2) ─ 1.5 read tools ─ 1.6 ────┘
```

- 1.2 and 1.3 can run in parallel once 1.1 lands. 1.7 starts once 1.3
  lands.
- 1.6 needs 1.2, 1.3 and 1.5.
- The end-to-end tests of 1.6 and 1.7 need each other, so the two tickets
  are finished together against one scratch store. Until then, 1.7's
  rejection cases use hand-made PRs.

## Tickets

### 1.1 Record format, rev hashing and release

Package scaffold (TypeScript, Node 24+, `npm-shrinkwrap.json`, vitest, CI on
Node 24 and 26, Linux and macOS); JSON Schemas for experiences, outcomes
and `aliases.yaml` in `spec/`; frontmatter parser; `rev` as specified in
ADR 0011; id and outcome filename formats; CLI `agency rev <file>` and
`agency validate <path>`; the release workflow that publishes the package
and refuses to tag when `store.yml`'s version disagrees, and a first
published version.

Depends on: Phase 0 pass; the tool repo made public and the `@ambientself`
npm scope set up for trusted publishing (manual steps).

Acceptance:
- `spec/rev-vectors.json` passes in the TypeScript code and in a separate
  Python reference used only in tests; it includes the DESIGN.md example
  (`9db6358d…0daa`), the edge cases and the expected rejections listed in
  ADR 0011.
- Schema rejects: BOM, invalid UTF-8, duplicate keys, tags, anchors,
  aliases, merge keys, non-string `title` (under YAML 1.2 or 1.1
  resolution), multi-line `title`, missing or null `applies_when` or
  `stale_when`, null `references`, empty `symptoms`, unknown `result`,
  `note` empty when `result` is not `worked`, a malformed `id`, `check`
  outside `ran`/`skipped`, and a stored `rev` in an experience file.
- Outcome schema covers every field in DESIGN.md's outcome record.
- `aliases.yaml` schema requires a redirect or repo id on each entry.
- `npx -y @ambientself/agency@<version> --version` works from a clean
  cache.

### 1.2 Anchors and context

`repo:` from `origin` plus `upstream`, with DESIGN.md's normalization;
`path:` from cited or touched files (never the working directory), as
repo-relative directories; `aliases.yaml` applied at recall; lock-file
parsing for names and versions, which always fills an outcome's
`context.deps`; `dep:` anchors from it only if the Phase 0 replay recorded
a miss they would have caught, otherwise behind a disabled flag.

Depends on: 1.1.

Acceptance:
- A table test covers HTTPS, scp-style SSH, `ssh://` with port,
  credentials in URL, `.git` and trailing slash, uppercase owner on
  github.com and on gitlab.com (lowercased) versus another host (kept).
- A fork with `upstream` yields both anchors.
- A working directory at the repo root or in a subdirectory, with no cited
  or touched files, yields no `path:` anchor; a non-git directory yields
  no anchors.
- `context.deps` has names and versions from each supported lock file.
- No tool takes an anchor as input.

### 1.3 Secret gate

Pinned gitleaks download with compiled-in checksums; two gitleaks passes
(built-in rules, then the rules-only `patterns.toml` from `origin/HEAD`,
checked and re-written, alone); the
UTF-8 check, size cap and per-scan canary; denylist; fail-closed rules
and redacted findings, exactly as ADR 0011 states. It ports the approach
of `phase0/secret-check.sh` and the cases of its self-test. The decoded
YAML pass from ADR 0011, built on the MCP's own frontmatter and outcome
parser. Exposed as `agency gate <file>` for Phase 0-style manual use as
well; on a store file it runs the raw and the decoded pass.

Depends on: 1.1.

Acceptance:
- Blocks on: a synthetic secret, a `patterns.toml` hit, a denylist hit, a
  missing denylist, a checksum mismatch, a scanner crash, a
  `patterns.toml` with `extend` in each spelling: `[extend]`,
  `extend.useDefault = true`, `extend = { useDefault = true }`, and
  `[EXTEND]` with `USEDEFAULT = true`.
- `patterns.toml` is rules only. The template's file is accepted. Each of
  these blocks, with an allowlist for a planted `ops.team@ourcorp.com`
  where it applies:
  - a top-level `[allowlist]`;
  - `[[allowlists]]`, with and without `targetRules`;
  - a per-rule `[[rules.allowlists]]`;
  - a per-rule `[rules.allowlist]`;
  - `allowlist.regexes` as a dotted key inside a rule;
  - `[[RULES.ALLOWLISTS]]`;
  - a key written with a `\u` escape (`"\u0061llowlists"`);
  - `entropy`, `path`, `required` or `skipReport` in a rule, and an
    unknown key;
  - a duplicate key;
  - a second rule reusing `agency-email` as its `id`, with a regex that
    matches only the canary;
  - `keywords` that is not an array of strings, or `secretGroup` that is
    not an integer;
  - a file that does not parse.
- In a test build that passes the store's file to gitleaks unchanged (no
  check, no rewrite), the per-rule allowlist and the duplicate `id` each
  let the planted email through while every canary rule still reports;
  the real build blocks both.
- The written config is safe: a rule whose `regex` contains `'''` and
  `"""` followed by an injected `[[allowlists]]` for the planted email
  either blocks or still reports the email, and the written file parses
  back to the accepted values.
- gitleaks never gets the store's file: a stand-in gitleaks records its
  `--config`, which must be a file the gate wrote, holding only the
  allowed keys. Real gitleaks gives the same findings with that file as
  with the template's own file.
- No default allowlist hides a finding: an email address containing
  `false` blocks with `agency-email`; text with an email and a fake AWS key
  blocks with both rules when the file is named `diagram.svg` or sits under
  `node_modules/`; a `gitleaks:allow` comment, a `.gitleaksignore` and a
  `GITLEAKS_CONFIG` pointing at a permissive config change nothing.
- Canary: a stand-in gitleaks that reports the pinned version and finds
  nothing blocks; a `patterns.toml` with one canary rule renamed blocks;
  each blocks as "not fully scanned", not as clean. A test build that
  passes the store's file to gitleaks unchanged still blocks
  `extend.useDefault = true`,
  because the `canary.false` email goes missing.
- Size cap: the cap is computed from gitleaks' 100,000-byte chunk and the
  canary size (99,844 bytes with the Phase 0 canary). A file one byte over
  it blocks. A fake private key placed across the 100,000-byte boundary
  blocks (by the cap). A fake key at the end of a file exactly at the cap
  is found, and so is one on the last line of a file with no final
  newline. A file of multi-byte characters that is under the cap in
  characters but one byte over it in bytes blocks.
- Stdin transport: each pass's stdin is a private regular file holding
  the whole staged input. A test asserts the descriptor gitleaks gets is a
  regular file, not a pipe. With a test build that streams the same input
  through a pipe in two writes, a small fake encrypted private key split
  at its header's blank line is missed while the canary still reports;
  the real build finds it. So does a fake AWS key on a long line near
  byte 90,000 with no blank line nearby.
- Binary sniffing fails closed: a file with a NUL byte or invalid UTF-8
  blocks before gitleaks runs. Text that starts with `%PDF`, and the tar,
  DICOM and ISO cases from the Phase 0 self-test, either report the
  planted key or block, and never pass clean. With the leading newline
  removed in a test build, the `%PDF` case still blocks, through the
  canary.
- Decoded YAML pass: each case below scans clean as raw bytes and must
  be found by the decoded pass, with the file and key path named:
  - a fake AWS key written with a `\x` and with a `\U` escape;
  - a key split across escaped and literal characters (`"AKIA\x51…"`);
  - a key split by an escaped line break in a double-quoted string;
  - an email written with `\x40`;
  - an escaped fake key used as a mapping key (in an outcome's
    `context.deps`), shown in the finding only by position;
  - the same key with an empty `{}` or `[]` as its value;
  - a denylist entry with one letter escaped, also as a mapping key;
  - an escaped fake key in an experience with CRLF line endings, and in
    one with a trailing space after the first `---`;
  - a fake generic token under an escaped key `"k\x65y"` nested in
    `public:` in a file no schema covers (a dotted `public.key` line
    would match gitleaks' allowlist and scan clean);
  - an escaped fake key in the `note` of a one-line flow-style outcome,
    reported as `note` (line numbers come from the decoded text, not the
    file).
- These block before gitleaks runs: the account id `012345678901`
  written as `0x2DFDC1C35`, `0o133767016065` and `1.2345678901e10`, and
  numbers with a leading zero or `+`. `90` and `true` pass.
- An experience under `experiences/` or `retired/` with no frontmatter
  fails the decoded pass.
- Controls, found by both passes: a fake key written with a `\u` escape
  (gitleaks decodes `\u` itself), a fake key in a folded (`>`) scalar,
  and a multi-line fake private key in a literal (`|`) scalar, which also
  fails if the decoded text writes line breaks as `\n`. A clean
  experience and a clean outcome pass.
- The decoded pass fails closed on a parse error, a duplicate key, a
  tag (`!!str` and a local `!x`), an anchor, an alias, a merge key, a
  complex or non-string key, and a mapping or sequence where the schema
  allows only a scalar (for example `title: { a: b }`). Decoded text over
  the cap blocks, and a stand-in gitleaks that finds nothing blocks
  through the canary.
- The decoded pass and the MCP read the same values: for every
  experience, outcome and `aliases.yaml` fixture from 1.1 that parses,
  the (key path, value) pairs in the decoded text, keys included, equal
  those the MCP's parser returns.
- A workflow file with a tab in a `run: |` block passes the decoded
  pass; one with an anchor fails it.
- A separate test shows the matched text appears in no output or log,
  including when the match is a mapping key or a denylist entry used as
  one.
- Passes clean text with no network access when the binary is cached.

### 1.4 Index

Shallow clone and 15-minute fetch; in-memory BM25 over title, symptoms and
body with volatile-token stripping; anchor boosts; rebuild after each fetch;
`build`/`search` interface ready for the FTS5 swap.

Depends on: 1.1, 1.2.

Acceptance:
- Replay fixture store: every matching case ranks its report in the top 3.
- An experience anchored to repo A is found from repo B by its symptoms.
- A query made only of volatile tokens returns no record.
- A record count past 300 logs a notice that the FTS5 swap is due.

### 1.5 Read tools and modes

MCP server over stdio with `agency_context`, `agency_search` and
`agency_get`; restricted and interactive modes; escaped, length-capped
output inside a per-call random delimiter; observations (confirmed by whom,
where, when; earlier revisions separate; contradictions always shown; age
flag from `review_after_days`; `supersedes` pointer); `retired/` records
are not searched, and `agency_get` on one returns it marked retired with
its pointer; trigger rule in the tool descriptions; local telemetry in
`recall.jsonl`.

Depends on: 1.4.

Acceptance:
- Contract tests from ADR 0011 pass, including the restricted-mode canary
  with `CI=true` overriding `--mode interactive`.
- `agency_context` reports cache freshness, the repo count, the store
  total and up to 5 titles (titles in interactive mode only).
- `recall.jsonl` holds ids, timestamps and counts only; a test searches it
  for the query text and file paths and finds neither.
- Read tools make no network call other than the store fetch.

### 1.6 Write tools

`agency_share` and `agency_record_outcome`: gate, preview with an HMAC
`confirm`, PR through the REST API with the user's own token, interactive
mode only.
- Share drafts a new experience. It adds a share event by the user, asks
  whether the user endorses it (`endorsed`), derives anchors, and sets
  `audience` from the `serve --audience` flag, or `repo:<store>` without
  it.
- When every cited path is in one repo, the share result carries the offer
  to open a PR to that repo instead (ADR 0006).
- Outcome writes one file named from the PR author's login, with
  `context` from 1.2.

Depends on: 1.2, 1.3, 1.5; 1.7 for the end-to-end criterion.

Acceptance:
- Fake-API tests cover the request sequence, a token that is not a user, a
  missing write permission, a forged, expired or mismatched `confirm`, a
  confirm across a clock tick, refusal in restricted mode, and a gate
  finding (no branch is created).
- PR title, body, branch name and commit message contain no contributor
  text.
- End to end on the scratch store: a share PR opens as the user and passes
  CI; an outcome PR is merged by the validator.

### 1.7 Store CI and template

Reusable workflow `store.yml` with the `pr` and `index` jobs (schema,
re-scan, dangerous-advice lint, outcome validator and SHA-pinned merge,
`INDEX.md` regeneration); `agency ci` subcommands they call;
`store-template/` and the template repo; a setup guide with the manual
steps from ADR 0011.

Depends on: 1.1, 1.3.

Acceptance:
- `actionlint` and `zizmor` are clean.
- `agency/scan` runs the 1.3 gate on every file whose compare status is
  not `removed`, at the head SHA, on stdin from a regular file. On the
  scratch store, these fail `agency/scan`: an experience with an email
  containing `false`; a PR that adds `diagram.svg` with a fake key; a
  file that is not UTF-8 text; a file over the cap; a PR that adds
  `extend` (any spelling from 1.3) or any allowlist form from 1.3 to
  `.agency/patterns.toml`. A clean experience passes.
- `agency/scan` runs the decoded YAML pass as well as the raw pass. On
  the scratch store, these fail `agency/scan`: an experience whose
  `symptoms` hold a fake key written as `"\x41KIA…"`; an outcome whose
  `note` holds an email written with `\x40`; an outcome with a fake key
  as an escaped `context.deps` key; an experience with an anchor and
  alias; a CRLF experience under `retired/` with an escaped fake key; and
  an `aliases.yaml` with an escaped fake key. Each passes the raw pass
  alone, and the check names the file and key path without the match.
- The file list fails closed at 300: a scratch PR with 300 files fails
  all four checks with "too many files; split the PR". A PR with 299
  clean experiences passes `agency/scan`. A fake compare with no `files`
  array fails all four checks.
- Files are read from the head tree and blobs, never the contents API.
  On the scratch store, `agency/scan` fails for:
  - a symlink to a file that holds a fake key;
  - a symlink to a clean file;
  - a symlink to a directory;
  - a submodule;
  - a 2 MB file (over the cap, refused from the tree's `size` before
    download);
  - a renamed and edited file whose new content holds a fake key, found
    by its head path and SHA.
  A PR that removes a file passes without fetching a head blob for it.
  Against a local fake GitHub API, these fail the check too: a
  `truncated` tree, a tree entry missing for a listed file, a SHA that
  differs between the compare and the tree, a blob whose decoded length
  differs from `size`, a blob whose bytes do not hash to its SHA, a null
  `sha` for a file that is not `removed`, a 403 on a blob, and entries
  with status `copied` or `changed` that hold a fake key. A code search
  shows no call to `/contents/` in the modules `agency ci` loads.
- No job checks out or runs PR content; the top-level `permissions` is
  `{}`; `npx` runs outside the checkout.
- Every end-to-end rejection from ADR 0011's test strategy holds on the
  scratch store, including a human trying to merge a PR whose
  `agency/outcome` failed.
- An outcome merge does not trigger an `INDEX.md` commit; an experience
  merge does, once.
- A share PR whose last `shares[].by` differs from the PR author fails
  `agency/schema`; a CODEOWNER's edit or retirement does not.
- The lint label is cleared only by a CODEOWNER who is not the PR author;
  a removal by anyone else is undone, and a new push re-applies it.
- A Dependabot pin bump PR gets the required checks.

### 1.8 Skill and install docs

The agency skill (trigger rule, citing an experience, the +1 and
`failed`/`not-applicable` prompts, standing-rule offer) and install docs
for each host: Claude Code, Codex CLI, Cursor, VS Code, Amp, and sandboxes
and orbs. The docs set `--mode interactive` for the Phase 1 test users,
and only on hosts where tool calls need human approval, naming the host
setting that must stay on, and say never to "always allow" the agency
write tools. Unattended sandboxes and orbs stay restricted.

Depends on: 1.5, 1.6, 1.7.

Acceptance:
- Installed from the docs alone on every host the docs cover; restricted
  is the default; each test user's host is set to interactive and returns
  text.
- In an Amp orb, a write tool opens a PR authored by the user, or the
  docs say why it cannot.
- Each doc block pins an exact package version.

## Coverage of DESIGN.md

Every MCP tool, record field, store-layout file and CI job in DESIGN.md has
a ticket.

| DESIGN.md item | Ticket |
|----------------|--------|
| `agency_context`, `agency_search`, `agency_get` | 1.5 |
| `agency_share`, `agency_record_outcome` | 1.6 (gate 1.3) |
| Experience `id`, `title`, `symptoms`, `applies_when`, `stale_when`, `references`, `audience`, `lineage` (`author`, `endorsed`, `shares`), `learned_at`, `review_after_days`, `supersedes`, body sections | schema 1.1; drafted 1.6; shown 1.5 |
| `anchors` | 1.2 |
| `rev` | 1.1 |
| Outcome `experience_id`, `rev`, `by`, `at`, `result`, `context` (`repo`, `deps`), `check`, `note` | schema 1.1; `context` 1.2; written 1.6; validated 1.7; counted 1.5 |
| `aliases.yaml` | schema 1.1; applied 1.2 |
| `.agency/patterns.toml` | 1.3; template 1.7 |
| `INDEX.md` | 1.7 |
| `CODEOWNERS`, `retired/` | 1.7; retired shown 1.5 |
| CI: schema | 1.7 (`agency/schema`) |
| CI: re-scan | 1.7 (`agency/scan`, binary from 1.3) |
| CI: dangerous-advice lint | 1.7 (`agency/lint`) |
| CI: outcome validator and SHA-pinned merge | 1.7 (`agency/outcome`) |
| CI: `INDEX.md` regeneration | 1.7 (`index` job) |
| Restricted and interactive modes | 1.5; install 1.8 |
| Telemetry `recall.jsonl` | 1.5 |
| Triggers in tool descriptions and skill | 1.5, 1.8 |
| Age flag to readers | 1.5 |
