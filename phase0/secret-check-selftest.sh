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

# Shapes gitleaks' default allowlist or file sniffing would skip.
mkdir "$tmp/email" "$tmp/svg" "$tmp/magic" "$tmp/binary"
printf 'ping false.positive@example.com\n' > "$tmp/email/exp.md"
printf 'key %s\n' "$akid" > "$tmp/svg/diagram.svg"
printf '%%PDF-1.4\nkey %s\n' "$akid" > "$tmp/magic/exp.md"
printf '\037\213\010\000\000' > "$tmp/binary/exp.md.gz"

# gitleaks skips files whose bytes at fixed offsets look like a tar, DICOM
# or ISO image. Each sits next to a clean file, so the per-file canary,
# not an empty report, has to catch it.
for kind in tar dicom iso; do mkdir "$tmp/$kind"; cp "$tmp/clean/exp.md" "$tmp/$kind/ok.md"; done
pad() { awk -v n="$1" 'BEGIN { while (n >= 80) { printf "%079d\n", 0; n -= 80 } if (n > 0) { while (--n > 0) printf "y"; printf "\n" } }'; }
{ pad 256; printf 'ustar\nkey %s\n' "$akid"; } > "$tmp/tar/exp.md"
{ printf '%0127d' 0; printf 'DICM\nkey %s\n' "$akid"; } > "$tmp/dicom/exp.md"
{ pad 32768; printf 'CD001\nkey %s\n' "$akid"; } > "$tmp/iso/exp.md"

# A fake encrypted private key, whose blank line after its headers lets
# gitleaks split a large file there, losing the key.
d='-----'
pem() {
  printf '%sBEGIN RSA PRIVATE KEY%s\nProc-Type: 4,ENCRYPTED\nDEK-Info: AES-128-CBC,%s\n\n' "$d" "$d" "0A1B2C3D4E5F6071$(printf '8293A4B5C6D7E8F9')"
  awk 'BEGIN { a = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"; b = "abcdefghijklmnopqrstuvwxyz"
    for (i = 0; i < 384; i++) { printf "%s", (i % 3 ? substr(a, (i * 7) % 26 + 1, 1) : substr(b, (i * 5) % 26 + 1, 1)); if (i % 64 == 63) printf "\n" } }'
  printf '%sEND RSA PRIVATE KEY%s\n' "$d" "$d"
}
pem > "$tmp/pem.txt"
pem_bytes=$(wc -c < "$tmp/pem.txt" | tr -d ' ')
mkdir "$tmp/big" "$tmp/split" "$tmp/atcap"
pad 120000 > "$tmp/big/exp.md"
{ pad 99920; cat "$tmp/pem.txt"; pad $((101280 - 99920 - pem_bytes)); } > "$tmp/split/exp.md"

# A denylist saved with a byte-order mark still matches its first entry.
printf '\357\273\277Globex Industries\n' > "$tmp/bom.txt"

# A gitleaks stand-in that reports the pinned version but finds nothing.
# shellcheck disable=SC2016
printf '#!/bin/sh\n[ "$1" = version ] && echo 8.30.1\nexit 0\n' > "$tmp/fake-gitleaks"
chmod +x "$tmp/fake-gitleaks"

# A copy of the check whose patterns lost a rule: the canary must catch it.
mkdir "$tmp/broken"
cp "$check" "$tmp/broken/"
sed 's/^id = "agency-email"/id = "agency-mail"/' "$here/patterns.toml" > "$tmp/broken/patterns.toml"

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
expect "allowlisted email blocks"   1 "$check" --denylist "$tmp/denylist.txt" "$tmp/email"
expect "key in an .svg blocks"      1 "$check" --denylist "$tmp/denylist.txt" "$tmp/svg"
expect "PDF-looking text blocks"    1 "$check" --denylist "$tmp/denylist.txt" "$tmp/magic"
expect "tar-looking text blocks"    2 "$check" --denylist "$tmp/denylist.txt" "$tmp/tar"
expect "DICOM-looking text blocks"  2 "$check" --denylist "$tmp/denylist.txt" "$tmp/dicom"
expect "ISO-looking text blocks"    2 "$check" --denylist "$tmp/denylist.txt" "$tmp/iso"
expect "oversized file blocks"      2 "$check" --denylist "$tmp/denylist.txt" "$tmp/big"
expect "key split at a chunk blocks" 2 "$check" --denylist "$tmp/denylist.txt" "$tmp/split"
cap=$("$check" --denylist "$tmp/denylist.txt" "$tmp/big" 2>&1 | sed -n 's/.* is over \([0-9]*\) bytes.*/\1/p')
{ pad $((cap - pem_bytes)); cat "$tmp/pem.txt"; } > "$tmp/atcap/exp.md"
expect "key at the end of a file at the cap blocks" 1 "$check" --denylist "$tmp/denylist.txt" "$tmp/atcap"
expect "BOM denylist still matches" 1 "$check" --denylist "$tmp/bom.txt" "$tmp/deny"
expect "binary file blocks"         2 "$check" --denylist "$tmp/denylist.txt" "$tmp/binary"
expect "patterns override refused"  2 "$check" --patterns "$tmp/denylist.txt" --denylist "$tmp/denylist.txt" "$tmp/key"
expect "broken patterns block"      2 "$tmp/broken/secret-check.sh" --denylist "$tmp/denylist.txt" "$tmp/clean"
expect "fake gitleaks blocks"       2 env GITLEAKS="$tmp/fake-gitleaks" "$check" --denylist "$tmp/denylist.txt" "$tmp/key"
expect "missing denylist blocks"    2 env -u AGENCY_DENYLIST "$check" "$tmp/clean"
expect "absent denylist file blocks" 2 "$check" --denylist "$tmp/nope.txt" "$tmp/clean"
expect "missing gitleaks blocks"    2 env GITLEAKS="$tmp/nope" "$check" --denylist "$tmp/denylist.txt" "$tmp/clean"

if [ "$fail" -ne 0 ]; then echo "selftest: FAILED"; exit 1; fi
echo "selftest: all checks behaved as expected"
