#!/usr/bin/env bash
# Regression tests for data-sync. Run: bash tests/run-tests.sh
set -u

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0

record() {
  local label="$1" rc="$2"
  if [ "$rc" -eq 0 ]; then
    PASS=$((PASS + 1))
    printf 'ok   %s\n' "$label"
  else
    FAIL=$((FAIL + 1))
    printf 'fail %s\n' "$label"
  fi
}

expect_eq() {
  local label="$1" want="$2" got="$3"
  if [ "$want" = "$got" ]; then
    record "$label" 0
  else
    record "$label" 1
    printf '     want: %s\n     got:  %s\n' "$want" "$got" >&2
  fi
}

test_config_defaults() {
  local got
  got="$( . "$ROOT/lib/config.sh"; config_load "$ROOT/config/datasets.toml" && config_get defaults verify "" )"
  expect_eq "defaults.verify" "sha256" "$got"
}

test_config_names() {
  local got want
  want="$(printf 'imagenet-mini\nopenweb-text')"
  got="$( . "$ROOT/lib/config.sh"; config_load "$ROOT/config/datasets.toml" && config_datasets )"
  expect_eq "dataset names" "$want" "$got"
}

test_manifest_roundtrip() {
  local dir="$TMP/roundtrip"
  mkdir -p "$dir/data"
  printf 'alpha\n' > "$dir/data/a.txt"
  printf 'beta\n' > "$dir/data/b.txt"
  ( . "$ROOT/lib/checksums.sh"; checksum_write_manifest "$dir/data" "$dir/manifest.sha256" sha256 >/dev/null ) || { record "manifest write" 1; return; }
  if ( . "$ROOT/lib/checksums.sh"; checksum_verify_manifest "$dir/data" "$dir/manifest.sha256" sha256 ); then
    record "manifest verify" 0
  else
    record "manifest verify" 1
  fi
}

test_manifest_detects_change() {
  local dir="$TMP/change"
  mkdir -p "$dir/data"
  printf 'alpha\n' > "$dir/data/a.txt"
  ( . "$ROOT/lib/checksums.sh"; checksum_write_manifest "$dir/data" "$dir/manifest.sha256" sha256 >/dev/null ) || { record "change setup" 1; return; }
  printf 'tampered\n' >> "$dir/data/a.txt"
  if ( . "$ROOT/lib/checksums.sh"; checksum_verify_manifest "$dir/data" "$dir/manifest.sha256" sha256 >/dev/null 2>&1 ); then
    record "detect tampered file" 1
  else
    record "detect tampered file" 0
  fi
}

test_cli_list() {
  local got want
  want="$(printf 'imagenet-mini\nopenweb-text')"
  got="$(bash "$ROOT/bin/data-sync" --config "$ROOT/config/datasets.toml" --list)"
  expect_eq "cli --list" "$want" "$got"
}

test_cli_version() {
  local got
  got="$(bash "$ROOT/bin/data-sync" --version)"
  case "$got" in
    data-sync\ *) record "cli --version" 0 ;;
    *) record "cli --version" 1 ;;
  esac
}

test_cli_check() {
  local dir="$TMP/cli" cfg
  mkdir -p "$dir/data"
  printf 'alpha\n' > "$dir/data/a.txt"
  ( . "$ROOT/lib/checksums.sh"; checksum_write_manifest "$dir/data" "$dir/manifest.sha256" sha256 >/dev/null ) || { record "cli --check setup" 1; return; }
  cfg="$dir/datasets.toml"
  cat > "$cfg" <<EOF
[dataset.local]
path = "$dir/data"
checksum_manifest = "$dir/manifest.sha256"
verify = "sha256"
EOF
  if bash "$ROOT/bin/data-sync" --config "$cfg" --check local 2>/dev/null; then
    record "cli --check match" 0
  else
    record "cli --check match" 1
  fi
}

test_config_defaults
test_config_names
test_manifest_roundtrip
test_manifest_detects_change
test_cli_list
test_cli_version
test_cli_check

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
