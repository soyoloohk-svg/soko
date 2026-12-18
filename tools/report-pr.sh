#!/bin/sh
# Deliver a finished video as a work-report pull request into the `renders` branch.
# Usage: sh tools/report-pr.sh <video.mp4> <job id> <issue number> <report.md>
# Prints two lines: the pull request link, then the video link.
set -eu
[ $# -eq 4 ] && [ -f "$1" ] && [ -f "$4" ] || { echo "usage: report-pr.sh <video.mp4> <job id> <issue number> <report.md>" >&2; exit 2; }
case "$2" in *[!A-Za-z0-9_-]*|"") echo "report-pr: job id may only use letters, digits, - and _" >&2; exit 2 ;; esac
case "$3" in *[!0-9]*|"") echo "report-pr: issue number must be digits" >&2; exit 2 ;; esac
ROOT=$(git rev-parse --show-toplevel)
REPO=$(git remote get-url origin | sed -E 's#\.git$##; s#.*[/:]([^/]+/[^/]+)$#\1#')
NAME="$(date -u +%Y-%m-%d)-$2.mp4"
BRANCH="claude/studio-$2"
WT=$(mktemp -d)/report
cd "$ROOT"
# `renders` must exist on GitHub as the pull request's base; make it once if it doesn't.
if git fetch -q origin renders 2>/dev/null; then
  git worktree add -q -B "$BRANCH" "$WT" origin/renders
else
  BASE=$(mktemp -d)/base
  git worktree add -q --orphan -b renders "$BASE"
  git -C "$BASE" commit -q --allow-empty -m "Start renders branch"
  git -C "$BASE" push -q origin renders
  git worktree add -q -B "$BRANCH" "$WT" renders
  git worktree remove --force "$BASE"
fi
mkdir -p "$WT/renders"
cp "$1" "$WT/renders/$NAME"
git -C "$WT" add "renders/$NAME"
git -C "$WT" commit -q -m "Render $NAME (#$3)"
git -C "$WT" push -q -u origin "$BRANCH"
git worktree remove --force "$WT"
BODY=$(printf '%s\n\nFor #%s\n\n<!-- goat-studio:claude -->' "$(cat "$4")" "$3")
gh api "repos/$REPO/pulls" -f title="Studio: $2" -f head="$BRANCH" -f base=renders -f body="$BODY" --jq .html_url
echo "https://github.com/$REPO/blob/$BRANCH/renders/$NAME"
