#!/usr/bin/env bash
# Shared helpers for the model-env switcher; sourced by bin/model-env.

ME_DEFAULT_CONFIG="${MODEL_ENV_CONFIG:-$HOME/.config/model-env/models.yaml}"

me_warn() {
  printf 'model-env: %s\n' "$*" >&2
}

me_die() {
  me_warn "$*"
  exit 2
}

me_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

me_strip_value() {
  local value
  value="$(me_trim "$1")"
  value="$(me_trim "${value%%[[:space:]]#*}")"
  case "$value" in
    \"*\")
      value="${value#\"}"
      value="${value%\"}"
      ;;
    \'*\')
      value="${value#\'}"
      value="${value%\'}"
      ;;
  esac
  printf '%s' "$value"
}

me_shquote() {
  local value="$1"
  value="${value//\'/\'\\\'\'}"
  printf "'%s'" "$value"
}

me_config_path() {
  local override="${1:-}"
  if [ -n "$override" ]; then
    printf '%s' "$override"
  else
    printf '%s' "$ME_DEFAULT_CONFIG"
  fi
}

me_profiles() {
  local file="$1" line section="" name
  [ -r "$file" ] || me_die "cannot read config: $file"
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      ''|'#'*) continue ;;
    esac
    case "$line" in
      ' '*) ;;
      *)
        section="$(me_trim "${line%%:*}")"
        continue
        ;;
    esac
    [ "$section" = "profiles" ] || continue
    case "$line" in
      '    '*) continue ;;
      '  '*)
        name="$(me_trim "${line%%:*}")"
        if [ -n "$name" ]; then
          printf '%s\n' "$name"
        fi
        ;;
    esac
  done < "$file"
}

me_profile_vars() {
  local file="$1" want="$2" line section="" profile="" key value
  [ -r "$file" ] || me_die "cannot read config: $file"
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      ''|'#'*) continue ;;
    esac
    case "$line" in
      ' '*) ;;
      *)
        section="$(me_trim "${line%%:*}")"
        continue
        ;;
    esac
    [ "$section" = "profiles" ] || continue
    case "$line" in
      '    '*)
        if [ "$profile" = "$want" ]; then
          key="$(me_trim "${line%%:*}")"
          value="$(me_strip_value "${line#*:}")"
          if [ -n "$key" ]; then
            printf '%s=%s\n' "$key" "$value"
          fi
        fi
        ;;
      '  '*)
        profile="$(me_trim "${line%%:*}")"
        ;;
    esac
  done < "$file"
}

me_require_profile() {
  local file="$1" want="$2" name found=""
  while IFS= read -r name; do
    if [ "$name" = "$want" ]; then
      found="1"
    fi
  done <<EOF
$(me_profiles "$file")
EOF
  if [ -z "$found" ]; then
    me_die "unknown profile: $want"
  fi
}

me_apply() {
  local file="$1" profile="$2"
  shift 2
  local pairs pair key value
  me_require_profile "$file" "$profile"
  pairs="$(me_profile_vars "$file" "$profile")"
  while IFS= read -r pair; do
    if [ -z "$pair" ]; then
      continue
    fi
    key="${pair%%=*}"
    value="${pair#*=}"
    export "$key=$value"
  done <<EOF
$pairs
EOF
  export MODEL_ENV_PROFILE="$profile"
  export MODEL_ENV_CONFIG="$file"
  "$@"
}
