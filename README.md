# xpirience-infra/.github

Org-wide defaults for every repo of `xpirience-infra` that has no templates of its own.

- `.github/ISSUE_TEMPLATE/`: issue forms for Bug, Feature, Epic (big feature), Task and Decision. Each form sets the issue type and adds the issue to the "Roadmap xPirience" board.
- `docs/issues.md`: how to write the same issues from an agent or with `gh issue create`.
- `scripts/sync-labels.sh`: creates or updates the `area:*` labels of each repo, as listed in its `areas` custom property.
- `docs/setup.md`: the one-time org and board settings this model relies on.

Check the forms and the guide: `bash tests/test-forms.sh`. Check the label script: `bash tests/test-sync-labels.sh`.
