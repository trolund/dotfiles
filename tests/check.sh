#!/bin/bash

# Validation only: setup commands run against mocks and a temporary home.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
for script in "$SCRIPT_DIR"/*.sh "$SCRIPT_DIR"/hammerspoon/*.sh "$SCRIPT_DIR"/tests/*.sh; do
    bash -n "$script"
done
if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -x -P "$SCRIPT_DIR" "$SCRIPT_DIR"/*.sh "$SCRIPT_DIR"/hammerspoon/*.sh "$SCRIPT_DIR"/tests/*.sh
elif [[ ${REQUIRE_SHELLCHECK:-0} == 1 ]]; then
    printf 'ShellCheck is required for this validation run.\n' >&2
    exit 1
else
    printf 'ShellCheck unavailable; skipping shell lint (required in CI).\n' >&2
fi
zsh -n "$SCRIPT_DIR/.zsh"
zsh -n "$SCRIPT_DIR/.p10k.zsh"
ruby -c "$SCRIPT_DIR/Brewfile"
luac -p "$SCRIPT_DIR/hammerspoon/init.lua"
python3 -m unittest discover -s "$SCRIPT_DIR/tests" -v
