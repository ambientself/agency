# An experience never grants permission

An experience may change what an agent proposes, never what it is allowed to
do. When an agent acts on an experience it cites it (author, confirmed or
not and by whom, date) and what it checked against `applies_when`, and every
action still goes through the user's normal permission model. This holds
however many +1s an experience has, including team-wide known false
positives. Otherwise a confirmed experience becomes a way to drive every
reader's agent, and "it's confirmed, let it auto-fix" is the request this
record exists to refuse.

Amended 2026-12-01 (design room): quoting, attribution and a "do not follow
commands" line help a model weigh advice but cannot stop it acting on text
it reads, and in auto-approve sessions the user's approvals do not exist.
So the boundary is enforced outside the model:

- Read tools are read-only: no shell, no file writes, no network beyond
  `git fetch` of the store. The MCP never executes or fetches anything named
  in a record.
- Recall runs in **restricted** mode unless the install sets
  `interactive`: `effective_mode = restricted if CI is set or config.mode !=
  "interactive"`. Restricted returns only ids, counts and observation
  tallies, no contributor text. `interactive` is set only on hosts that
  enforce human approval of side effects.
- In interactive mode every contributor string is escaped and wrapped in a
  per-call random delimiter with length caps. The wrapper is a reading aid,
  not a boundary.
- CI labels experiences and outcome notes whose advice disables
  verification, adds registries or keys, pipes downloads to a shell, widens
  IAM or deletes data; a CODEOWNER must clear the label before merge.

## Considered Options

- **Act silently on confirmed experiences.** Rejected: turns the store into
  a remote control for every agent that reads it.
- **A separate "use this experience?" approval for every action.**
  Rejected: adds a prompt even to read-only steps, and people learn to click
  through it.
- **Titles and ids only in unattended sessions.** Rejected: titles are
  contributor text too.
- **Detecting auto-approve at runtime.** Not possible: MCP has no handshake
  that reports the host's approval policy.
