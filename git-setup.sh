#!/bin/bash

set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos
load_env GIT_USER_NAME GIT_USER_EMAIL

git config --global user.name "$GIT_USER_NAME"
git config --global user.email "$GIT_USER_EMAIL"

read -r -p "Do you want to set up an SSH key for GitHub? (y/n): " response
case "$response" in
    n|N|no|NO|No) printf 'Skipping SSH setup.\n'; exit 0 ;;
    y|Y|yes|YES|Yes) ;;
    *) fail "Invalid response. Enter y or n." ;;
esac

SSH_KEY="$HOME/.ssh/id_ed25519"
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if [[ ! -e $SSH_KEY && ! -L $SSH_KEY ]]; then
    [[ ! -e "$SSH_KEY.pub" && ! -L "$SSH_KEY.pub" ]] ||
        fail "A public key already exists without its private key. Restore the matching private key first."
    ssh-keygen -t ed25519 -C "$GIT_USER_EMAIL" -f "$SSH_KEY"
fi
[[ -f $SSH_KEY && -f "$SSH_KEY.pub" ]] || fail "The existing SSH key pair is incomplete."

# Existing hosts, identities, and Includes remain untouched. These settings apply
# only to github.com, with options also supplied directly when adding the key.
SSH_CONFIG="$HOME/.ssh/config"
if [[ ! -f $SSH_CONFIG ]] || ! grep -Eq '^[[:space:]]*Host[[:space:]].*github[.]com([[:space:]]|$)' "$SSH_CONFIG"; then
    backup_file "$SSH_CONFIG"
    printf '\nHost github.com\n    AddKeysToAgent yes\n    UseKeychain yes\n    IdentityFile ~/.ssh/id_ed25519\n' >> "$SSH_CONFIG"
fi
chmod 600 "$SSH_CONFIG"

# Scope a newly started agent to this setup process.
if [[ -z ${SSH_AUTH_SOCK:-} ]]; then
    agent_env=$(ssh-agent -s)
    eval "$agent_env" >/dev/null
    trap 'ssh-agent -k >/dev/null 2>&1 || true' EXIT
fi
/usr/bin/ssh-add --apple-use-keychain "$SSH_KEY"
pbcopy < "$SSH_KEY.pub"
printf 'Public key copied. Add it at https://github.com/settings/ssh/new if needed.\n'
