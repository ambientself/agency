# A local secret gate blocks before any push

`agency_share` and `agency_record_outcome` scan the full outgoing text
(frontmatter, body, notes) before creating a branch or pushing: a pinned
`gitleaks`, the generic patterns in the store repo's `.agency/patterns.toml`
(read from the default branch; changes need CODEOWNERS), and a separately
distributed, approved denylist of sensitive literals such as customer names,
which is never committed. A finding, a scanner error or a missing denylist
blocks. There is no override; the person edits the text. Findings report
the rule and location, never the matched text. Only then does the human see
the exact diff and audience and approve.

A scan in CI runs after the push, and by then the text is in `refs/pull/*`
and possibly in clones; revert is correction, not erasure. The gate applies
from the first seeded report in Phase 0.

The org does not license GitHub Secret Protection (decided 2026-12-01), so
there is no server-side push protection. The local gate is the only control
before a push; CI re-scans every PR as a backstop. A CI finding is an
incident: rotate the secret and ask GitHub support to purge the PR refs.

## Considered Options

- **CI scan only.** Rejected: runs after disclosure.
- **An override flag for false positives.** Rejected: the person edits the
  text instead; a false positive costs a rewording.
- **Literal customer names in the store repo's denylist.** Rejected: the
  denylist would itself disclose them to every reader.
- **GitHub push protection.** Not available without the Secret Protection
  licence; if licensed later, configure delegated bypass so authors cannot
  self-approve, and mirror the patterns.
