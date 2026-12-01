# Phase 1 plan

Starts only after Phase 0 passes ([ADR 0005](adr/0005-demand-test-before-code.md)).
The stack and store CI decisions are in
[ADR 0011](adr/0011-phase1-stack-and-store-ci.md). [DESIGN.md](../DESIGN.md)
and the ADRs win over this plan.

## Order

```
1.1 record format and rev
 ├─ 1.2 anchors ─────────┐
 ├─ 1.3 secret gate ─────┼─ 1.6 write tools ─┐
 │   └─ 1.7 store CI ────┼───────────────────┼─ 1.8 skill and install docs
 └─ 1.4 index (needs 1.2) ─ 1.5 read tools ──┘
```

1.2, 1.3 and 1.7 can run in parallel once 1.1 lands. 1.7's end-to-end test
needs 1.6, and 1.6's needs 1.7, so they are finished together against one
scratch store.

## Tickets

### 1.1 Record format and rev hashing

Package scaffold (TypeScript, Node 24+, `npm-shrinkwrap.json`, vitest, CI on
Node 24 and 26, Linux and macOS); JSON Schemas for experiences and outcomes
in `spec/`; frontmatter parser; `rev` as specified in ADR 0011; id and
outcome filename formats; CLI `agency rev <file>` and
`agency validate <path>`.

Depends on: Phase 0 pass.

Acceptance:
- `spec/rev-vectors.json` passes in the TypeScript code and in a separate
  Python reference used only in tests; it includes the DESIGN.md example
  (`9db6358d…0daa`) and the edge cases listed in ADR 0011.
- Schema rejects: BOM, duplicate keys, non-string `title`, multi-line
  `title`, empty `symptoms`, unknown `result`, `note` empty when `result`
  is not `worked`, a malformed `id`, `check` outside `ran`/`skipped`, and a
  stored `rev` in an experience file.
- Outcome schema covers every field in DESIGN.md's outcome record.

### 1.2 Anchors

`repo:` from `origin` plus `upstream`, with DESIGN.md's normalization;
`path:` from cited or touched files (never the working directory), as
repo-relative directories; `aliases.yaml` applied at recall; `dep:` from
lock files only if the Phase 0 replay recorded a miss it would have
caught, otherwise behind a disabled flag.

Depends on: 1.1.

Acceptance:
- A table test covers HTTPS, scp-style SSH, `ssh://` with port,
  credentials in URL, `.git` and trailing slash, uppercase owner on
  github.com (lowercased) versus another host (kept).
- A fork with `upstream` yields both anchors.
- A working directory at the repo root yields no `path:` anchor.
- No tool takes an anchor as input.

### 1.3 Secret gate

Pinned gitleaks download with compiled-in checksums, `patterns.toml` from
`origin/HEAD`, denylist, fail-closed rules and redacted findings, exactly
as ADR 0011 states. Exposed as `agency gate <file>` for Phase 0-style
manual use as well.

Depends on: 1.1.

Acceptance:
- Blocks on: a synthetic secret, a `patterns.toml` hit, a denylist hit, a
  missing denylist, a checksum mismatch, a scanner crash, a
  `patterns.toml` without `useDefault = true`.
- A canary test shows the matched text appears in no output or log.
- Passes clean text with no network access when the binary is cached.

### 1.4 Index

Shallow clone and 15-minute fetch; in-memory BM25 over title, symptoms and
body with volatile-token stripping; anchor boosts; rebuild after each fetch;
`build`/`search` interface ready for the FTS5 swap.

Depends on: 1.1, 1.2.

Acceptance:
- Replay fixture store: every matching case ranks its report in the top 3.
- An experience anchored to repo A is found from repo B by its symptoms.
- A query made only of volatile tokens and `error` returns nothing above
  the score floor.
- A record count past 300 logs a notice that the FTS5 swap is due.

### 1.5 Read tools and modes

MCP server over stdio with `agency_context`, `agency_search` and
`agency_get`; restricted and interactive modes; escaped, length-capped
output inside a per-call random delimiter; observations (confirmed by whom,
where, when; earlier revisions separate; contradictions always shown; age
flag from `review_after_days`; `supersedes` pointer); trigger rule in the
tool descriptions; local telemetry in `recall.jsonl`.

Depends on: 1.4.

Acceptance:
- Contract tests from ADR 0011 pass, including the restricted-mode canary
  with `CI=true` overriding `--mode interactive`.
