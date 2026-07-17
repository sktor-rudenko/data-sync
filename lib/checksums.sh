#!/usr/bin/env bash
# Manifest generation and verification for dataset trees.

checksum_tool() {
  case "${1:-sha256}" in
    sha512) printf 'sha512sum' ;;
    sha256|*) printf 'sha256sum' ;;
  esac
}

checksum_write_manifest() {
  local root="$1" manifest="$2" algo="${3:-sha256}" tool
  tool="$(checksum_tool "$algo")"
  if [ ! -d "$root" ]; then
    printf 'checksum: no directory %s\n' "$root" >&2
    return 1
  fi
  mkdir -p "$(dirname -- "$manifest")" || return 1
  ( cd "$root" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r "$tool" ) > "$manifest" || return 1
  printf '%s\n' "$manifest"
}

checksum_verify_manifest() {
  local root="$1" manifest="$2" algo="${3:-sha256}" tool
  tool="$(checksum_tool "$algo")"
  if [ ! -r "$manifest" ]; then
    printf 'checksum: cannot read %s\n' "$manifest" >&2
    return 2
  fi
  if [ ! -d "$root" ]; then
    printf 'checksum: no directory %s\n' "$root" >&2
    return 2
  fi
  ( cd "$root" && "$tool" --check --quiet "$manifest" ) || return 3
  return 0
}

checksum_list_changed() {
  local root="$1" manifest="$2" algo="${3:-sha256}" tool
  tool="$(checksum_tool "$algo")"
  ( cd "$root" && "$tool" --check "$manifest" 2>&1 | grep -v ': OK$' ) || true
}
