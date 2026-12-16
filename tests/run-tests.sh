#!/usr/bin/env bash
# Runs bin/model-env against a throwaway config and reports failures.
set -eu

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
CLI="$ROOT/bin/model-env"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

CONFIG="$WORK/models.yaml"
cat > "$CONFIG" <<'YAML'
defaults:
  MODEL_PROVIDER: local
profiles:
  small:
    MODEL_NAME: tiny-chat
    MODEL_CONTEXT: 4096
  large:
    MODEL_NAME: wide-chat
    MODEL_CONTEXT: 32768
    MODEL_NOTE: "quoted value" # trailing comment
YAML

failures=0

assert_eq() {
  label="$1"
  want="$2"
  got="$3"
  if [ "$want" = "$got" ]; then
    printf 'ok   %s\n' "$label"
  else
    printf 'FAIL %s\n  want: %s\n  got:  %s\n' "$label" "$want" "$got" >&2
    failures=$((failures + 1))
  fi
}

names="$("$CLI" -f "$CONFIG" list | tr -d ' *' | tr '\n' ' ')"
assert_eq "list profiles" "small large " "$names"

assert_eq "show small" "tiny-chat 4096" \
  "$("$CLI" -f "$CONFIG" show small | cut -d= -f2 | tr '\n' ' ' | sed 's/ $//')"

eval "$("$CLI" -f "$CONFIG" export large)"
assert_eq "export large" "wide-chat" "$MODEL_NAME"
assert_eq "export keeps context" "32768" "$MODEL_CONTEXT"
assert_eq "quoted value with comment" "quoted value" "$MODEL_NOTE"

assert_eq "run small" "tiny-chat 4096" \
  "$("$CLI" -f "$CONFIG" run small -- sh -c 'printf "%s %s" "$MODEL_NAME" "$MODEL_CONTEXT"')"

set +e
"$CLI" -f "$CONFIG" show missing >/dev/null 2>&1
status=$?
set -e
assert_eq "unknown profile exits 2" "2" "$status"

set +e
"$CLI" -f "$WORK/absent.yaml" list >/dev/null 2>&1
status=$?
set -e
assert_eq "missing config exits 2" "2" "$status"

if [ "$failures" -ne 0 ]; then
  printf '%d test(s) failed\n' "$failures" >&2
  exit 1
fi
printf 'all checks passed\n'
