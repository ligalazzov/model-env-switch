# model-env-switch

Model environment variables drift between projects: one shell still points at
a notebook server, another holds a stale endpoint. model-env-switch keeps those
values in one YAML file and switches them per project through `bin/model-env`.

## Behaviour

- profiles are read from `config/models.yaml`, or from `--file` / `MODEL_ENV_CONFIG`
- `list` prints profile names and marks the active one with `*`
- `show` prints `KEY=VALUE` pairs; `export` prints eval-able `export` lines
- `run` applies a profile to one child command and leaves the shell untouched
- quoted values and trailing `# comments` are stripped before use
- only the top-level `profiles:` section is read; other sections are ignored

## Usage

    ./bin/model-env list
    ./bin/model-env show small
    eval "$(./bin/model-env export large)"
    ./bin/model-env run small -- python train.py

Options go before the command, so `-f` covers the whole call. `run` is the
safe default because nothing leaks back into the parent shell:

    $ ./bin/model-env run small -- sh -c 'echo "$MODEL_NAME $MODEL_CONTEXT"'
    tiny-chat 4096

## Config format

    defaults:
      MODEL_PROVIDER: local
    profiles:
      small:
        MODEL_NAME: tiny-chat
        MODEL_CONTEXT: 4096
        MODEL_NOTE: "quoted value" # trailing comment

Profiles are a flat key/value map with two spaces per level. Lists, anchors,
and nested maps below a profile are not supported.

## Caveats

- the parser is a deliberately small YAML subset, not a general parser
- commands that take their own flags need `--` after the profile name
- `hooks/activate.sh` only prints export lines; wiring it into a prompt is up
  to the caller

## Tests

    ./tests/run-tests.sh

The script builds a throwaway config in a temp directory and checks `list`,
`show`, `export`, `run`, and the exit code for an unknown profile.
