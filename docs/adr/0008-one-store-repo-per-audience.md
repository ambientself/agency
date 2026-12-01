# One store repo per audience; scope is not access control

Everyone who reads a store repo clones all of it, and git has no
per-directory read permission. So an audience is a repo: v1 has one private
repo for one team, laid out flat (`experiences/`, `outcomes/`, `retired/`).
The `audience:` field is a display label, and the share preview states the
real boundary in plain words: "readable by everyone with access to
`<repo>`". There are no person-to-person gifts; to point a teammate at an
experience, @mention them on its PR.

An org audience later is a second repo, which is a real read boundary.
Promotion copies the experience text with a new share event and a summary
of outcome results by person; outcome notes are copied only with their
authors' consent, and the preview shows the wider audience and the exact
copied text.

## Consequences

- Earlier claims that an experience "reaches only readers in its scope" or
  that a gift has "that person as the only reader" were false and are
  removed.
- Revert corrects a mistake for future readers; it does not remove text
  from existing clones.
- Private gifts and finer access control need a service (Phase 3).

## Considered Options

- **`team/`, `org/`, `person/` directories in one repo with CODEOWNERS.**
  Rejected: directories route review but pretend to be audiences, and
  moving an experience between them breaks outcome paths.
- **Per-revision files.** Rejected: git history and `rev` already hold
  revisions.
