#!/bin/bash

set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos

SPOONS_DIR="$HOME/.hammerspoon/Spoons"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles/spoons"
mkdir -p "$SPOONS_DIR" "$CACHE_DIR"

install_spoon() {
    local repository=$1 name=$2
    local source_dir="$CACHE_DIR/$repository"
    local target="$SPOONS_DIR/$name.spoon"
    if [[ -e $target || -L $target ]]; then
        [[ -d $target ]] || fail "The existing $name Spoon is not a directory."
        printf 'Keeping existing %s Spoon.\n' "$name"
        return 0
    fi
    if [[ ! -d $source_dir ]]; then
        git clone --depth=1 "https://github.com/trolund/$repository.git" "$source_dir"
    fi
    [[ -f "$source_dir/$name.spoon/init.lua" ]] || fail "The $name Spoon download is incomplete."
    cp -R "$source_dir/$name.spoon" "$target"
}

install_spoon window-manager-spoon WindowManager
install_spoon llm-spoon AiHelper
install_config "$SCRIPT_DIR/hammerspoon/init.lua" "$HOME/.hammerspoon/dotfiles.lua"
append_loader "$HOME/.hammerspoon/init.lua" 'dofile(hs.configdir .. "/dotfiles.lua")'
printf 'Hammerspoon setup complete. Reload its configuration to apply changes.\n'
