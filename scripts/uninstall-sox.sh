#!/usr/bin/env bash

set -euo pipefail

export HOMEBREW_NO_AUTO_UPDATE=1
brew=/opt/homebrew/bin/brew
script_dir=$(cd "$(dirname "$0")" && pwd -P)
state="$script_dir/.sox-homebrew-formulae"
lock="$state.lock"

if ! mkdir "$lock"; then
    printf 'Could not lock the SoX install state: %s\n' "$lock" >&2
    exit 1
fi
trap 'rm -f "$lock/formulae"; rmdir "$lock"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if [[ ! -f "$state" ]]; then
    printf 'No SoX installation recorded by install-sox.sh.\n'
    exit 0
fi

installed=$("$brew" list --formula --full-name)
# The installer records SoX first, then its dependencies in reverse order.
# Let Homebrew refuse to remove any formula still used by another package.
: > "$lock/formulae"
while IFS= read -r formula; do
    if grep -Fxq -- "$formula" <<< "$installed" &&
        ! "$brew" uninstall --formula "$formula"; then
        printf '%s\n' "$formula" >> "$lock/formulae"
    fi
done < "$state"

if [[ -s "$lock/formulae" ]]; then
    mv "$lock/formulae" "$state"
    printf 'Some recorded formulae could not be removed. See %s.\n' "$state" >&2
    exit 1
fi
rm "$state"
printf 'Removed the Homebrew formulae recorded by install-sox.sh.\n'
