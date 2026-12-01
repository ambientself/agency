#!/usr/bin/env bash
# Phase 0 manual secret check. Run it on every seed experience before it
# leaves your machine (before any commit to the store, branch or push).
#
#   phase0/secret-check.sh --denylist PATH [--patterns PATH] FILE_OR_DIR...
#
# The denylist can also come from $AGENCY_DENYLIST. It is a plain text file
# of sensitive literals (customer names and the like), one per line; blank
# lines and lines starting with # are ignored. It is distributed separately
# and is never committed to this repo or to the store.
#
# Checks: pinned gitleaks with its built-in rules plus phase0/patterns.toml,
# then the denylist (case-insensitive, whitespace and line breaks treated as
# one space). Findings name the rule and file:line, never the matched text.
#
# Exit codes: 0 clean; 1 findings (blocked); 2 could not run the full check
# (blocked). There is no override: edit the text and run it again.

set -u
umask 077

GITLEAKS_VERSION="8.30.1"

die() { echo "secret-check: BLOCKED: $*" >&2; exit 2; }

script_dir=$(cd "$(dirname "$0")" && pwd -P) || die "cannot locate script directory"
patterns="$script_dir/patterns.toml"
denylist="${AGENCY_DENYLIST:-}"
targets=()

while [ $# -gt 0 ]; do
  case "$1" in
    --denylist) [ $# -ge 2 ] || die "--denylist needs a path"; denylist=$2; shift 2 ;;
    --patterns) [ $# -ge 2 ] || die "--patterns needs a path"; patterns=$2; shift 2 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    --) shift; while [ $# -gt 0 ]; do targets+=("$1"); shift; done ;;
    -*) die "unknown option $1" ;;
    *) targets+=("$1"); shift ;;
  esac
done

[ ${#targets[@]} -gt 0 ] || die "nothing to scan; pass files or directories"
[ -n "$denylist" ] || die "no denylist given (--denylist PATH or \$AGENCY_DENYLIST)"
[ -f "$denylist" ] && [ -r "$denylist" ] || die "denylist not found or not readable: $denylist"
[ -f "$patterns" ] && [ -r "$patterns" ] || die "patterns file not found or not readable: $patterns"

entries=$(awk '{ sub(/\r$/, "") } /^[[:space:]]*(#|$)/ { next } { n++ } END { print n + 0 }' "$denylist") \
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

# Copy every target into its own numbered slot. Scanning the copy (from an
# empty working directory) keeps a .gitleaksignore or .gitleaks.toml in the
# scanned text from switching rules off, and -L follows symlinks so linked
# files are scanned rather than skipped.
mkdir -p "$work/scan" "$work/cwd" "$work/noignore" || die "cannot create temp dirs"
i=0
for t in "${targets[@]}"; do
  i=$((i + 1))
  [ -e "$t" ] || die "no such file or directory: $t"
  mkdir "$work/scan/$i" || die "cannot stage $t"
  if [ -d "$t" ]; then
    cp -RL "$t/." "$work/scan/$i/" || die "cannot copy $t"
    rm -rf "$work/scan/$i/.git"
  else
    cp -L "$t" "$work/scan/$i/" || die "cannot copy $t"
  fi
done

# Map a staged path back to what the user passed.
original_path() {
  local rel=${1#"$work/scan/"} n rest t
  n=${rel%%/*}
  rest=${rel#*/}
  t=${targets[$((n - 1))]}
  if [ -d "$t" ]; then echo "${t%/}/$rest"; else echo "$t"; fi
}

findings="$work/findings"
: > "$findings"

# 1. gitleaks: built-in rules plus the generic patterns.
printf '%s\n' '{{ range . }}{{ .RuleID }}	{{ .File }}	{{ .StartLine }}' '{{ end }}' > "$work/report.tmpl"
(
  cd "$work/cwd" || exit 2
  env -u GITLEAKS_CONFIG -u GITLEAKS_CONFIG_TOML "$gitleaks_bin" dir "$work/scan" \
    --config "$patterns" \
    --gitleaks-ignore-path "$work/noignore" \
    --ignore-gitleaks-allow \
    --redact --no-banner --log-level error \
    --exit-code 99 \
    --report-format template --report-template "$work/report.tmpl" \
    --report-path "$work/gitleaks.out"
) > /dev/null 2> "$work/gitleaks.err"
status=$?
if [ "$status" -eq 99 ] && [ -s "$work/gitleaks.out" ]; then
  while IFS='	' read -r rule file line; do
    [ -n "$rule" ] || continue
    printf 'gitleaks:%s\t%s:%s\n' "$rule" "$(original_path "$file")" "$line" >> "$findings"
  done < "$work/gitleaks.out"
elif [ "$status" -ne 0 ] || [ ! -f "$work/gitleaks.out" ]; then
  sed 's/^/  /' "$work/gitleaks.err" >&2
  die "gitleaks failed (exit $status)"
fi

# 2. Denylist: each entry is a literal, matched case-insensitively with any
# run of whitespace (including line breaks) treated as one space.
find "$work/scan" -type f > "$work/files" || die "cannot list staged files"
while IFS= read -r f; do
  awk -v file="$f" '
    function norm(s) { s = tolower(s); gsub(/[[:space:]]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s); return s }
    NR == FNR {
      sub(/\r$/, "")
      if ($0 ~ /^[[:space:]]*(#|$)/) next
      e = norm($0)
      if (e != "") { n++; entry[n] = e; entry_line[n] = FNR }
      next
    }
    {
      l = norm($0)
      start[FNR] = length(text) + (text == "" ? 1 : 2)
      if (l != "") text = (text == "" ? l : text " " l)
      last = FNR
    }
    END {
      if (n == 0) exit 3
      for (k = 1; k <= n; k++) {
        off = 0
        while ((p = index(substr(text, off + 1), entry[k])) > 0) {
          pos = off + p
          ln = 1
          for (j = 1; j <= last; j++) if (start[j] <= pos) ln = j
          printf "denylist:entry-%d\t%s\t%d\n", entry_line[k], file, ln
          off = pos
        }
      }
    }' "$denylist" "$f" > "$work/deny.out" || die "denylist scan failed"
  while IFS='	' read -r rule file line; do
    printf '%s\t%s:%s\n' "$rule" "$(original_path "$file")" "$line" >> "$findings"
  done < "$work/deny.out"
done < "$work/files"

if [ -s "$findings" ]; then
  sort -u "$findings" > "$work/findings.sorted" || die "cannot sort findings"
  echo "secret-check: BLOCKED: $(wc -l < "$work/findings.sorted" | tr -d ' ') finding(s). Rule and location only; edit the text and run again." >&2
  awk -F '\t' '{ printf "  %-40s %s\n", $1, $2 }' "$work/findings.sorted" >&2
  exit 1
fi

echo "secret-check: clean ($i target(s); gitleaks $GITLEAKS_VERSION + $(basename "$patterns"); denylist $entries entries)"
