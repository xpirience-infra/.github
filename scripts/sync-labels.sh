#!/usr/bin/env bash
# Creates or updates the area:* labels of each repo of xpirience-infra, as listed in the
# repo's "areas" custom property (org settings > Custom properties). A repo with no areas,
# or an archived repo, is left alone. Never deletes a label; touches only area:* labels.
# Safe to run again: gh label create --force updates a label that exists.
# Usage: scripts/sync-labels.sh [--dry-run]
set -euo pipefail

ORG="xpirience-infra"
usage() { echo "usage: scripts/sync-labels.sh [--dry-run]" >&2; exit 2; }

# area|colour (hex, no #)|description
AREAS=(
  "api|1D76DB|Back end: API, jobs, database"
  "web|0E8A16|Front end of the main app"
  "portal|5319E7|Client portal"
  "infra|D93F0B|Deploy, CI, servers, config"
)

dry_run=false
[ $# -le 1 ] || usage
case "${1:-}" in
  "") ;;
  --dry-run) dry_run=true ;;
  *) usage ;;
esac

known="$(printf '%s\n' "${AREAS[@]}" | cut -d'|' -f1)"

# One "<repo> <area>" line per label to set, for non-archived repos only.
active="$(gh repo list "$ORG" --limit 500 --json name,isArchived | jq -r '.[] | select(.isArchived | not) | .name')"
plan="$(gh api "orgs/$ORG/properties/values" --paginate \
  | jq -r --arg active "$active" '
      ($active | split("\n")) as $keep
      | .[] | select(.repository_name as $r | $keep | index($r))
      | .repository_name as $r
      | (.properties[] | select(.property_name == "areas") | .value // [] | if type == "array" then .[] else . end)
      | "\($r) \(.)"')"

# Check every area before touching anything.
bad="$(printf '%s\n' "$plan" | awk 'NF' | while read -r repo area; do
  grep -qx -- "$area" <<<"$known" || echo "$repo: unknown area '$area'"
done)"
if [ -n "$bad" ]; then
  echo "$bad" >&2
  echo "known areas: $(echo $known)" >&2
  exit 1
fi

[ -n "$plan" ] || { echo "no repo has areas set; nothing to do"; exit 0; }

failed=0
while read -r repo area; do
  [ -n "$repo" ] || continue
  IFS='|' read -r _ color description <<<"$(printf '%s\n' "${AREAS[@]}" | grep "^$area|")"
  if $dry_run; then
    echo "would set area:$area in $ORG/$repo"
  elif gh label create "area:$area" --color "$color" --description "$description" --force -R "$ORG/$repo" </dev/null >/dev/null; then
    echo "set area:$area in $ORG/$repo"
  else
    echo "FAILED area:$area in $ORG/$repo" >&2
    failed=1
  fi
done <<<"$plan"
exit "$failed"
