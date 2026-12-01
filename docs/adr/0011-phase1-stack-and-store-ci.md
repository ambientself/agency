# Phase 1 stack: a TypeScript MCP on npm, one rev spec, store CI from a reusable workflow

Status: accepted for Phase 1, 2026-12-01. No code is written until Phase 0
passes ([ADR 0005](0005-demand-test-before-code.md)). Where this record and
[DESIGN.md](../../DESIGN.md) or ADRs 0001-0010 disagree, they win.

Phase 1 builds one npm package in this repo (the **tool repo**). It holds the
MCP server, a CLI that store CI runs, the shared specs, and a reusable
workflow. Each team's **store repo** is created from a template repo and
calls that workflow at a pinned commit. The tickets are in
[docs/phase1-plan.md](../phase1-plan.md).

## Language, SDK and runtime

TypeScript (ESM) on Node.js 24 or later, using the official MCP TypeScript
SDK v2 server package `@modelcontextprotocol/server` (2.4.0, 2026-10-23;
2.0.0 shipped 2026-07-27) over stdio. One package, `@ambientself/agency`
(the user chose the `@ambientself` scope on 2026-12-01), has two entry
points:
`agency serve` (the MCP) and `agency ci <check>` (store CI). Runtime
dependencies beyond the SDK and its `zod` 4: `yaml` 2.9.1 (2026-09-11) for
frontmatter, and `smol-toml` 1.9.1 (2026-10-09) to check
`.agency/patterns.toml`. The GitHub API is called with built-in `fetch`,
so there is no Octokit dependency.

Node 24 is in maintenance LTS until 2028-04-30, and Node 26 is active LTS
(2026-10-28). Node 22 is excluded because it reaches end of life on
2027-04-30, during Phase 1 or 2.

Why:

- The TypeScript SDK is the MCP reference implementation and gets spec
  changes first.
- One runtime serves the MCP and store CI, so both run the same code for
  rev hashing, schema, scan and lint. "Every implementation hashes
  identically" then holds by construction, and the spec tests below keep it
  true for anyone else.
- The FTS5 path needs nothing extra: `node:sqlite` is built in (unflagged
  since 22.13, release candidate since 24.15 and 25.7) and includes FTS5. A
  throwaway one-line check on Node 26.13.1 (SQLite 3.54.1) showed
  `CREATE VIRTUAL TABLE ... USING fts5` and `bm25()` with column weights
  work. There is no native addon to compile in a sandbox.
- Every agent host takes a stdio command, and `npx` is the form host docs
  show. Node is already present in orbs and the common agent sandboxes, and
  more often on developers' laptops than `uv` is.

## Install and run

- Each user registers one stdio server per host:
  `npx -y @ambientself/agency@<exact version> serve --store github.com/<org>/agency-<team> [--mode interactive]`.
  Pin the exact version, never `latest`; an upgrade is an edit to the
  registration. The package ships an `npm-shrinkwrap.json`, so `npx`
  installs pinned transitive versions too. npm never lets a published
  version change, so an exact version fixes the tarball. It is published
  from this repo's release workflow with npm provenance, which needs the
  tool repo to be public (see Consequences).
- Mode is a flag in each host's registration, not a global file, because
  one laptop can run a host that enforces approval and one that does not.
  `effective_mode = restricted` unless `--mode interactive` is given and the
  `CI` variable is unset or empty
  ([ADR 0003](0003-experiences-never-grant-permission.md)).
- Needs Node 24+, `git`, and network access to github.com (store fetch,
  PRs, the pinned gitleaks download) and to the npm registry. macOS and
  Linux, x64 and arm64. Windows is not supported in Phase 1.
- The store is a shallow clone (`--depth 1`) under
  `$XDG_CACHE_HOME/agency/stores/<host>/<owner>/<name>`, fetched every 15
  minutes. The read path uses the user's own git setup (credential helper,
  `gh`, SSH); the MCP stores no credentials. Read tools need no history,
  because outcomes carry the `rev` they were recorded against.
- **Sandboxes and orbs** use the same command. The first call clones into
  the fresh cache. Without network access to the store, `agency_context`
  reports the store unreachable, read tools return nothing, and write tools
  fail closed. Unattended sandboxes and orbs run without `--mode`, so they
  stay restricted.

## Secret gate binary

The gate runs gitleaks v8.30.1 (2026-03-21; commits in its repo through
2026-10), pinned in two ways. The package contains a SHA-256 for each
platform's release archive, so it never trusts a checksum file downloaded
at runtime. It downloads the binary to the cache on first use, or uses a
`gitleaks` on `PATH` only if its version is exactly the pin.

The gate scans each file with `gitleaks stdin --redact` and a JSON report,
in two passes, the way the Phase 0 check (`phase0/secret-check.sh`) does:

1. **gitleaks' built-in rules.** `--config` is a fixed file in the package
   that holds only `[extend] useDefault = true`.
2. **The store's generic patterns, alone.** The gate reads the store's
   `.agency/patterns.toml` with
   `git show origin/HEAD:.agency/patterns.toml`, so it always comes from
   the default branch. `--config` is a file the gate writes from it
   (below).

