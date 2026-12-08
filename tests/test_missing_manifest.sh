#!/usr/bin/env bash
# Guards the exit code used when a manifest is absent.
set -u

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/data"
printf 'alpha\n' > "$TMP/data/a.txt"

cat > "$TMP/datasets.toml" <<EOF
[dataset.local]
path = "$TMP/data"
checksum_manifest = "$TMP/absent.sha256"
EOF

if bash "$ROOT/bin/data-sync" --config "$TMP/datasets.toml" --check local 2>/dev/null; then
  printf 'expected a non-zero exit for a missing manifest\n' >&2
  exit 1
fi

printf 'missing manifest exit path covered\n'
