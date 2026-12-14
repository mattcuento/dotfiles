#!/usr/bin/env bash
# Review the current branch (trunk -> tip) in tuicr, then hand the exported
# review to the agent pane. Launched by the tuicr_review action in
# tuicr-review.lua; usage: tuicr-review.sh [AGENT_BLOCK_ID]
#
#   jj repo:  -r 'trunk()..@'            (@ includes uncommitted work)
#   git repo: -r '<merge-base>..HEAD' -w (plus uncommitted work)
#
# Env knobs:
#   TUICR_REVIEW_SUBMIT=0   paste the review into the agent but don't press Enter
#   TUICR_REVIEW_REVSET=... override the revset entirely
set -uo pipefail

agent="${1:-}"
submit="${TUICR_REVIEW_SUBMIT:-1}"

die() { printf '\033[0;31m[tuicr-review]\033[0m %s\n(press Enter to close)' "$*"; read -r; exit 1; }

args=()
if [[ -n "${TUICR_REVIEW_REVSET:-}" ]]; then
  args=(-r "$TUICR_REVIEW_REVSET")
elif jj root --ignore-working-copy >/dev/null 2>&1; then
  args=(-r 'trunk()..@')
elif git rev-parse --git-dir >/dev/null 2>&1; then
  base=""
  for ref in origin/HEAD origin/main origin/master main master; do
    base=$(git merge-base HEAD "$ref" 2>/dev/null) && break
    base=""
  done
  if [[ -n "$base" && "$base" != "$(git rev-parse HEAD)" ]]; then
    args=(-r "$base..HEAD" -w)
  else
    args=(-w) # on trunk itself: just uncommitted changes
  fi
else
  die "not a git or jj repository: $PWD"
fi

out=$(mktemp "${TMPDIR:-/tmp}/tuicr-review.XXXXXX")
trap 'rm -f "$out"' EXIT

# With --stdout tuicr draws on the tty and writes the export (:export / :wq) to stdout.
tuicr "${args[@]}" --stdout >"$out"
rc=$?
[[ $rc -ne 0 ]] && die "tuicr exited with status $rc"

[[ -s "$out" ]] || exit 0 # closed without comments: nothing to send

if [[ -z "$agent" ]]; then
  cat "$out"; printf '\n(no agent pane given; press Enter to close)'; read -r; exit 0
fi

# Bracketed paste so the multi-line review lands as one prompt instead of
# submitting at the first newline.
{ printf '\033[200~'; cat "$out"; printf '\033[201~'; } | rex send -b "$agent" ||
  die "could not send the review to $agent"
if [[ "$submit" == 1 ]]; then
  sleep 0.2
  rex send-key -b "$agent" enter
fi
