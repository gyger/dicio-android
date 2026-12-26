#!/bin/sh
# Set up a checkout for the StGit overlay workflow (see OVERLAY.md).
# Run from a clone of the fork made with `git clone -b overlay ...`.
# Safe to re-run; it only adds what is missing.
set -eu

UPSTREAM_URL=https://github.com/DicioTeam/dicio-android.git
cd "$(git rev-parse --show-toplevel)"

git remote get-url upstream >/dev/null 2>&1 || git remote add upstream "$UPSTREAM_URL"

# Ensure all origin branches are fetched (handles --single-branch clones).
heads_spec='+refs/heads/*:refs/remotes/origin/*'
git config --get-all remote.origin.fetch | grep -qxF "$heads_spec" ||
    git config --add remote.origin.fetch "$heads_spec"

# Mirror the fork's StGit stack refs into their own namespace. Never fetch
# them straight into refs/stacks/*: that would overwrite local stack state on
# every fetch. overlay-adopt.sh copies a stack over deliberately.
spec='+refs/stacks/*:refs/remote-stacks/origin/*'
git config --get-all remote.origin.fetch | grep -qxF "$spec" ||
    git config --add remote.origin.fetch "$spec"

git fetch origin
git fetch upstream

# main tracks the fork's main, which is only fast-forwarded to
# upstream/main (see OVERLAY.md) and never committed to.
if ! git rev-parse -q --verify refs/heads/main >/dev/null; then
    git branch --track main origin/main
else
    git branch --set-upstream-to=origin/main main >/dev/null
    if [ "$(git symbolic-ref -q --short HEAD)" != main ] &&
        git merge-base --is-ancestor main origin/main; then
        git branch -f main origin/main
    fi
fi

git config alias.overlay-adopt '!sh tools/overlay-adopt.sh'
git config alias.overlay-publish '!sh tools/overlay-publish.sh'

if ! git rev-parse -q --verify refs/stacks/overlay >/dev/null; then
    sh tools/overlay-adopt.sh overlay
fi
stg series --description
