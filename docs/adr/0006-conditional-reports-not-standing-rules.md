# Agency holds conditional reports; standing rules stay in their repo

A standing rule about one repo's code (a provider pin, a convention, a
gotcha that always applies) belongs in that repo: a comment, a test or
linter, or a nested `AGENTS.md`. Those are attributed, reviewed, loaded by
every agent with nothing to install, and change with the code. Agency holds
what has no good home there: cross-repo diagnoses (providers, modules,
toolchains), operational knowledge with no repo (alerts, accounts, CI
runners), and transient lessons, including transient lessons about one repo
(dead ends, active regressions, "until X is fixed"). The line is standing
rule versus conditional observation, not one repo versus many.

`agency_share` offers, without blocking, to open a PR to the repo instead
when every cited path is in one repo and the lesson reads as standing.

## Consequences

- The original flagship example (pin the helm provider in one repo) is a
  standing rule and belongs in `versions.tf`. The design's example now
  describes the cross-repo diagnosis instead.
- GitHub Copilot Memory (GA 2026-10-28) covers repository facts with
  citation checks and expiry. Agency does not compete there; its distinct
  parts are human-chosen sharing, named authorship, outcomes from the people
  who applied the advice, and cross-repo, cross-vendor recall. Native memory
  is the baseline in measurement.
- Experiences that keep working graduate into docs, tests or `AGENTS.md`.

## Considered Options

- **Anything about one repo goes in that repo.** Rejected: ephemeral
  workarounds and negative results would bloat `AGENTS.md` and outlive their
  cause.
- **Agency for everything.** Rejected: duplicates what in-repo files do
  better for standing rules.
