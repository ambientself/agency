# Anchors are derived from git, never written by hand

The agency MCP computes an experience's anchors from the working directory
at share time, and the reader's anchors the same way at recall time:
`repo:<owner>/<name>` from the git remote, plus `path:<repo-relative dir>`.
Nobody, human or model, types an anchor. Recall matches on the repo and
ranks experiences whose path shares a prefix with the reader's directory
higher. Since anchors match as exact strings (ADR 0002), hand-written ids
drift with every author (`tf-module:eks` vs `tf_root:...`), and the git
remote is the only identifier spelled the same on every laptop and team.

## Consequences

- An experience that applies across many repos (an AWS account, a shared
  module) is anchored only to the repo where it was learned. Text search on
  the error or symptom has to find it elsewhere.
- Other anchor kinds (AWS account, service, module) are added only when
  recall is shown to miss because they are absent, and each must also be
  derivable, not typed.
- Experiences learned outside a git checkout carry no anchor and rely on
  text search.
