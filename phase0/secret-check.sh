#!/usr/bin/env bash
# Phase 0 manual secret check. Run it on every seed experience before it
# leaves your machine (before any commit to the store, branch or push).
#
#   phase0/secret-check.sh --denylist PATH FILE_OR_DIR...
#
# The denylist can also come from $AGENCY_DENYLIST. It is a UTF-8 text file
# of sensitive literals (customer names and the like), one per line; blank
# lines and lines starting with # are ignored. It is distributed separately
# and is never committed to this repo or to the store.
#
# Checks: pinned gitleaks with its built-in rules, gitleaks with
# phase0/patterns.toml, then the denylist (ASCII case-insensitive, any run
# of whitespace or line breaks treated as one space). Findings name the
# rule and file:line, never the matched text.
#
# Exit codes: 0 clean; 1 findings (blocked); 2 could not run the full check
# (blocked). There is no override: edit the text and run it again.

set -u
umask 077

GITLEAKS_VERSION="8.30.1"
CHUNK=100000       # gitleaks reads files in 100,000-byte chunks

die() { echo "secret-check: BLOCKED: $*" >&2; exit 2; }

script_dir=$(cd "$(dirname "$0")" && pwd -P) || die "cannot locate script directory"
patterns="$script_dir/patterns.toml"
denylist="${AGENCY_DENYLIST:-}"
targets=()

while [ $# -gt 0 ]; do
  case "$1" in
    --denylist) [ $# -ge 2 ] || die "--denylist needs a path"; denylist=$2; shift 2 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    --) shift; while [ $# -gt 0 ]; do targets+=("$1"); shift; done ;;
    -*) die "unknown option $1" ;;
    *) targets+=("$1"); shift ;;
  esac
done

# Text files only: no NUL bytes and valid UTF-8.
# shellcheck disable=SC2094  # reads the same file twice, writes nothing
is_text() { LC_ALL=C tr -d '\000' < "$1" | cmp -s - "$1" && iconv -f UTF-8 -t UTF-8 "$1" > /dev/null 2>&1; }

