#!/usr/bin/env bash
# Example hook: print the export lines for a profile so a prompt wrapper can
# eval them when a project directory is entered.
set -eu

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
profile="${1:-${MODEL_ENV_PROFILE:-}}"

if [ -z "$profile" ]; then
  printf 'usage: %s <profile>\n' "${0##*/}" >&2
  exit 2
fi

printf 'export MODEL_ENV_PROFILE=%s\n' "$profile"
"$ROOT/bin/model-env" export "$profile"
