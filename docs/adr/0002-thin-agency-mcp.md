# Recall runs through a thin agency MCP, not the local knowledge store

Every user, including the first, gets recall and outcome capture from a small
`agency` MCP server that clones the shared experience repo, searches
experiences by anchor and text, and opens outcome PRs. Installing it is one
MCP registration plus the skill rule. The original design relied on each
person's local knowledge store, but only one person runs that pipeline
(background jobs, local embeddings, a summariser), and nobody will install
all of it to read a folder of markdown. A full knowledge store may index the
same repo as an extra, but nothing depends on it.

## Consequences

- With no entity graph behind it, anchors are matched as exact strings. An
  experience is found by anchor only when it was tagged with the same id the
  reader's agent searches for, so the anchor vocabulary must be small and
  written down.
- Sharing and recall no longer depend on any one person's laptop or model
  account.