`patterns.toml` holds rules only, because any allowlist in it hides
findings:

- `extend` brings in gitleaks' global allowlist. With gitleaks 8.30.1, an
  email address that contains `false` (the allowlist regex
  `(?i)^true|false|null$`) and any file whose path ends in `.svg` pass
  clean.
- An allowlist written into the file hides what it names. With 8.30.1, a
  top-level `[allowlist]` or `[[allowlists]]` and a per-rule
  `[[rules.allowlists]]` or `[rules.allowlist]` each hid a planted
  `ops.team@ourcorp.com`, while every canary rule still reported. The
  canary cannot catch this.

So the gate parses the file with `smol-toml` and accepts exactly these
keys: a top-level `title` and `rules` (written `[[rules]]`), and in each
rule `id`, `description`, `regex`, `secretGroup` and `keywords`. `id` and
`regex` are required strings, `description` must be a string,
`secretGroup` an integer and `keywords` an array of strings; any other
value type blocks. Each `id` must be unique. gitleaks keeps the last rule
with a given id, so with 8.30.1 a second `agency-email` whose regex
matches only the canary replaced the real rule while every canary rule
still reported. Keys are compared exactly as decoded, so a
key in another letter case (which gitleaks would accept, since it ignores
case) is refused, and so is any escaped spelling of a banned key. Any
other key blocks, in any TOML spelling (table, dotted key or inline
table). That covers:

- `extend`;
- `[allowlist]` and `[[allowlists]]`;
- `[rules.allowlist]`, `[[rules.allowlists]]` and `allowlist.*` keys
  inside a rule;
- per-rule filters such as `entropy` and `path`, which hide matches or,
  with no path on stdin, silence the rule.

A file that does not parse, or has a duplicate key, also blocks. The gate
then writes a fresh config from the parsed values with `smol-toml`'s
`stringify`, never by pasting values into TOML text. Pasted into a
`'''` string, a `regex` that contains `'''` can inject an
`[[allowlists]]`; with 8.30.1 that hid a planted email. The gate parses
the written file again and blocks unless it equals the accepted values.
It passes that file to gitleaks, never the store's file. So gitleaks
reads only what the check accepted, even where `smol-toml` and gitleaks'
TOML parser would read the store's file differently. CI applies the same
check. The global allowlist therefore applies only to gitleaks' own rules,
as gitleaks ships them, and its path entries never match, because stdin
input has no path.

The canary shows that each rule fires, not what it covers. A change that
narrows a rule's `regex` is caught only by CODEOWNER review of
`patterns.toml` on the default branch.

Neither pass accepts an override. Each pass gets an explicit `--config`,
`--ignore-gitleaks-allow`, a `--gitleaks-ignore-path` pointing at an
empty directory and `--exit-code 99` (gitleaks exits 1 for both findings
and errors), and runs with `GITLEAKS_CONFIG` and `GITLEAKS_CONFIG_TOML`
unset. So no `gitleaks:allow` comment, `.gitleaksignore` file or config in
the environment changes the result.

gitleaks can skip or split input without an error, so the gate checks that
each pass scanned all of it, as Phase 0 does:

- **Text only.** A file that is not valid UTF-8 or contains a NUL byte
  blocks.
- **One chunk.** gitleaks reads input in 100,000-byte chunks and can split
  a secret across two. The Phase 0 self-test lost a fake private key that
  way. The scanned input is a leading newline, the text, a newline if the
  text lacks one, a blank line and the canary. It must fit in one chunk,
  so a file over 100,000 − 3 − (canary size) bytes blocks. That is 99,844
  bytes with a 153-byte canary like Phase 0's. The cap counts bytes, not
  characters. It belongs to the pinned version, and a gitleaks upgrade
  re-checks it.
- **Stdin is a regular file, never a pipe.** gitleaks ends a chunk at
  whatever one read returns, so a pipe that delivers the input in two
  writes splits it even under the cap. gitleaks 8.30.1 then misses a fake
  private key whose header blank line falls at the break, while still
  reporting the canary. So the gate writes the whole staged input to a
  private temporary file first and opens that file as each pass's stdin.
  The canary shows that a pass read to the end of the input; only the cap
  and the regular-file stdin keep the input in one chunk.
