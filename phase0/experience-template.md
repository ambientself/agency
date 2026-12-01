---
# Copy this file to experiences/<id>.md in the Phase 0 store and replace
# every <...>. The format is DESIGN.md "Experience record"; keep the keys and
# their order. Delete these comment lines when you are done.
#
# id: exp_<date learned>_<6 hex>; for the hex, run: openssl rand -hex 3
id: exp_<YYYY-MM-DD>_<hex6>
# One line: the claim, not just the topic. A title is part of the claim.
title: '<what breaks, under what conditions>'
# Required. Verbatim error text or alert names, one per item, with volatile
# tokens (UUIDs, timestamps, hashes, ARNs, account ids, IPs, temp paths)
# removed. These are what rg finds. Quote each item.
symptoms:
  - '<verbatim error line>'
  - '<alert name or second error line>'
# When the lesson applies, stated so a reader's agent can check it with
# read-only tools in the reader's workspace (versions, files, settings).
applies_when: >
  <conditions that must hold>
# What makes the lesson obsolete. A pin or workaround still being present is
# not evidence that the problem still exists.
stale_when: >
  <the change that would make this obsolete>
# Shown to readers, never fetched. Use [] if there are none.
references:
  - '<url or doc path>'
# Derived from git, never invented. From the checkout where you learned it:
#   repo: git remote get-url origin (and upstream if it exists), normalised
#         per DESIGN.md "Anchors": lowercase host (and owner/name on
#         github.com, gitlab.com); drop scheme, user, credentials, default
#         ports, .git and trailing slash; keep non-default ports. An SCP-style
#         remote (user@host:Org/X.git) becomes host/org/x.
#   path: the repo-relative directory of the files the lesson cites or the
#         session touched; never just the working directory.
# No dep: anchors in Phase 0. Learned outside a git checkout: use [].
anchors:
  - repo:<host>/<owner>/<name>
  - path:<repo-relative dir>
# Display label only; the store repo's read permission is the boundary.
audience: team:<team>
lineage:
  # agent: the agent that helped learn it; session: an opaque id. Omit
  # either if there is none. Both are shown as claims.
  author: { human: 'github:<login>', agent: '<agent>', session: '<opaque id>' }
  endorsed: true          # false if you are only forwarding an agent's proposal
  shares:
    - { to: 'team:<team>', by: 'github:<login>', at: <YYYY-MM-DD> }
learned_at: <YYYY-MM-DD>
review_after_days: 90     # age flag only
---

## Situation
<What you were doing when it happened.>

## What happened
<What you saw. Paste the error text that is already in symptoms here too if
it helps a reader.>

## What distinguished the cause
<The observation that told this cause apart from the obvious alternatives.>

## What to do
<The fix or workaround, and how to tell it worked. Advice only: an
experience never authorises an agent to act without the usual approvals.>