[ ${#targets[@]} -gt 0 ] || die "nothing to scan; pass files or directories"
[ -n "$denylist" ] || die "no denylist given (--denylist PATH or \$AGENCY_DENYLIST)"
[ -f "$denylist" ] && [ -r "$denylist" ] || die "denylist not found or not readable: $denylist"
is_text "$denylist" || die "denylist is not UTF-8 text: $denylist"
case "$denylist" in /*) ;; *) denylist="./$denylist" ;; esac
[ -f "$patterns" ] && [ -r "$patterns" ] || die "patterns file not found or not readable: $patterns"

entries=$(LC_ALL=C awk 'FNR == 1 { sub(/^\357\273\277/, "") } { sub(/\r$/, "") } /^[[:space:]]*(#|$)/ { next } { n++ } END { print n + 0 }' "$denylist") \
  || die "cannot read denylist"
[ "$entries" -gt 0 ] || die "denylist has no entries: $denylist"

gitleaks_bin="${GITLEAKS:-$(command -v gitleaks || true)}"
[ -n "$gitleaks_bin" ] && [ -x "$gitleaks_bin" ] || die "gitleaks not found; install v$GITLEAKS_VERSION (see phase0/README.md)"
found_version=$("$gitleaks_bin" version 2>/dev/null) || die "gitleaks did not run"
found_version=${found_version#v}
[ "$found_version" = "$GITLEAKS_VERSION" ] || die "gitleaks is $found_version; this check is pinned to $GITLEAKS_VERSION"

work=$(mktemp -d "${TMPDIR:-/tmp}/secret-check.XXXXXX") || die "cannot create temp dir"
trap 'rm -rf "$work"' EXIT
# gitleaks reports resolved paths; macOS $TMPDIR sits behind a symlink.
work=$(cd "$work" && pwd -P) || die "cannot resolve temp dir"
mkdir -p "$work/scan" "$work/text" "$work/lines" "$work/orig" "$work/cwd" "$work/noignore" \
  || die "cannot create temp dirs"

# A canary, built at run time and appended to every staged file. Each
# gitleaks pass must flag it in every file with every rule listed for that
# pass below. If it does not, gitleaks did not really scan that file (it
# skipped it as binary, or the binary or config is broken), and the check
# fails closed.
akid="AKIA$(printf 'QW5H7KZ2RT4M3XPL')"
printf 'aws_access_key_id = %s\nrole arn:aws:iam::%s:role/canary\nmail canary.check@%s\nnet 10.20.0.0/16\nhost build01.%s\n' \
  "$akid" "2109876$(printf '54321')" "example.com" "internal" > "$work/canary" || die "cannot write canary"
# Keep each staged file (leading newline, text, trailing newline, blank
# line, canary) inside one gitleaks chunk, so no secret is split across two.
MAX_BYTES=$((CHUNK - 3 - $(wc -c < "$work/canary"))) || die "cannot size canary"

# Stage every file as text/<n> (one leading newline, then the text, ending
# in a newline) and scan/<n> (text/<n>, a blank line, the canary), record
# text/<n>'s line count in lines/<n> and the original path in orig/<n>.
# Neutral names keep gitleaks' path allowlists (.svg, node_modules, ...)
# and any .gitleaksignore or .gitleaks.toml in the scanned text from
# applying. Reported lines are shifted back by one; findings past
# lines/<n> are the canary.
n=0
stage() {
  local src=$1 size
  n=$((n + 1))
  [ -r "$src" ] || die "cannot read $src"
  size=$(wc -c < "$src" | tr -d ' ') || die "cannot read $src"
  [ "$size" -le "$MAX_BYTES" ] || die "$src is over $MAX_BYTES bytes; experiences are small, so trim or split it"
  is_text "$src" || die "$src is not UTF-8 text (binary, compressed or another encoding)"
  { printf '\n'; cat "$src"; } > "$work/text/$n" || die "cannot stage $src"
  if [ -n "$(tail -c 1 "$work/text/$n")" ]; then printf '\n' >> "$work/text/$n" || die "cannot stage $src"; fi
  wc -l < "$work/text/$n" | tr -d ' ' > "$work/lines/$n" || die "cannot stage $src"
  { cat "$work/text/$n"; printf '\n'; cat "$work/canary"; } > "$work/scan/$n" || die "cannot stage $src"
  printf '%s' "$src" > "$work/orig/$n" || die "cannot stage $src"
}
for t in "${targets[@]}"; do
  if [ -d "$t" ]; then
    find -L "$t" -name .git -prune -o -type f -print0 > "$work/list" 2> /dev/null || die "cannot list files in $t"
    while IFS= read -r -d '' f; do stage "$f"; done < "$work/list"
  elif [ -f "$t" ]; then
    stage "$t"
  else
    die "no such file or directory: $t"
  fi
done
[ "$n" -gt 0 ] || die "no files to scan"

printf '[extend]\nuseDefault = true\n' > "$work/builtin.toml" || die "cannot write config"

findings="$work/findings"
: > "$findings" || die "cannot write findings"
printf '%s\n' '{{ range . }}{{ .RuleID }}	{{ .File }}	{{ .StartLine }}' '{{ end }}' > "$work/report.tmpl"

# run_gitleaks LABEL CONFIG CANARY_RULE...
run_gitleaks() {
  local label=$1 config=$2 out="$work/$1.out" status rule file line r k i
  shift 2
  (
    cd "$work/cwd" || exit 2
    env -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML "$gitleaks_bin" dir "$work/scan" \
      --config "$config" \
      --gitleaks-ignore-path "$work/noignore" \
      --ignore-gitleaks-allow \
      --redact --no-banner --log-level error \
      --exit-code 99 \
      --report-format template --report-template "$work/report.tmpl" \
      --report-path "$out"
  ) > /dev/null 2> "$work/$label.err"
  status=$?
  if [ "$status" -ne 99 ] || [ ! -s "$out" ]; then
    sed 's/^/  /' "$work/$label.err" >&2
    die "gitleaks ($label) failed (exit $status)"
  fi
  : > "$work/$label.canary"
  while IFS='	' read -r rule file line; do
    [ -n "$rule" ] || continue
    k=${file##*/}
    [ -f "$work/orig/$k" ] || die "gitleaks ($label) reported an unknown file"
    if [ "$line" -gt "$(cat "$work/lines/$k")" ]; then
      printf '%s %s\n' "$k" "$rule" >> "$work/$label.canary" || die "cannot write canary results"
    else
      printf 'gitleaks:%s\t%s:%s\n' "$rule" "$(cat "$work/orig/$k")" "$((line - 1))" >> "$findings" \
        || die "cannot write findings"
    fi
  done < "$out"
  i=0
  while [ "$i" -lt "$n" ]; do
    i=$((i + 1))
    for r in "$@"; do
      grep -qxF "$i $r" "$work/$label.canary" \
        || die "gitleaks ($label) did not fully scan $(cat "$work/orig/$i") (canary rule $r missing); gitleaks may have taken it for a binary file; reword or split it"
    done
  done
}