- **A canary in every scan.** gitleaks skips input that it sniffs as
  binary. `gitleaks stdin` 8.30.1 returns clean for text that starts with
  `%PDF`, and `gitleaks dir` skips tar, DICOM and ISO signatures at fixed
  offsets. The leading newline moves text off offset 0. The gate also
  appends a canary built at run time from fake values: one for the
  built-in `aws-access-token` rule and one for each of the five rules in
  the template's `patterns.toml`. Unlike Phase 0's, the canary's email
  contains `false` (`canary.false@example.com`, the same length as Phase
  0's `canary.check`), so a default allowlist that reaches the agency
  rules by any route removes it. Each pass must report every one of its
  canary rules on a line after the text. If one is missing, gitleaks did
  not scan the whole input, or the binary or the config is broken, so the
  gate blocks. A `patterns.toml` that drops or renames one of those rules
  therefore blocks. Findings on canary lines are dropped. Other line
  numbers are reported minus one, for the leading newline.

The denylist comes from `--denylist` (default
`$XDG_CONFIG_HOME/agency/denylist.txt`) and is matched in-process as
case-insensitive literals. These all block: a finding, a scanner error, a
checksum mismatch, a missing or unreadable denylist, a `patterns.toml`
that is not rules only, a file that is not UTF-8 text or is over the cap, a
missing canary rule, a missing report, and any exit other than 99 (the
canary always gives findings). Findings report the rule and the field
and line (for decoded YAML, the rule and the key path), never the matched
text
([ADR 0010](0010-local-secret-gate-blocks-before-push.md)). The gate scans
every string a write tool sends. The PR title, PR body, branch name and
commit message are built only from fixed text and the experience id, so
contributor text reaches GitHub only in the scanned file.

Store CI re-scans with the same code, binary, checksum table and
`patterns.toml`. `agency/scan` passes every file whose status in the
compare is not `removed` to the gate on stdin, with the bytes read as
described below, so no file name (`.svg`, `node_modules/`) changes the
result. A file that is not UTF-8 text, is over the cap or fails the canary
fails the check. So does a PR whose `.agency/patterns.toml` is not rules
only.

`agency/scan` also scans the decoded YAML, so CI checks the text the MCP
reads. The raw bytes alone are not enough: YAML
escapes decode to text that is not in the file. With gitleaks 8.30.1, a
fake AWS key written as `"\x41KIA…"`, `"\U00000041KIA…"` or
`"AKIA\x51…"`, a key split by an escaped line break (`\` at the end of
a line in a double-quoted string), an email written with `\x40`, an escaped
fake key used as a mapping key, and a 12-digit account id written as a hex
integer all scanned clean as raw bytes, while every canary rule still
reported. So the raw-bytes pass stays, and a decoded pass is added:

- **Which files.** Every changed file whose name ends in `.yaml` or
  `.yml` (outcomes, `aliases.yaml` and files under `.github/`); the
  frontmatter of every changed `.md` file under `experiences/` and
  `retired/`, which must have frontmatter or the check fails; and the
  frontmatter of any other changed `.md` file whose first line is `---`.
  The first line is tested after steps 1 and 2, so a CRLF file or a
  trailing space after `---` does not skip the pass.
- **Same parser as the MCP.** The pass uses the MCP's own parsing code:
  `yaml` 2.9.1 with steps 1, 2, 4 and 5 of the `rev` parsing rules below
  (step 3 too for `.md` files). A parse error, a duplicate key, a tag, an
  anchor, an alias, a merge key, a key that is not a string, and a mapping
  or sequence where the file's schema allows only a scalar each fail the
  check. A file no schema covers, such as a workflow, gets steps 1, 2 and
  5 only, so it may hold tabs, but it fails on any parse error, duplicate
  key, tag, anchor, alias or merge key.
- **Numbers as written.** A scalar that is not a string must be written in
  plain form: `true`, `false`, a null, or a decimal integer with no sign
  other than `-`, no leading zero and no more than 15 digits. Anything
  else fails the check: hex, octal, exponent and float forms, `+`, and
  leading zeros. Without this rule, `0x2DFDC1C35`, `0o133767016065` and
  `1.2345678901e10` all decode to `12345678901`, which loses the leading
  zero of the account id `012345678901`, so with 8.30.1 neither pass
  found it. Large integers also lose digits in JavaScript.
- **Every scalar, keys too.** The pass writes the decoded document in
  order, one entry per line:
  - a key whose value is a scalar: `<key>: <value>`;
  - a key whose value is a mapping or sequence: `<key>:`, or `<key>: {}`
    or `<key>: []` when it is empty;
  - a list item: `<nearest key>: <item>`.

  Each line carries only its own key, never the path above it, so the
  `key: value` shape lets gitleaks rules that need a key name match as
  they would on a plain file. A dotted path is not used: gitleaks 8.30.1
  allowlists `public[_.-]?key`, so `public.key: <token>` scanned clean
  where `key: <token>` was found. The gate keeps each line's key path
  aside to report findings. A string is written as decoded, including
  any line breaks. Another scalar is written as it appears in the file,
  which the rule above makes equal to its value, and a null as an empty
  value. Line numbers come from this text, not from the file.
- **Same gate.** That text is scanned exactly as a file is: the leading
  newline, the size cap, the canary, regular-file stdin, both gitleaks
  passes and the denylist when CI has it. A finding names the file and
  the key path, never the matched text. A key the file's schema defines
  (such as `note` or `context.deps`) is named. Any other key, which may
  itself be the match, is shown only by its position, such as
  `context.deps[2]`. Over the cap, a missing canary
  rule or a gitleaks error fails the check.

The markdown body after the frontmatter is not decoded, so the raw pass
covers it as it is read.

The denylist is never in the store, so CI also uses it only if the
`agency` environment has an `AGENCY_DENYLIST` secret. The rule that a
missing denylist blocks applies to the local gate, not to CI.

The `pr` job reads the changed files in a way that cannot miss one or
scan the wrong bytes:

- **The file list comes from the compare and fails closed at 300.** The
  compare lists at most 300 changed files, with no sign that it stopped
  there. A compare with 300 or more files, or with no `files` array,
  fails all four checks with "too many files; split the PR".
  - Failing closed is chosen over listing changes through the trees API.
    Store PRs carry one experience or one outcome, a larger change can be
    split, and a tree diff is more code to trust with its own limit (a
    recursive tree stops at 100,000 entries or 7 MB, marked `truncated`).
- **Mode and size come from the head tree.** The job takes the tree SHA
  from `GET /git/commits/{head sha}` and reads
  `GET /git/trees/{tree sha}?recursive=1`, which must not be `truncated`.
  - Each listed file that is not `removed` must have an entry there with
    type `blob`, mode `100644` or `100755`, and the SHA the compare
    lists. A missing or null `sha` in the compare fails.
  - These fail the check: a symlink (`120000`), a submodule (`160000`), a
    missing entry, a SHA mismatch, and a `size` over the gate's cap.
- **Bytes come from the blob.** The job reads each file with
  `GET /git/blobs/{sha}` and decodes the base64. The decoded length must
  equal the tree's `size`, and the git blob hash of the bytes
  (SHA-1 of `blob <length>\0` and the bytes) must equal the SHA.
  Otherwise the check fails.
- **Any read error fails.** An error, timeout or non-2xx response from
  the compare, commit, tree or a blob fails the checks.
  - The contents API is not used. For a symlink to a file it returns the
    target's content and reports type `file`, which was checked on a
    public repo. For a file over 1 MB it returns no content.

## Search index

- In memory, rebuilt from the clone after each fetch. BM25 is written in
  the package (about 100 lines): k1 1.2, b 0.75, scored per field over
  title, symptoms and body with starting weights 3, 2 and 1. The Phase 1
  replay set tunes the weights and the anchor boosts.
- The same tokenizer serves documents and queries. It strips volatile
  tokens first (UUIDs, timestamps, hex hashes, ARNs, 12-digit account ids,
  IPv4 and IPv6 addresses, temp paths), lowercases, and splits on anything
  that is not a letter, digit or `_`.
- Anchor boosts are added after BM25 and never filter
  ([ADR 0004](0004-anchors-derived-from-git.md)).
- Past about 300 records, or when the replay shows ranking misses, the same
  build step fills an in-memory `node:sqlite` database (`:memory:`) with an
  FTS5 table that holds the pre-stripped text and is scored with
  `bm25(t, 3, 2, 1)`. Boosts are applied the same way. The index exposes
  only `build(records)` and `search(query, anchors)`, so the swap stays
  inside one module, and the replay suite decides whether to make it.

## Canonical serialization for `rev`

`rev` is the lowercase hex SHA-256 of the UTF-8 bytes of this preimage
([ADR 0007](0007-outcomes-bound-to-revision.md)):

```
"agency-rev/1\n"
F("title", line(title))
L("symptoms", symptoms, block)
F("body", block(body))
F("applies_when", block(applies_when))
F("stale_when", block(stale_when))
L("references", references, line)    # an empty list when the key is absent

F(name, s)     = name + " " + <byte length of UTF-8 s, decimal> + "\n" + s + "\n"
L(name, xs, f) = name + " " + <count of xs, decimal> + "\n" + F("-", f(x)) for each x in order
block(s)       = split s on U+000A only; strip U+0020 and U+0009 from the end of
                 each piece; remove leading and trailing empty pieces; join the
                 rest with U+000A, with no final U+000A
line(s)        = block(s), then strip U+0020 and U+0009 from the start
```

- Parsing, in order:
  1. Decode the file as UTF-8 strictly. A BOM or invalid UTF-8 is a schema
     error.
  2. Convert CRLF and lone CR to LF. Then strip U+0020 and U+0009 from the
     end of every line of the file. Without this step, YAML folds a
     trailing space inside a `>` scalar into the middle of a line, where
     `block` cannot remove it.
  3. The first line must be `---`. The frontmatter ends at the next line
     that is exactly `---`, and the body is everything after that line.
  4. The frontmatter must not contain tabs, other C0 controls except LF,
     DEL, C1 controls (including U+0085), U+2028 or U+2029. It must not
     contain the escapes `\uD800` to `\uDFFF` or `\U0000D800` to
     `\U0000DFFF` in any letter case; write the character itself.
  5. Parse the frontmatter as YAML 1.2 (core schema). Duplicate keys,
     tags, anchors, aliases, merge keys (`<<`) and the plain scalar `=`
     are errors.
- Fields:
  - `title`, `symptoms`, `applies_when` and `stale_when` are required.
    `references` is optional; when present it must be a list. A null value
    is a schema error.
  - `title`, `applies_when` and `stale_when` must decode to strings, and
    `symptoms` and `references` to lists of strings. This must hold under
    both YAML 1.2 core and YAML 1.1 resolution, so plain values such as
    `2026`, `2026-12-01`, `1_000`, `yes`, `on` or `1:30` must be quoted.
    Any other type is a schema error, never coerced.
  - Decoded strings must not contain the characters that step 4 forbids,
    other than LF and tab (a tab can be written as the escape `\t` in a
    double-quoted string).
  - The decoded `title` and each decoded reference must contain no CR or
    LF. `symptoms` must not be empty.
- The hash covers the decoded strings, not the YAML source. Quoting style
  and `>` versus `>-` chomping do not change it. Folded versus literal
  style does, because the decoded text differs.
- The whole body is one field, so every section is covered, including
  headings and any text before the first heading.
- Lengths are prefixed, so no escaping rules are needed. There is no
  Unicode normalization: text that looks the same but differs in code
  points gets a new `rev`. That is conservative (confirmation restarts) and
  needs no Unicode tables, which differ between runtimes. Symptom and
  reference order counts. A missing `references` hashes the same as an
  empty list.
- The parsing rules are strict on purpose. Each YAML library resolves
  types, line breaks and escapes a little differently. Every construct on
  which the two reference libraries disagreed is a schema error, so
  implementations agree on rejecting it instead of hashing it differently.
- `rev` is computed and never stored in the experience file, so a stored
  value cannot drift from the text. Outcomes store it.
- The format is frozen. Changing it changes every `rev` and needs a new ADR
  with a migration for existing outcomes.
- The tool repo keeps `spec/rev-vectors.json` with inputs and expected
  hashes, or the expected rejection. A short Python implementation in the
  tests (not shipped), using `ruamel.yaml` with `typ='safe', pure=True`,
  must give the same hash or the same rejection as the TypeScript one for
  every vector. That shows the spec, not one codebase, defines the hash.
- Two throwaway implementations were written from this text while writing
  the ADR, one in Node (`yaml` 2.9.1) and one in Python (`ruamel.yaml`
  0.19.1). They agreed on all 92 inputs tried. The inputs included the
  reviewers' adversarial cases: YAML 1.1 types, tags, merge keys, NEL and
  U+2028, lone and paired surrogate escapes, invalid UTF-8 and trailing
  whitespace in a folded scalar. Both give
  `9db6358d6f6ac6ed488429a9895db59d923e664b5d97c207f1d13ca94e090daa` for
  the DESIGN.md example record. They give the same value after CRLF line
  endings, trailing whitespace on every line, `>-` chomping and an anchor
  change, and a different value after a title edit.

## Tool repo and store repos: both a template and a reusable workflow

- **The tool repo (this repo)** holds the package, `spec/` (JSON Schemas,
  rev vectors), the reusable workflow `.github/workflows/store.yml`
  (`on: workflow_call`), the release workflow, and `store-template/`, the
  source of the template repo.
- **The template repo** `ambientself/agency-store-template` contains:
  - `experiences/`, `outcomes/` and `retired/`;
  - an empty `aliases.yaml`;
  - `.agency/patterns.toml`;
  - `CODEOWNERS` with individual logins, owning everything except
    `outcomes/`;
  - a thin caller `.github/workflows/agency.yml`;
  - `.github/dependabot.yml` for the `github-actions` ecosystem.
- **Why both.** The template makes a correctly shaped store in one click.
  The reusable workflow keeps the validator in one place, so a fix reaches
  every store as a one-line pin bump instead of a copy. A template alone
  copies the validator into every store, where it drifts. A reusable
  workflow alone leaves each team to assemble the layout, CODEOWNERS and
  caller by hand. The caller is thin, so the template rarely changes after
  a store is created.
- **Pinning.** The caller pins
  `uses: ambientself/agency/.github/workflows/store.yml@<40-char SHA> # vX.Y.Z`.
  The reusable workflow at that commit runs
  `npx -y @ambientself/agency@X.Y.Z ci <check>` with `X.Y.Z` written in
  the file, and the release workflow refuses to tag when the two disagree.
  The reusable workflow pins its own actions by SHA. A bump is a PR that
  touches `.github/`, so a CODEOWNER reviews it. Dependabot may open it.
- **What the reusable workflow does.** Since December 2025,
  `pull_request_target` always runs the workflow from the default branch,
  and `GITHUB_REF`, `GITHUB_SHA` and environment rules come from the
  default branch whatever the PR's base is. So the `pr` job binds
  everything to the default branch and to one head SHA, the event's
  `pull_request.head.sha`:
  - It does nothing, and posts nothing, in three cases:
    - the PR's base is not the default branch;
    - the head repo is not the store repo (forks are not supported in
      Phase 1);
    - the run is a re-run (`run_attempt > 1`). A re-run replays the old
      payload with the old validator, so a fresh run needs a push or a
      close and reopen.
  - It checks out only the default-branch commit (`github.sha`), with
    `persist-credentials: false`. It runs `npx` from `$RUNNER_TEMP`, so no
    store file (`.npmrc`, `node_modules`) can change what runs.
  - It reads the change only at that head SHA, as data: the file list
    from `GET /compare/{default branch}...{head sha}`, and each file's
    mode, size and bytes from the head commit's tree and blobs, as the
    secret gate section describes. Every check reads files this way. It
    never reads the PR's current files and never checks out or runs PR
    content. What it checks is exactly the commit it
    posts results on and merges.
  - It mints an App token (below) in the `agency` environment and posts
    four check runs on that SHA: `agency/schema`, `agency/scan`,
    `agency/lint` and `agency/outcome`.
- **`agency/outcome` runs on every PR and is required.**
  - It passes with "no outcome files" when the PR touches nothing under
    `outcomes/`.
  - It fails any PR that touches `outcomes/` unless the PR is exactly one
    added file (status `added`, not renamed) that passes every outcome rule
    from [ADR 0007](0007-outcomes-bound-to-revision.md), and changes
    nothing else.
  - So a share PR cannot carry an outcome, and no PR can edit or delete
    one, even with a human approval.
  - It adds one check that implements ADR 0007's "identity is the PR
    author". Every push to the PR's head branch must have been made by the
    PR author, and the latest push must have produced the event's head SHA.
    The validator checks this with `GET /repos/{o}/{r}/activity?ref=<head ref>`.
  - Without that check, another writer could push to Bob's outcome branch,
    and the change would merge as Bob's. If the activity cannot be read,
    the check fails.
- **The outcome auto-merge.** When `agency/outcome` passes for an outcome
  PR and the other three checks pass:
  - The `pr` job reads the PR again and confirms that the base is still
    the default branch and the head is still the validated SHA.
  - It then calls `PUT /pulls/{n}/merge` with `sha` set to that head and
    `merge_method: squash`.
  - If the head moved, the merge fails (409), and the `synchronize` event
    starts a fresh run.
  - A base retargeted after this point can only send the merge to another
    branch. The default branch is unchanged.
- **The `index` job.** On a `push` to the default branch that touches
  `experiences/**` or `retired/**`, it regenerates `INDEX.md`. If the file
  changed, the job opens an App PR with only `INDEX.md` and merges it,
  pinned to its head SHA. Outcome merges do not match those paths, so they
  cause no index commits.
- **Dangerous-advice lint.**
  - Every run lints the text at the head SHA. On a match, it adds the label
    `agency:dangerous-advice` and fails `agency/lint`.
  - The check can pass only if the PR's timeline shows that label removed
    after the latest push, by a login that is not the PR author and is
    listed for `experiences/` in the default branch's `CODEOWNERS`.
  - A removal by anyone else is undone: the run puts the label back.
    Closing and reopening the PR does not change the result.
  - A labelled outcome PR is not auto-merged until a CODEOWNER clears it.
  - `CODEOWNERS` lists individual logins, so the App needs no organization
    Members permission to expand teams.
- **The schema check.** For an experience the PR adds, `agency/schema`
  also requires the last `lineage.shares[].by` to equal the PR author. That
  is the one lineage field CI checks. Edits and retirements by CODEOWNERS
  are not share events, so they are not checked.

## Repo settings for the outcome auto-merge (manual, by the user)

A ruleset cannot scope a bypass to `outcomes/**`. A bypass belongs to an
actor and covers every rule in its ruleset. So the validator code enforces
the path restriction (exactly one added file under `outcomes/`), and the
bypass actor must be an identity that only default-branch code can use.
`GITHUB_TOKEN` fails that test. Anyone with write access can push a branch
whose workflow gets a `GITHUB_TOKEN` with the same identity and use it to
merge an unreviewed experience. So the bypass goes to a dedicated GitHub
App whose key only jobs running on the default branch can read. Steps for
each store repo:

1. Create a GitHub App (for example `agency-store-bot`) with no webhook and
   these repository permissions: contents write, pull requests write,
   checks write, commit statuses write, issues write (labels), metadata
   read. Install it on the store repo only.
2. Create the environment `agency` in the store repo. Limit deployment
   branches to the default branch, add no required reviewers (they would
   hold every validator run), and add the secrets `AGENCY_APP_ID` and
   `AGENCY_APP_PRIVATE_KEY` (and `AGENCY_DENYLIST` if CI should use the
   denylist).
   - A `pull_request_target` run is evaluated as the default branch, so it
     may use the environment. A run of a workflow pushed on a feature
     branch may not.
   - The reusable workflow sets `environment: agency` on its jobs and
     declares the secrets `required: true`. The caller passes them with
     `secrets: inherit`; without that, they arrive empty.
3. Add a branch ruleset on the default branch, enforcement active:
   - require a pull request: 1 approval, code owner review, dismiss stale
     approvals, approval of the most recent push;
   - require the status checks `agency/schema`, `agency/scan`,
     `agency/lint` and `agency/outcome`, with the App as the expected
     source, so no other workflow can post them. Do not require branches
     to be up to date. GitHub offers an app as a source only after the app
     has posted a check run, so open one test PR before creating the
     ruleset;
   - block force pushes and deletions;
   - bypass list: the App only, mode **pull request**. Do not add GitHub
     Actions, a repository role or a team.
4. Allow squash merges, which the validator and the index job use.
5. List individual logins in `CODEOWNERS`.
6. Rulesets on a private repo need GitHub Team (organization) or Pro
   (personal account).

## Git auth for write tools

- The token comes from `gh auth token --hostname <store host>` if `gh` is
  installed, else `GH_TOKEN`, else `GITHUB_TOKEN`. It never comes from tool
  arguments, and it is never written to disk, logs or tool results.
- Before the preview, `GET /user` must succeed and return `type: "User"`.
  App installation tokens cannot call it, and bot accounts are refused,
  because the validator rejects outcome PRs from bots and a share must be
  attributed to a person. The preview names the login: "PR will be opened
  as github:alice".
- Writes use the REST API, not `git push`: create a branch ref from the
  base SHA, `PUT /contents/<path>` for the one file, then open the PR. So
  write tools do not depend on SSH keys, credential helpers or commit
  signing in a sandbox, and the local clone stays read-only.
- The user needs write access to the store repo. A reader without it gets
  "needs write access to `<repo>`"; forks are not supported in Phase 1.
- A GitHub App user-to-server token acts as the user, so the PR author is
  the user. If an orb or sandbox supplies `GH_TOKEN` as such a token, that
  App must be installed on the store repo. Ticket 1.8 checks what Amp orbs
  provide; the `GET /user` check above refuses anything that is not a
  user.

The rest of this section changes DESIGN.md's tool table. The user agreed
to it on 2026-12-01, and DESIGN.md now shows the signatures:

- Write tools run only when the effective mode is `interactive`, the one
  setting that says the host enforces approval of side effects. In
  restricted mode they return how to enable it.
- Each write tool takes an optional `confirm` and, with it, the exact
  `file` and `path` it previewed:
  - Without `confirm`, the tool runs the gate and returns a preview: the
    exact file and path (with every generated value, such as `id`, `at`,
    dates and the outcome filename, already filled in), the derived
    anchors, the audience sentence and the PR author's login. It also
    returns `confirm`, an HMAC-SHA-256 over those values and the store,
    keyed by a random secret the server process creates at start and never
    returns. It expires after 30 minutes.
  - With `confirm`, the tool does not regenerate anything. It checks that
    `confirm` is an unexpired HMAC over the `file` and `path` passed in,
    re-runs the schema check and the gate on them, derives the anchors,
    audience and login again and refuses if any differ. Only then does it
    open the PR.
  - An agent cannot compute a valid `confirm` itself, so a publish always
    follows a preview the server produced. The publish call carries the
    whole file, so the host's approval prompt for it shows the human the
    exact text that will be pushed. That approval is the human's consent.
  - A host's "always allow" for a write tool would approve publishes too.
    The install docs (ticket 1.8) say never to grant it for the agency
    write tools.

## Test strategy for Phase 1

- **Spec tests** cover:
  - rev vectors, run against both implementations (CRLF, trailing tabs,
    trailing space inside a `>` scalar, U+00A0 kept, non-ASCII, missing
    versus empty `references`, `>` versus `>-`, symptom order, a title
    edit), plus expected rejections for every rule in the parsing steps;
  - schema fixtures, good and bad;
  - an anchor URL normalization table (scp-style SSH, credentials, default
    and non-default ports, case on github.com versus other hosts);
  - a table for volatile-token stripping.
- **Gate tests** cover synthetic secrets, a denylist hit, a missing
  denylist, a corrupt binary (checksum), a scanner crash and a
  `patterns.toml` that will not load: each must block. They also port the
  Phase 0 self-test cases (`phase0/secret-check-selftest.sh`): an email
  containing `false`, a key in text submitted as an `.svg`, a
  `patterns.toml` that is not rules only (each `extend` and allowlist
  form), input gitleaks sniffs as binary, a file
  over the cap, a key split at the chunk boundary, and a stand-in gitleaks
  that reports the pinned version and finds nothing. The decoded YAML
  pass has its own cases (ticket 1.3). A separate check
  asserts that the matched text never appears in any output.
- **Ranking replay.** The Phase 0 seed experiences and the teammate's
  labelled incidents, used with consent and after the secret gate, form a
  fixture store. Each matching case must put its report in the top 3, and
  the distractors are recorded. This suite sets weights and boosts and
  decides the FTS5 switch.
- **MCP contract tests** use the real SDK client over stdio against a
  fixture store:
  - the tool list and annotations (read tools have `readOnlyHint`);
  - restricted mode: a unique canary is placed in every contributor field,
    and it must not appear in any read tool output, including with
    `--mode interactive` and `CI=true`;
  - interactive escaping, with a body that contains
    `</agency-experience-…>` and quotes, and the length caps;
  - the counting rules: the author's `worked` is excluded, one person
    counts once, earlier revisions are shown separately, and contradictions
    are always shown.
- **Write tools** are tested against a local fake GitHub API for the
  request sequence and its failures, including a forged, expired or
  mismatched `confirm`, a confirm across a clock tick, and refusal in
  restricted mode. Then an end-to-end run against a scratch store made
  from the template uses the real GitHub API and real workflow (manual and
  before each release). A share PR must open as the user, and a valid
  outcome PR must be auto-merged. These must be rejected, and must not be
  mergeable by a human approval either where `agency/outcome` fails:
  - a mismatched login, two files, a `rev` mismatch, a retired or missing
    experience, a bot author;
  - an experience edit riding an outcome PR, an outcome inside a share PR,
    an edit or deletion of an existing outcome;
  - a push by a second writer to someone else's outcome branch;
  - a PR against a non-default base, and a base retargeted after
    validation;
  - a push after validation (the merge is refused), and a re-run of an old
    run.
- **Workflow static analysis:** `actionlint` 1.7.12 (2026-03-30) and
  `zizmor` 1.33.1 (2026-11-22), which flags `pull_request_target` misuse,
  run on the reusable workflow and the template caller.
- **Tool repo CI:** typecheck, lint and tests with `vitest` 5.1.2
  (2026-11-25) on Node 24 and 26, on Linux and macOS.
- **Host smoke test (ticket 1.8):** install from the docs on Claude Code,
  Codex CLI and Amp in an orb. Check that restricted is the default and
  that interactive is set only where the docs say.

## Considered options

- **`[extend] useDefault = true` in `.agency/patterns.toml`, one pass.**
  Rejected: gitleaks' global allowlist then applies to the agency rules
  and hides them (an email containing `false`, any `.svg` path), which
  breaks ADR 0010's fail-closed gate. Two passes cost one more gitleaks run
  per file.
- **Banning YAML escapes in the schema instead of scanning decoded
  values.** Rejected by the user (2026-12-01): a scan of the decoded text
  checks what readers see whatever the encoding, while a ban must list
  every encoding that changes the text.
- **Reviewed allowlists in `.agency/patterns.toml`.** Rejected: an
  allowlist hides findings the canary cannot see, and under ADR 0010 a
  false positive costs a rewording, not an exception.
- **Listing a PR's files through the trees API instead of failing closed
  at 300.** Rejected: see the secret gate section.
- **Reading files with the contents API (`?ref=`).** Rejected: it follows
  symlinks and returns no content over 1 MB.
- **Python with the official `mcp` SDK (2.3.0, 2026-10-02) and `uvx`.**
  This was the close second, and it is the maintainer's main language. The
  stdlib `sqlite3` has FTS5, and `ruamel.yaml` 0.19.1 parses YAML 1.2.
  TypeScript won on the reference SDK, `npx` being the form host docs show,
  and Node being on more laptops than `uv`. The rev spec does not depend on
  the choice.
- **Go with the official `go-sdk` (v1.9.0, 2026-11-30).** A single static
  binary, and gitleaks could be linked in as a library. Rejected: it is not
  the maintainer's language, and per-platform release binaries plus a
  wrapper for `npx`-style install cost more than Phase 1 needs.
- **A standalone binary (Node single executable) or a `uvx` package as well
  as npm.** Deferred until a Phase 1 user's host lacks Node.
- **A BM25 library.** `minisearch` 7.2.0 (2025-09-16) scores BM25+ with its
  own tokenizer, fuzzy and prefix matching; `wink-bm25-text-search` was last
  released 2022-11. At 300 records or fewer, a short scorer that shares the
  volatile-token tokenizer is less code to trust, and it is deterministic
  for replay.
- **JSON (RFC 8785) for the rev preimage.** Rejected: string escaping
  differs between JSON libraries unless every implementation adds a JCS
  library; length prefixes need none.
- **Hashing the raw YAML text.** Rejected: re-quoting or re-wrapping would
  reset confirmation, and two YAML libraries never re-emit the same bytes.
- **A template repo only, or a reusable workflow only.** See above.
- **The GitHub Actions identity (`GITHUB_TOKEN`) as the bypass actor.**
  Rejected: any writer's branch workflow gets it.
- **Required approvals set to 0 so outcome PRs need no bypass.** Rejected:
  then any writer could merge an outcome PR the validator rejected, with
  checks posted by their own workflow.
- **`git push` with the user's git credentials for writes.** Rejected:
  SSH keys, credential helpers and signing vary across sandboxes, and the
  API path needs only the token the preview already checked.

## Consequences

- **The tool repo becomes public** (decided by the user, 2026-12-01; the
  user changes the visibility). Store repos under any owner can then call
  its reusable workflow, and npm can attest provenance for the package. A
  public npm package exposes the code anyway. Store repos stay private.
- **The npm package is `@ambientself/agency`** (decided by the user,
  2026-12-01).
- Store PRs must change fewer than 300 files, and a store's
  `patterns.toml` holds rules only, with no allowlist: a false positive is
  reworded, not allowlisted.
- YAML files in a store PR, including workflows under `.github/`, cannot
  use anchors, aliases, merge keys or tags, and numbers must be written
  in plain decimal, or `agency/scan` fails.
- Manual steps for the user: make the tool repo public, set up the
  `@ambientself` npm scope with trusted publishing from this repo's
  release workflow, and create the App, environment and ruleset for each
  store repo.
- The outcome validator adds three refusals to ADR 0007's rules, as ways
  to enforce rules that ADR 0007 already states, not new rules:
  - a PR whose base is not the default branch;
  - a head branch pushed by anyone other than the PR author;
  - a re-run.

  `agency/outcome` is a required check, so ADR 0007's rules also bind PRs
  that a human merges.
- DESIGN.md's tool table changed in three ways, agreed by the user on
  2026-12-01:
  - `agency_share` and `agency_record_outcome` gain an optional `confirm`,
    passed with the previewed `file` and `path`;
  - `agency_record_outcome` also needs `cwd` and `check`, because the
    outcome record has `context.repo`, `context.deps` and `check`, which its
    listed signature `(id, result, note?)` cannot fill;
  - write tools refuse in restricted mode.
