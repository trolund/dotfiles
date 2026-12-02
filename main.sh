#!/bin/bash

# Script set up the macOS settings and install applications
# Author: Troels Lund

set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos
load_env GIT_USER_NAME GIT_USER_EMAIL MACHINE_NAME CODE_DIRECTORY DOCK_SIZE
validate_macos_settings

step="administrator authentication"
trap 'printf "Setup stopped during %s. Fix the error above and rerun setup.\n" "$step" >&2' ERR

echo "👨🏻‍🚀 Admin password required for some tasks doing the setup."

# Ask for the administrator password upfront
sudo -v

echo "🏃 Running macOS bootstrap script..."

echo "🚀 Setting up macOS..."

# Install applications
echo "📲 Installing applications..."
step="application installation"
bash "$SCRIPT_DIR/install-apps-macos.sh"
echo "📲 Applications installed."

# Set settings for macOS
echo "🛠 Setting up macOS settings..."
step="macOS settings"
bash "$SCRIPT_DIR/settings-macos.sh"
echo "🛠 macOS settings complete."

# Set up shell (zsh)
echo "🐚 Setting up shell (zsh)..."
step="shell configuration"
bash "$SCRIPT_DIR/shell-setup.sh"
echo "🐚 Shell setup complete."

# Set up Git
echo "🐙 Setting up Git..."
step="Git configuration"
bash "$SCRIPT_DIR/git-setup.sh"
echo "🐙 Git setup complete."

# Set up Hammerspoon
echo "🛠 Setting up Hammerspoon..."
step="Hammerspoon configuration"
bash "$SCRIPT_DIR/hammerspoon/hammerspoon.sh"
echo "🛠 Hammerspoon setup complete."

echo "✅ macOS setup complete."
