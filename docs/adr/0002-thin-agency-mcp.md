# Recall runs through a thin agency MCP, not the local knowledge store

Every user, including the first, gets recall and outcome capture from a small
`agency` MCP server that clones the store repo, fetches it every 15 minutes,
indexes experiences in memory, and opens share and outcome PRs. Installing
it is one MCP registration plus the skill rule. The original design relied on
each person's local knowledge store, but only one person runs that pipeline
(background jobs, local embeddings, a summariser), and nobody will install
all of it to read a folder of markdown. A full knowledge store may index the
same repo as an extra, but nothing depends on it.

Amended 2026-12-01 (design room): the MCP has five tools: `agency_context`,
`agency_search` and `agency_get` (read-only), and `agency_share` and
`agency_record_outcome` (write, host approval). Search is BM25 over title,
symptoms and body with volatile tokens stripped, plus anchor boosts; anchors
never filter (see [ADR 0004](0004-anchors-derived-from-git.md)). SQLite
FTS5 waits until about 300 records or replay shows ranking misses. The MCP
is built only after Phase 0 passes
([ADR 0005](0005-demand-test-before-code.md)); until then a hand-kept
`INDEX.md` and `rg` stand in for it.

## Consequences

- Recall depends on the agent searching. The trigger rule ("before debugging
  an error or failed plan, build or deploy, and before upgrading a
  dependency") lives in the tool descriptions as well as the skill, so it
  works across agent vendors.
- `agency_context` always reports the total store size alongside the count
  for this repo, so a zero for this repo does not teach the agent to skip
  search.
- Sharing and recall do not depend on any one person's laptop or model
  account.
