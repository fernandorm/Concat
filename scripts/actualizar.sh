#!/bin/bash
# Bring in jub0t's latest, replay my changes (branch mis-cambios) on top,
# push them to my fork, then rebuild, sign and install Concat.app.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=/Users/fher/Projects/MyConcat/Concat.app
IDENTITY="Developer ID Application: Trinity Commerce LLC (KQMP2NUSS7)"
export PATH="/opt/homebrew/opt/rustup/bin:$PATH"

if pgrep -x concat >/dev/null; then
    echo "Concat is open; close it first so nothing unsaved is lost." >&2
    exit 1
fi
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "There are uncommitted changes; commit them first." >&2
    exit 1
fi

git checkout -q mis-cambios
git fetch -q origin
new=$(git rev-list --count mis-cambios..origin/main)
echo "$new new commit(s) from jub0t/concat"
if [ "$new" -gt 0 ]; then
    git log --oneline mis-cambios..origin/main
    if ! git rebase origin/main; then
        echo "Conflict: fix the marked files, git add them, git rebase --continue, then run this again." >&2
        exit 1
    fi
    git push -q --force-with-lease fork mis-cambios
fi

(cd src && CARGO_PROFILE_APP_BUILD_OVERRIDE_STRIP=false cargo build --profile app -p concat)

cp src/target/app/concat "$APP/Contents/MacOS/concat"
# Homebrew's FFmpeg isn't signed by this team, hence the entitlement
# that lets the hardened runtime load it.
codesign --force --timestamp --options runtime \
    --entitlements scripts/concat.entitlements -s "$IDENTITY" "$APP"
codesign --verify --strict "$APP"
echo "Concat.app updated and signed."
