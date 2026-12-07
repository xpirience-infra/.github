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
