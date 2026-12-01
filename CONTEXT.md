# Agency

People choose to share what their coding agents learned, and every shared
item carries where it came from and what happened when others applied it.

## Language

**Experience**:
A shared, conditional field report: a situation, what happened, what
distinguished the cause, what to do, and when it applies and stops applying,
with lineage attached.
_Avoid_: memory (that is the private, unshared form), finding, lesson, tip

**Standing rule**:
Guidance that always holds for one repo's code. It belongs in that repo (a
comment, test, linter or nested `AGENTS.md`), not in Agency.
_Avoid_: convention, policy

**Audience**:
The people who can read a store repo, set by its GitHub permissions and
nothing else. One store repo per audience.
_Avoid_: scope (as a read control), visibility, gift

**Lineage**:
Who learned an experience (human, agent, session), every share event, and
whether the author endorsed it. Only the GitHub identity of the PR author
is checked; the rest is a claim.
_Avoid_: provenance score, history

**Anchor**:
A typed id derived from git by the MCP, never typed: `repo:`, `path:`, and
later `dep:`. Anchors rank search results; they never filter them.
_Avoid_: tag, label, topic

**Symptom**:
Verbatim error text or an alert name stored with an experience, with
volatile tokens stripped. The primary search key.
_Avoid_: keyword, signature

**Recall**:
An agent finding experiences by searching the store while it works on a
user's question. Pulled by the agent, never pushed into a session.
_Avoid_: injection, alert, digest

**Restricted mode**:
The default recall mode, where read tools return only ids, counts and
observation tallies and no contributor text. **Interactive mode** returns
escaped text and is set explicitly on hosts that enforce human approval of
side effects.
_Avoid_: safe mode, read-only mode

**Revision** (`rev`):
A hash of every reader-visible claim in an experience. Changing any claim
changes it.
_Avoid_: version

**Outcome**:
A report, by someone who applied an experience, bound to its revision:
`worked`, `failed` (applied, did not fix it), `not-applicable` (the
conditions did not hold), or `contradicted` (the experience is wrong or no
longer true).
_Avoid_: rating, vote, feedback

**+1**:
A `worked` outcome with no note, given by someone who applied the
experience. Never a reaction to reading it.
_Avoid_: like, upvote, thumbs up

**Confirmed**:
An experience with at least one `worked` outcome from someone other than
its author on its current revision. Shown as who, where and when.
_Avoid_: validated, verified, endorsed, approved

**Applies when / stale when**:
Text conditions under which an experience applies or has become obsolete.
The reader's agent checks them with its own read-only tools; nothing in a
record is executed or fetched.
_Avoid_: evidence check, verification
