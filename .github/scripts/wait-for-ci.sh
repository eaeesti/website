#!/usr/bin/env bash
#
# Waits for CI (ci.yml) on this commit's push to main, and fails unless it
# passed: the image workflows tag an image "main", which the server deploys,
# only after this. Reads GITHUB_REPOSITORY and GITHUB_SHA, as Actions sets
# them, and GH_TOKEN, a token that may read Actions.
#
set -euo pipefail

: "${GITHUB_REPOSITORY:?}" "${GITHUB_SHA:?}" "${GH_TOKEN:?}"
commit="${GITHUB_SHA:0:7}"

# Every 20 seconds for half an hour; CI takes about three minutes.
for _ in $(seq 90); do
  result="$(gh run list --repo "$GITHUB_REPOSITORY" --workflow ci.yml \
    --commit "$GITHUB_SHA" --event push --limit 1 \
    --json status,conclusion --jq '.[0] | "\(.status) \(.conclusion)"')"
  case "$result" in
    "completed success")
      echo "CI passed for ${commit}."
      exit 0
      ;;
    completed*)
      echo "::error::CI didn't pass for ${commit} (${result#completed }), so it isn't deployed. Fix it, or re-run CI's failed jobs and then this run."
      exit 1
      ;;
    "")
      echo "No CI run for ${commit} yet." ;;
    *)
      echo "CI for ${commit}: ${result%% *}" ;;
  esac
  sleep 20
done

echo "::error::CI hadn't finished for ${commit} after half an hour, so it isn't deployed."
exit 1