- `agency_context` always reports the store total with the repo count.
- `recall.jsonl` holds ids, timestamps and counts only; a test searches it
  for the query text and file paths and finds neither.
- Read tools make no network call other than the store fetch.

### 1.6 Write tools

`agency_share` and `agency_record_outcome`: gate, preview with `confirm`,
PR through the REST API with the user's own token, interactive mode only;
share drafts a new experience with a share event and derived anchors, and
returns a hint when every cited path is in one repo (the agent, not
Agency, may then offer a PR to that repo); outcome writes one file named
from the PR author's login.

Depends on: 1.2, 1.3, 1.5; the orchestrator's agreement on the tool
signature changes listed at the end of ADR 0011.

Acceptance:
- Fake-API tests cover the request sequence, a token that is not a user, a
  missing write permission, a `confirm` that no longer matches, and a gate
  finding (no branch is created).
- End to end on the scratch store: a share PR opens as the user and passes
  CI; an outcome PR is merged by the validator.

### 1.7 Store CI and template

Reusable workflow `store.yml` with the `pr` and `index` jobs (schema,
re-scan, dangerous-advice lint, outcome validator and SHA-pinned merge,
`INDEX.md` regeneration); `agency ci` subcommands they call;
`store-template/` and the template repo; a setup guide with the manual
steps from ADR 0011.

Depends on: 1.1, 1.3; the user's decision on tool repo visibility.

Acceptance:
- `actionlint` and `zizmor` are clean.
- No job checks out or runs PR content; the top-level `permissions` is
  `{}`.
- End-to-end rejections from ADR 0011's test strategy all hold on the
  scratch store, and a head pushed after validation is not merged.
- An outcome merge does not trigger an `INDEX.md` commit; an experience
  merge does, once.
- A share PR whose last `shares[].by` differs from the PR author fails
  `agency/schema`.
- The lint label is cleared only by a CODEOWNER, and a new push re-applies
  it.
- A Dependabot pin bump PR gets the required checks.

### 1.8 Skill and install docs

The agency skill (trigger rule, citing an experience, the +1 and
`failed`/`not-applicable` prompts, standing-rule offer) and install docs
for each host: Claude Code, Codex CLI, Cursor, VS Code, Amp, and sandboxes
and orbs. The docs set `--mode interactive` for the Phase 1 test users,
and only on hosts where tool calls need human approval, naming the host
setting that must stay on; unattended sandboxes and orbs stay restricted.

Depends on: 1.5, 1.6, 1.7.

Acceptance:
- Installed from the docs alone on Claude Code, Codex CLI and Amp in an
  orb; restricted is the default; each test user's host is set to
  interactive and returns text.
- Each doc block pins an exact package version.

## Coverage of DESIGN.md

Every MCP tool, record field and CI job in DESIGN.md has a ticket.

| DESIGN.md item | Ticket |
|----------------|--------|
| `agency_context`, `agency_search`, `agency_get` | 1.5 |
| `agency_share`, `agency_record_outcome` | 1.6 (gate 1.3) |
| Experience `id`, `title`, `symptoms`, `applies_when`, `stale_when`, `references`, `audience`, `lineage` (`author`, `endorsed`, `shares`), `learned_at`, `review_after_days`, `supersedes`, body sections | schema 1.1; drafted 1.6; shown 1.5 |
| `anchors` | 1.2 |
| `rev` | 1.1 |
| Outcome `experience_id`, `rev`, `by`, `at`, `result`, `context` (`repo`, `deps`), `check`, `note` | schema 1.1; written 1.6; validated 1.7; counted 1.5 |
| `aliases.yaml` | 1.2 (schema 1.1) |
| `.agency/patterns.toml` | 1.3; template 1.7 |
| `INDEX.md` | 1.7 |
| `CODEOWNERS`, `retired/` | 1.7 |
| CI: schema | 1.7 (`agency/schema`) |
| CI: re-scan | 1.7 (`agency/scan`, binary from 1.3) |
| CI: dangerous-advice lint | 1.7 (`agency/lint`) |
| CI: outcome validator and SHA-pinned merge | 1.7 (`agency/outcome`) |
| CI: `INDEX.md` regeneration | 1.7 (`index` job) |
| Restricted and interactive modes | 1.5; install 1.8 |
| Telemetry `recall.jsonl` | 1.5 |
| Triggers in tool descriptions and skill | 1.5, 1.8 |
