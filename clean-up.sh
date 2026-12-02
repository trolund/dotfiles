#!/bin/bash

# Preview package cleanup by default. Personal folders are never removed.
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=utils.sh
source "$SCRIPT_DIR/utils.sh"
require_macos

case "${1:---dry-run}" in
    --dry-run) apply=false ;;
    --apply) apply=true ;;
    --help)
        printf 'Usage: bash clean-up.sh [--dry-run|--apply]\nOnly cleans Homebrew packages and its download cache. --apply requires confirmation.\n'
        exit 0 ;;
    *) fail "Unknown option. Use --dry-run or --apply." ;;
esac
[[ $# -le 1 ]] || fail "Provide only one cleanup option."
init_brew
brew cleanup --dry-run
if [[ $apply == true ]]; then
    read -r -p "Type CLEAN to apply the Homebrew cleanup shown above: " response
    [[ $response == CLEAN ]] || fail "Cleanup canceled."
    brew cleanup
fi
