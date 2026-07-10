#!/usr/bin/env bash
# Flat TOML reader for data-sync configuration files.
# Recognises [table] headers, quoted or bare values, and # comments.

declare -gA CFG_VALUE=()

config_trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  printf '%s' "${s%"${s##*[![:space:]]}"}"
}

config_load() {
  local file="$1" line key value table="" lineno=0
  if [ ! -r "$file" ]; then
    printf 'config: cannot read %s\n' "$file" >&2
    return 1
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    lineno=$((lineno + 1))
    line="${line%%#*}"
    line="$(config_trim "$line")"
    [ -z "$line" ] && continue
    case "$line" in
      \[*\])
        table="$(config_trim "${line:1:${#line}-2}")"
        ;;
      *=*)
        key="$(config_trim "${line%%=*}")"
        value="$(config_trim "${line#*=}")"
        value="${value#\"}"
        value="${value%\"}"
        CFG_VALUE["$table.$key"]="$value"
        ;;
      *)
        printf 'config: %s:%d: unsupported syntax\n' "$file" "$lineno" >&2
        return 1
        ;;
    esac
  done < "$file"
  return 0
}

config_get() {
  local slot="$1.$2" fallback="$3"
  if [ -n "${CFG_VALUE[$slot]+set}" ]; then
    printf '%s' "${CFG_VALUE[$slot]}"
  else
    printf '%s' "$fallback"
  fi
}

config_datasets() {
  local slot name
  local -A seen=()
  for slot in "${!CFG_VALUE[@]}"; do
    case "$slot" in
      dataset.*.*)
        name="${slot#dataset.}"
        seen["${name%%.*}"]=1
        ;;
    esac
  done
  if [ "${#seen[@]}" -eq 0 ]; then
    return 0
  fi
  printf '%s\n' "${!seen[@]}" | LC_ALL=C sort
}
