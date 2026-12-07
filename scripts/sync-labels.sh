#!/usr/bin/env bash
# Creates or updates the area:* labels in every non-archived repo of xpirience-infra.
# Safe to run again: gh label create --force updates a label that exists.
# Touches only the labels listed below.
# Usage: scripts/sync-labels.sh [--dry-run]
set -euo pipefail

ORG="xpirience-infra"

# name|colour (hex, no #)|description
LABELS=(
  "area:api|1D76DB|Back end: API, jobs, database"
  "area:web|0E8A16|Front end of the main app"
  "area:portal|5319E7|Client portal"
  "area:infra|D93F0B|Deploy, CI, servers, config"
)

dry_run=false
case "${1:-}" in
  "") ;;
  --dry-run) dry_run=true ;;
  *) echo "usage: scripts/sync-labels.sh [--dry-run]" >&2; exit 2 ;;
esac
[ $# -le 1 ] || { echo "usage: scripts/sync-labels.sh [--dry-run]" >&2; exit 2; }

repos="$(gh repo list "$ORG" --limit 500 --json name,isArchived --jq '.[] | select(.isArchived | not) | .name')"
[ -n "$repos" ] || { echo "no repos found in $ORG" >&2; exit 1; }

while read -r repo; do
  for entry in "${LABELS[@]}"; do
    IFS='|' read -r name color description <<<"$entry"
    if $dry_run; then
      echo "would set $name in $ORG/$repo"
    else
      gh label create "$name" --color "$color" --description "$description" --force -R "$ORG/$repo" >/dev/null
      echo "set $name in $ORG/$repo"
    fi
  done
done <<<"$repos"
