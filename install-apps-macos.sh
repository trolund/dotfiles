#!/bin/bash

set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos

read -r -p "Do you want to update macOS? (y/n): " response
case "$response" in
    y|Y|yes|YES|Yes) sudo softwareupdate -i -a ;;
    n|N|no|NO|No) printf 'Skipping macOS updates.\n' ;;
    *) fail "Invalid response. Enter y or n." ;;
esac

# xcode-select --install starts a GUI installer; do not continue until tools work.
if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find clang >/dev/null 2>&1; then
    xcode-select --install
    read -r -p "Complete the Command Line Tools installer, then press Enter to continue. "
    if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find clang >/dev/null 2>&1; then
        fail "Command Line Tools are not ready. Complete their installation and rerun setup."
    fi
fi

# Check actual translation support, independently of Command Line Tools.
if [[ $(uname -m) == arm64 ]] && ! arch -x86_64 /usr/bin/true >/dev/null 2>&1; then
    sudo softwareupdate --install-rosetta --agree-to-license
    arch -x86_64 /usr/bin/true >/dev/null 2>&1 || fail "Rosetta is not ready."
fi

# Existing Homebrew may simply be missing from this shell's PATH.
if ! command -v brew >/dev/null 2>&1 && [[ ! -x /opt/homebrew/bin/brew && ! -x /usr/local/bin/brew ]]; then
    installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
    /bin/bash -c "$installer"
fi
init_brew
brew update
brew bundle --file="$SCRIPT_DIR/Brewfile"

brew_prefix=$(brew --prefix)
register_jdk "$brew_prefix/opt/openjdk/libexec/openjdk.jdk" \
    /Library/Java/JavaVirtualMachines/openjdk.jdk

# Enable package-manager protection after Homebrew installs Safe Chain.
safe-chain setup

# Install the SDKs before using dotnet, and use that same installation for tools.
bash "$SCRIPT_DIR/dotnet-setup.sh"
export DOTNET_ROOT="$HOME/.dotnetup/dotnet"
export PATH="$DOTNET_ROOT:$HOME/.dotnetup:$PATH"

# Listing first avoids failing on tools installed by a previous setup run.
printf 'Installing missing .NET tools...\n'
installed_tools=$(dotnet tool list --global)
# format and watch ship with the SDK. Archived try-convert/NuKeeper are optional legacy tools.
DOTNET_TOOLS=(
    dotnet-ef dotnet-outdated-tool dotnet-script
    coverlet.console Microsoft.dotnet-httprepl csharpier
    dotnet-dump dotnet-serve dotnet-counters dotnet-trace
)
for package in "${DOTNET_TOOLS[@]}"; do
    # The legacy package exposes the same command; keep it until manually migrated.
    lookup=$package
    if [[ $package == dotnet-outdated-tool ]] && awk 'tolower($1) == "dotnet-outdated" {found=1} END {exit !found}' <<< "$installed_tools"; then
        lookup=dotnet-outdated
    fi
    if ! awk -v package="$lookup" 'tolower($1) == tolower(package) {found=1} END {exit !found}' <<< "$installed_tools"; then
        dotnet tool install "$package" --global --allow-roll-forward
    fi
done

TPM_DIR="$HOME/.tmux/plugins/tpm"
if [[ ! -d $TPM_DIR ]]; then
    mkdir -p "$(dirname "$TPM_DIR")"
    git clone --depth=1 https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi
printf 'Application installation complete.\n'
