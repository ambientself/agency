# An experience never grants permission

An experience may change what an agent proposes, never what it is allowed to
do. When an agent acts on an experience it cites it (author, validated or
unconfirmed, +1 count, date) and the check it ran against live state, and
every action still goes through the user's normal permission model. This
holds however many +1s an experience has, including team-wide known false
positives. Otherwise a validated experience becomes a way to drive every
reader's agent, and "it's validated, let it auto-fix" is the request this
record exists to refuse.

## Considered Options

- **Act silently on validated experiences.** Rejected: turns the shared repo
  into a remote control for every agent that reads it.
- **A separate "use this experience?" approval for every action.**
  Rejected: adds a prompt even to read-only steps, and people learn to click
  through it.
