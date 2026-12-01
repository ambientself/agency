# Anchors are derived from git, never written by hand, and only rank

The agency MCP computes anchors from git, both at share time and at recall
time. Tools take a working directory and file paths; nobody, human or model,
types an anchor. Hand-written ids drift with every author (`tf-module:eks`
vs `tf_root:...`), and the git remote is the only identifier spelled the
same on every laptop and team.

Amended 2026-12-01 (design room):

- **Anchors rank; they never filter.** Matching on `repo:` would hide an
  experience learned in repo A from a reader in repo B, which is the
  cross-repo case Agency exists for. Symptoms and text are the primary
  match; `repo:`, `path:` and `dep:` add boosts.
- **`repo:<host>/<owner>/<name>`** comes from `origin`; an `upstream` remote,
  if present, is recorded as a second `repo:` anchor. Normalize by
  lowercasing the host (and owner and name on case-insensitive hosts such
  as github.com), stripping scheme, user, credentials, default ports, `.git`
  and trailing slash, and keeping non-default ports.
- **`path:`** comes from the files the experience cites or the session
  touched, confirmed in the share preview, not from the working directory,
  which is usually the repo root. It boosts by shared directory components.
- **`symptoms:`** are required and carry error text and alert names; they
  are how experiences with no repo are found.
- **Renames** go in a CODEOWNERS-reviewed `aliases.yaml`; each entry cites a
  host-confirmed redirect or stable repo id.
- **`dep:<ecosystem>/<name>`** from lock files is the first new kind. It
  ships in Phase 1 only if the Phase 0 replay shows symptom search missing a
  cross-repo case it would have caught.

## Consequences

- Other kinds (AWS account, service) are added only when debriefs show
  recall missed without them, and each must be derivable, not typed.
- Experiences learned outside a git checkout carry no anchor and rely on
  symptoms and text.
