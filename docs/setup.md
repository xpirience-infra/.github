# One-time setup

Done on 2026-12-07 with a `gh` login that has the `admin:org` and `project` scopes.

## Issue types

The org had Task, Bug and Feature. Epic was added:

```
gh api -X POST orgs/xpirience-infra/issue-types \
  -f name=Epic -F is_enabled=true \
  -f description="Big feature split into sub-issues" -f color=purple
```

Check: `gh api orgs/xpirience-infra/issue-types --jq '.[].name'`.

## Priority

Priority on the board is an org issue field, not a board field, so the board API cannot change it. It already has four options, used as the priority scale:

| Option | Meaning |
|--------|---------|
| Urgent | Drop everything |
| High | This week |
| Medium | This month |
| Low | Some day |

Check: `gh api orgs/xpirience-infra/issue-fields --jq '.[]|select(.name=="Priority")|.options|map(.name)'`.

The org also has an Effort field (High, Medium, Low). The board uses its own Size field (XS to XL) instead.

## Areas per repo

Each repo lists its areas in the org custom property `areas` (multi select: `api`, `web`, `portal`, `infra`). Only repos with several parts have it; in a one-part repo (a landing page, an SDK) the repo is the area. The values live in org settings > Custom properties, visible to org members only, so this public repo names no repo.

Create the property once:

```
gh api -X PUT orgs/xpirience-infra/properties/schema/areas --input - <<'JSON'
{"value_type":"multi_select","required":false,"description":"Parts of the repo, for area:* labels","allowed_values":["api","web","portal","infra"]}
JSON
```

Set it on a repo in the repo's Settings > Custom properties, or:

```
gh api -X PATCH orgs/xpirience-infra/properties/values --input - <<'JSON'
{"repository_names":["<repo>"],"properties":[{"property_name":"areas","value":["api","web"]}]}
JSON
```

Then run `scripts/sync-labels.sh --dry-run`, check the list, and run it without `--dry-run`. Run it again after changing a repo's areas. Removing an area from the property does not delete the label: delete it by hand in the repo.
