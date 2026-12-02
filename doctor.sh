#!/bin/bash

# Diagnose only: no installs, sign-ins, containers, or configuration changes.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos

status=0
check() {
    local label=$1 remedy=$2
    shift 2
    if "$@" >/dev/null 2>&1; then
        printf 'OK: %s\n' "$label"
    else
        printf 'NEEDS ATTENTION: %s — %s\n' "$label" "$remedy"
        status=1
    fi
}

check 'Command Line Tools' 'Complete xcode-select --install.' xcrun --find clang
check 'Homebrew' 'Run install-apps-macos.sh.' brew --version
check 'Node.js' 'Run install-apps-macos.sh.' node --version
check 'Java' 'Rerun shell-setup.sh and open a new terminal.' java -version
check 'Docker engine' 'Open Docker Desktop and complete its first launch, or select your remote context.' docker info
check 'Docker Compose' 'Complete Docker Desktop setup.' docker compose version
check 'GitHub authentication' 'Run gh auth login.' gh auth status

brew_prefix=$(brew --prefix 2>/dev/null) || brew_prefix=
if [[ -n $brew_prefix ]]; then
    # Load nvm alone; avoid executing personal shell startup files during diagnosis.
    # Variables in the command string are expanded by the child Zsh.
    # shellcheck disable=SC2016
    check 'nvm' 'Rerun application and shell setup.' zsh -dfc \
        'export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"; source "$1/opt/nvm/nvm.sh" --no-use && nvm --version' -- "$brew_prefix"
else
    printf 'NEEDS ATTENTION: nvm — Homebrew is unavailable.\n'
    status=1
fi

sdks=$("$HOME/.dotnetup/dotnet/dotnet" --list-sdks 2>/dev/null) || sdks=
for channel in 8.0 9.0 10.0 11.0; do
    # $1 is an awk field, not a Bash positional argument.
    # shellcheck disable=SC2016
    check ".NET $channel SDK" 'Run dotnet-setup.sh.' \
        awk -v channel="$channel" 'index($1, channel ".") == 1 {found=1} END {exit !found}' <<< "$sdks"
done

check 'Managed shell configuration' 'Run shell-setup.sh.' zsh -n "$HOME/.config/dotfiles/zshrc.zsh"
# Resolve these variables in the child Zsh after it loads the saved setting.
# shellcheck disable=SC2016
check 'Code directory setting' 'Run settings-macos.sh and shell-setup.sh.' zsh -dfc \
    'source "$HOME/.config/dotfiles/settings.zsh" && [[ $CODE_DIRECTORY == /* && -d $CODE_DIRECTORY ]]'
for plugin in zsh-autosuggestions zsh-completions zsh-history-substring-search zsh-syntax-highlighting; do
    check "$plugin" 'Run shell-setup.sh.' test -d "${ZSH_CUSTOM:-${ZSH:-$HOME/.oh-my-zsh}/custom}/plugins/$plugin"
done
check 'Powerlevel10k' 'Run shell-setup.sh.' test -r \
    "${ZSH_CUSTOM:-${ZSH:-$HOME/.oh-my-zsh}/custom}/themes/powerlevel10k/powerlevel10k.zsh-theme"
printf 'Manual checks: VS Code Settings Sync, private NuGet feeds, and Hammerspoon permissions (see Manual-steps.md).\n'
exit "$status"
