#!/bin/bash

# Shared setup helpers. Callers enable strict mode and define SCRIPT_DIR.

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

require_macos() {
    [[ $(uname -s) == Darwin ]] || fail "These setup scripts require macOS."
}

load_env() {
    [[ -f "$SCRIPT_DIR/.env" ]] || fail "Create .env from .env.sample before running setup."
    # This is a trusted, local shell configuration file; never print its values.
    # shellcheck disable=SC1091
    source "$SCRIPT_DIR/.env"
    local name
    for name in "$@"; do
        [[ -n ${!name:-} ]] || fail "Required setting $name is missing from .env."
    done
}

validate_macos_settings() {
    [[ $CODE_DIRECTORY == /* ]] || fail "CODE_DIRECTORY must be an absolute path."
    [[ $MACHINE_NAME =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]] ||
        fail "MACHINE_NAME must be a hostname of 1–63 letters, digits, or hyphens."
    if [[ ! $DOCK_SIZE =~ ^[1-9][0-9]{0,2}$ ]] || (( DOCK_SIZE > 128 )); then
        fail "DOCK_SIZE must be an integer between 1 and 128."
    fi
}

backup_file() {
    local target=$1 backup
    if [[ -e $target || -L $target ]]; then
        backup=$(mktemp "${target}.backup.XXXXXX")
        cp -p "$target" "$backup"
        printf 'Backup saved: %s\n' "$backup"
    fi
}

# Update managed files only when their contents change, keeping a unique backup.
install_config() {
    local source_file=$1 target=$2
    [[ ! -L $target ]] || fail "Refusing to replace a symlink at $target."
    if [[ -f $target ]] && cmp -s "$source_file" "$target"; then
        return 0
    fi
    mkdir -p "$(dirname "$target")"
    backup_file "$target"
    cp "$source_file" "$target"
}

# Keep the user's entrypoint intact and append a loader once.
append_loader() {
    local target=$1 loader=$2
    mkdir -p "$(dirname "$target")"
    if [[ -f $target ]] && grep -Fxq -- "$loader" "$target"; then
        return 0
    fi
    backup_file "$target"
    printf '\n%s\n' "$loader" >> "$target"
}

init_brew() {
    local brew_env
    if ! command -v brew >/dev/null 2>&1; then
        if [[ -x /opt/homebrew/bin/brew ]]; then
            brew_env=$(/opt/homebrew/bin/brew shellenv)
            eval "$brew_env"
        elif [[ -x /usr/local/bin/brew ]]; then
            brew_env=$(/usr/local/bin/brew shellenv)
            eval "$brew_env"
        fi
    fi
    command -v brew >/dev/null 2>&1 || fail "Homebrew is unavailable. Run install-apps-macos.sh first."
    brew_env=$(brew shellenv)
    eval "$brew_env"
}

# Make Homebrew's JDK discoverable without replacing another Java installation.
register_jdk() {
    local jdk=$1 target=$2
    [[ -d $jdk ]] || fail "Homebrew's OpenJDK installation is missing."
    if [[ -e $target || -L $target ]]; then
        printf 'Keeping existing Java registration: %s\n' "$target"
        return 0
    fi
    sudo mkdir -p "$(dirname "$target")"
    sudo ln -s "$jdk" "$target"
}
