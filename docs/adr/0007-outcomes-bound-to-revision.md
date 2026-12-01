# Outcomes are bound to a revision and auto-merged by a pinned validator

Each outcome records `rev`, a sha256 over a canonical serialization of every
reader-visible claim of the experience it was applied to: title, symptoms,
every body section, `applies_when`, `stale_when` and `references`, in fixed
order, with LF line endings and trailing whitespace stripped. Routing
metadata (anchors, audience, lineage, dates) is excluded. Only outcomes on
the current `rev` count toward confirmation; earlier ones are shown
separately. Without this, an experience could collect +1s and then be
edited to say something else while keeping "worked: 5".

Outcomes are one-file PRs opened by `agency_record_outcome` with the human's
own GitHub auth after host approval, and they merge without a reviewer:

- a `pull_request_target` workflow runs base-branch code, reads the diff
  through the API, and never checks out PR content;
- it requires exactly one added file `outcomes/<id>/<utc>_<login>.yaml`, the
  filename login equal to the PR author and to `by`, a non-bot author, a
  valid schema, a clean scan, and `rev` equal to the experience's current
  `rev` on the base branch;
- it merges through the API with the validated head SHA, so a later push
  cannot ride the PR into `experiences/`.

The author may record `failed` or `contradicted` on their own experience;
only `worked` excludes the author. Confirmation counts distinct people.

## Considered Options

- **A signed commit and reviewed PR per +1.** Rejected: signing keys are
  missing in sandboxes, GitHub re-signs squash merges with its own key, and a
  review queue per +1 kills outcome capture.
- **Trust `github.actor`.** Rejected: it is whoever triggered the run, and a
  re-run changes it.
- **A GitHub issue form.** Viable, but adds a second write path; the
  one-file PR reuses the share path and the same validator.
- **Hash the body only, or the whole file.** Rejected: body-only lets a
  title or symptom change re-point old successes; whole-file resets on
  routing changes.
- **New id on every edit.** Rejected: loses the history of earlier
  revisions; a new id is used only when another author supersedes it.
