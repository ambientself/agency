#!/usr/bin/env bash
# Self-test for secret-check.sh. Run it once after installing gitleaks to see
# that the check passes clean text and blocks everything else:
#
#   phase0/secret-check-selftest.sh
#
# The fake key is assembled at run time so no key-shaped string is ever
# committed. Samples live in a temp dir that is removed afterwards.

set -u
here=$(cd "$(dirname "$0")" && pwd -P)
check="$here/secret-check.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/secret-check-selftest.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT
fail=0

cat > "$tmp/denylist.txt" <<'EOF'
# test denylist
Globex Industries
EOF

mkdir "$tmp/clean" "$tmp/key" "$tmp/deny" "$tmp/allow"
cat > "$tmp/clean/exp.md" <<'EOF'
---
id: exp_2026-12-01_000000
title: plan fails after a provider upgrade
symptoms:
  - 'Error: Unsupported argument'
---
Pin the provider until the module is migrated.
EOF

# A fake AWS access key id and secret, built from parts.
akid="AKIA$(printf 'QW5H7KZ2RT4M3XPL')"
secret="$(printf 'wJa9rXUtnF7EMI')/$(printf 'K7MDENGbPxRfiCY3s')$(printf 'Zq8LkTbVn')"
cp "$tmp/clean/exp.md" "$tmp/key/exp.md"
printf 'aws_access_key_id = %s\naws_secret_access_key = %s\n' "$akid" "$secret" >> "$tmp/key/exp.md"

cp "$tmp/clean/exp.md" "$tmp/deny/exp.md"
printf 'Seen first in the globex\n   industries billing account.\n' >> "$tmp/deny/exp.md"

# An inline gitleaks:allow and a .gitleaksignore are not overrides.
cp "$tmp/clean/exp.md" "$tmp/allow/exp.md"
printf 'aws_secret_access_key = %s # gitleaks:allow\n' "$secret" >> "$tmp/allow/exp.md"
printf 'exp.md:generic-api-key:8\n' > "$tmp/allow/.gitleaksignore"

expect() { # name, expected exit, command...
  local name=$1 want=$2 got out
  shift 2
  out=$("$@" 2>&1); got=$?
  if [ "$got" -eq "$want" ]; then
    echo "ok   $name (exit $got)"
  else
    echo "FAIL $name: expected exit $want, got $got"; fail=1
  fi
  printf '%s\n' "$out" | sed 's/^/       /'
  for s in "$akid" "$secret" "Globex" "globex"; do
    case "$out" in *"$s"*) echo "FAIL $name: output contains matched text"; fail=1 ;; esac
  done
}

expect "clean sample passes"        0 "$check" --denylist "$tmp/denylist.txt" "$tmp/clean"
expect "planted fake key blocks"    1 "$check" --denylist "$tmp/denylist.txt" "$tmp/key"
expect "denylist hit blocks"        1 "$check" --denylist "$tmp/denylist.txt" "$tmp/deny"
case "$("$check" --denylist "$tmp/denylist.txt" "$tmp/key" 2>&1)" in
  *"$tmp/key/exp.md:8"*) echo "ok   finding names the scanned file and line" ;;
  *) echo "FAIL finding does not name $tmp/key/exp.md:8"; fail=1 ;;
esac
expect "allow comment is ignored"   1 "$check" --denylist "$tmp/denylist.txt" "$tmp/allow"
expect "missing denylist blocks"    2 env -u AGENCY_DENYLIST "$check" "$tmp/clean"
expect "absent denylist file blocks" 2 "$check" --denylist "$tmp/nope.txt" "$tmp/clean"
expect "missing gitleaks blocks"    2 env GITLEAKS="$tmp/nope" "$check" --denylist "$tmp/denylist.txt" "$tmp/clean"

if [ "$fail" -ne 0 ]; then echo "selftest: FAILED"; exit 1; fi
echo "selftest: all checks behaved as expected"
