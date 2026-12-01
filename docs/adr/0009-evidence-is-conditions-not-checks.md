# Evidence is stated conditions; nothing in a record is executed or fetched

An experience states `applies_when` and `stale_when` as text. The reader's
agent checks `applies_when` with its own read-only tools against the
reader's workspace, and the outcome records `check: ran` or `skipped`
(whether a check was attempted, not whether it held). `references` (links,
commits, PRs) are shown to readers and never fetched by the MCP or CI. The
word "verified" is not used.

The earlier `file-contains` check tested that a fix was present, not that
the problem still existed: on a reader's unmigrated branch it failed exactly
when the reader needed the fix, and after an upstream fix it kept passing on
an obsolete lesson. Fetching an author-chosen URL from every reader's
machine is a request forgery and tracking vector. Nightly checks across
repos would need read tokens for many private repos.

## Consequences

- The rule "a +1 counts only when the check ran" is dropped; outcomes record
  `check` instead.
- The dangerous-advice lint covers `applies_when` and `stale_when` as well as
  the body, since the reader's agent acts on them.
- Structured kinds (`file-matches`, `dep-version`, confined to the repo root,
  no network) are a Phase 2 option if outcomes show agents skip or misjudge
  the text check.

## Considered Options

- **Machine checks at recall in the reader's workspace.** Deferred: safe if
  confined, but no evidence yet that text conditions fail.
- **Split checks against the reader's workspace and `origin/HEAD` nightly.**
  Rejected for v1: needs cross-repo tokens.
