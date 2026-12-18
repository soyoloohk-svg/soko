#!/bin/sh
# Post a comment on an issue or pull request, marked so the Studio channel workflow doesn't fire on it.
# Usage: sh tools/comment.sh <number> <file with the comment text>
set -eu
[ $# -eq 2 ] && [ -f "$2" ] || { echo "usage: comment.sh <number> <body file>" >&2; exit 2; }
case "$1" in *[!0-9]*|"") echo "comment: number must be digits" >&2; exit 2 ;; esac
REPO=$(git remote get-url origin | sed -E 's#\.git$##; s#.*[/:]([^/]+/[^/]+)$#\1#')
BODY=$(printf '%s\n\n<!-- goat-studio:claude -->' "$(cat "$2")")
gh api "repos/$REPO/issues/$1/comments" -f body="$BODY" --jq .html_url
