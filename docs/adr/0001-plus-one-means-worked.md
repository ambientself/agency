# A +1 means "I applied it and it worked"; there are no likes

A +1 on an experience is a `worked` outcome with no note, recorded by the
person giving it against the experience's current revision, and it counts
only when that person is not the author. The first such +1 makes the
experience **confirmed**, shown as who, where and when ("worked for bob on
aws-infrastructure-tf, 2026-12-04"), never as a bare count or score. There
is no reaction that means "looks useful": a count of people who read and
agreed would look like evidence without being any, and once readers learn to
trust the number its meaning cannot be changed without invalidating every
count already recorded. The +1 exists to make outcome capture nearly free,
which is the adoption risk the MVP most depends on.

Amended 2026-12-01 (design room): "validated" became "confirmed", counted
per revision and per distinct person, because a same-team signer is not
independent proof and an edited experience must not inherit old successes
(see [ADR 0007](0007-outcomes-bound-to-revision.md)). Recording an outcome
needs no personal commit signing.

## Considered Options

- **Plain likes alongside outcomes.** Rejected: two numbers on every
  experience, and readers and ranking would drift toward the larger, cheaper
  one.
- **Outcomes only, always with a written note.** Rejected: too much friction;
  most people who benefit would record nothing.
- **A "validated" label after one +1.** Replaced: it implies more than one
  teammate's report shows.
