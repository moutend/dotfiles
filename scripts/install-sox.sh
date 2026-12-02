#!/usr/bin/env bash

set -euo pipefail

# Use the curl already installed on pro2021.local. Monterey's system curl
# cannot validate the certificate chain served by the Opus source host.
export HOMEBREW_FORCE_BREWED_CURL=1
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_UPGRADE=1
export HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 HOMEBREW_NO_INSTALL_CLEANUP=1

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

installed=$("$brew" list --formula --full-name)
if grep -Fxq sox <<< "$installed"; then
    sox_prefix=$("$brew" --prefix sox)
    "$sox_prefix/bin/sox" --version
    exit
fi

if [[ ! -x /opt/homebrew/opt/curl/bin/curl ]]; then
    printf 'Homebrew curl is required at /opt/homebrew/opt/curl/bin/curl.\n' >&2
    exit 1
fi
if ! grep -Fxq opus <<< "$installed"; then
    "$brew" fetch --build-from-source opus
fi

# Save candidates before brew starts so a partial install can be undone.
# Keep candidates from a prior attempt so the original baseline survives retries.
previous=
if [[ -f "$state" ]]; then
    previous=$(cat "$state")
fi
deps=$("$brew" deps --topological --include-build --full-name sox)
order=$(printf '%s\n' "$deps" | tail -r)
{
    printf '%s\n' sox
    printf '%s\n' "$order"
    printf '%s\n' "$previous"
} | awk 'NF && !seen[$0]++' | while IFS= read -r formula; do
    if grep -Fxq -- "$formula" <<< "$previous" ||
        ! grep -Fxq -- "$formula" <<< "$installed"; then
        printf '%s\n' "$formula"
    fi
done > "$lock/formulae"
mv "$lock/formulae" "$state"

status=0
"$brew" install --formula --no-ask sox || status=$?
if installed=$("$brew" list --formula --full-name); then
    # Keep only formulae that the attempt actually left installed.
    while IFS= read -r formula; do
        if grep -Fxq -- "$formula" <<< "$installed"; then
            printf '%s\n' "$formula"
        fi
    done < "$state" > "$lock/formulae"
    mv "$lock/formulae" "$state"
fi
if (( status != 0 )); then
    exit "$status"
fi

sox_prefix=$("$brew" --prefix sox)
"$sox_prefix/bin/sox" --version
