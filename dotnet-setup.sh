#!/bin/bash

# Keep the requested SDK families together in a user-owned installation.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos

DOTNETUP_DIR="$HOME/.dotnetup"
export DOTNET_ROOT="$DOTNETUP_DIR/dotnet"
SDK_CHANNELS=(8.0 9.0 10.0 11.0)

if command -v dotnetup >/dev/null 2>&1; then
    dotnetup_bin=$(command -v dotnetup)
elif [[ -x "$DOTNETUP_DIR/dotnetup" ]]; then
    dotnetup_bin="$DOTNETUP_DIR/dotnetup"
else
    [[ ! -e "$DOTNETUP_DIR/dotnetup" && ! -L "$DOTNETUP_DIR/dotnetup" ]] ||
        fail "The existing dotnetup executable is not usable. Repair it before running setup."
    # Microsoft's bootstrap verifies the downloaded executable's SHA-512 checksum.
    installer=$(curl -fsSL https://aka.ms/dotnetup/get-dotnetup.sh)
    bash -c "$installer"
    dotnetup_bin="$DOTNETUP_DIR/dotnetup"
fi

# Explicit channels avoid following a future major through 'latest' or a nearby
# global.json. The separate root leaves system-installed SDKs untouched.
"$dotnetup_bin" sdk install "${SDK_CHANNELS[@]}" \
    --install-path "$DOTNET_ROOT" --interactive false --no-progress \
    --require-muxer-update

[[ -x "$DOTNET_ROOT/dotnet" ]] || fail "The managed dotnet executable is missing."
installed_sdks=$("$DOTNET_ROOT/dotnet" --list-sdks)
for channel in "${SDK_CHANNELS[@]}"; do
    if ! awk -v channel="$channel" 'index($1, channel ".") == 1 {found=1} END {exit !found}' <<< "$installed_sdks"; then
        fail "The managed installation is missing the .NET $channel SDK."
    fi
done
printf '.NET SDKs 8, 9, 10, and 11 are installed and tracked by dotnetup.\n'
