#!/bin/bash

# Install the maintained shell configuration without clearing personal settings.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos
load_env CODE_DIRECTORY
[[ $CODE_DIRECTORY == /* ]] || fail "CODE_DIRECTORY must be an absolute path."

# Bash's escaped assignment is also valid Zsh, including spaces and shell syntax.
settings_file=$(mktemp)
trap 'rm -f "$settings_file"' EXIT
printf 'export CODE_DIRECTORY=%q\n' "$CODE_DIRECTORY" > "$settings_file"
install_config "$settings_file" "$HOME/.config/dotfiles/settings.zsh"
mkdir -p "${NVM_DIR:-$HOME/.nvm}"

ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH/custom}"

if [[ ! -d $ZSH ]]; then
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$ZSH"
fi
[[ -f "$ZSH/oh-my-zsh.sh" ]] || fail "The Oh My Zsh installation is incomplete."
mkdir -p "$ZSH_CUSTOM/themes" "$ZSH_CUSTOM/plugins"
if [[ ! -d "$ZSH_CUSTOM/themes/powerlevel10k" ]]; then
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$ZSH_CUSTOM/themes/powerlevel10k"
fi

# Completion is initialized by Oh My Zsh. Use one syntax highlighter.
PLUGINS=(
    zsh-users/zsh-autosuggestions
    zsh-users/zsh-completions
    zsh-users/zsh-history-substring-search
    zsh-users/zsh-syntax-highlighting
)
for plugin in "${PLUGINS[@]}"; do
    plugin_name=${plugin##*/}
    if [[ ! -d "$ZSH_CUSTOM/plugins/$plugin_name" ]]; then
        git clone --depth=1 "https://github.com/$plugin.git" "$ZSH_CUSTOM/plugins/$plugin_name"
    fi
done

install_config "$SCRIPT_DIR/.zsh" "$HOME/.config/dotfiles/zshrc.zsh"
# Keep $HOME literal so the installed loader resolves it in the user's shell.
# shellcheck disable=SC2016
append_loader "$HOME/.zshrc" 'source "$HOME/.config/dotfiles/zshrc.zsh"'
# Preserve an existing personal prompt, including configurations made by p10k configure.
if [[ ! -e "$HOME/.p10k.zsh" && ! -L "$HOME/.p10k.zsh" ]]; then
    install_config "$SCRIPT_DIR/.p10k.zsh" "$HOME/.p10k.zsh"
fi

GHOSTTY_CONFIG="$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
install_config "$SCRIPT_DIR/ghostty/config.ghostty" "$GHOSTTY_CONFIG"

install_config "$SCRIPT_DIR/.tmux.conf" "$HOME/.config/dotfiles/tmux.conf"
append_loader "$HOME/.tmux.conf" 'source-file ~/.config/dotfiles/tmux.conf'
if tmux info >/dev/null 2>&1; then
    tmux source-file "$HOME/.tmux.conf"
fi
printf 'Shell setup complete. Open a new terminal to load the configuration.\n'