# 1. gitleaks built-in rules (with gitleaks' own allowlist for them).
run_gitleaks builtin "$work/builtin.toml" aws-access-token
# 2. The generic patterns, alone, so no default allowlist can hide them.
run_gitleaks patterns "$patterns" agency-aws-arn agency-aws-account-id agency-email agency-private-ipv4 agency-internal-domain

# 3. Denylist: each entry is a literal, matched ASCII case-insensitively
# with any run of whitespace (including line breaks) treated as one space.
k=0
while [ "$k" -lt "$n" ]; do
  k=$((k + 1))
  LC_ALL=C awk '
    function norm(s) { s = tolower(s); gsub(/[[:space:]]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s); return s }
    NR == FNR {
      if (FNR == 1) sub(/^\357\273\277/, "")
      sub(/\r$/, "")
      if ($0 ~ /^[[:space:]]*(#|$)/) next
      e = norm($0)
      if (e != "") { m++; entry[m] = e; entry_line[m] = FNR }
      next
    }
    {
      l = norm($0)
      start[FNR] = length(text) + (text == "" ? 1 : 2)
      if (l != "") text = (text == "" ? l : text " " l)
      last = FNR
    }
    END {
      if (m == 0) exit 3
      for (i = 1; i <= m; i++) {
        off = 0
        while ((p = index(substr(text, off + 1), entry[i])) > 0) {
          pos = off + p
          ln = 1
          for (j = 1; j <= last; j++) if (start[j] <= pos) ln = j
          printf "denylist:entry-%d\t%d\n", entry_line[i], ln - 1
          off = pos
        }
      }
    }' "$denylist" "$work/text/$k" > "$work/deny.out" || die "denylist scan failed"
  while IFS='	' read -r rule line; do
    printf '%s\t%s:%s\n' "$rule" "$(cat "$work/orig/$k")" "$line" >> "$findings" || die "cannot write findings"
  done < "$work/deny.out"
done

if [ -s "$findings" ]; then
  sort -u "$findings" > "$work/findings.sorted" || die "cannot sort findings"
  echo "secret-check: BLOCKED: $(wc -l < "$work/findings.sorted" | tr -d ' ') finding(s). Rule and location only; edit the text and run again." >&2
  awk -F '\t' '{ printf "  %-40s %s\n", $1, $2 }' "$work/findings.sorted" >&2
  exit 1
fi

echo "secret-check: clean ($n file(s); gitleaks $GITLEAKS_VERSION built-in rules + $(basename "$patterns"); denylist $entries entries)"
