#!/usr/bin/env bash
set -euo pipefail

[[ -n ${HC_TERMINAL_ID:-} ]] || exit 0

space_id=$(hc get "$HC_TERMINAL_ID" | jq -r '.labels["herdr.space"] // empty')
[[ -n $space_id ]] || exit 0

herdr-app ls | jq -r --arg space "$space_id" --arg cwd "${PWD##*/}" '
  .spaces[]
  | select(.id == $space and (.name == (.folder | rtrimstr("/") | split("/") | last) or .name == $cwd))
  | "Use the user’s prompt to choose a one- or two-word lowercase kebab-case workspace label. Early in the turn, run `herdr-app do space.rename --id \(.id | @sh) --name <label>` with your chosen label. Skip the rename if the current name already matches, and keep the rename out of your reply."
'
