# Writing an issue

For people and agents working on `xpirience-infra` repos. The issue forms in this repo ask for the same sections. When you create an issue without a form (an agent, `gh issue create`, the API), follow this page so every issue on the "Roadmap xPirience" board has the same shape.

Headings stay in English, exactly as written below. The text under them can be French or English.

## Pick the type

| Type | Use it for |
|------|------------|
| Bug | Something that worked, or should work, does not. |
| Feature | A new behaviour or a change to one, small enough for one issue. |
| Epic | A big feature split into several issues, possibly in several repos. |
| Task | Work that is neither: chore, migration, setup, check. |
| Task, Decision body | A choice to make before anything is built: scope, approach, a question to the client. |

Put the issue in the repo where the change happens. When one idea needs changes in several repos, make an Epic (in the repo that holds most of the work) and one sub-issue per repo.

## Bodies

Copy the body for the type, fill every section, and replace the lines in angle brackets. Headings use `###`, the level the issue forms produce, so issues from people and agents look the same. A section with nothing to say gets `_No response_`, as a form writes for an empty field; never drop a heading. Optional sections: Context, Steps to reproduce, Expected, Proposed fix, Out of scope, Repos, Decision, Related.

Effort ("½ day", "3 to 5 days") goes in the board's Estimate field, not in the text.

## Bug body

```markdown
### Problem
<what goes wrong, for whom, how often>

### Context
<where this comes from: audit, review, client request, meeting; what was checked>

### Steps to reproduce
1. <step, or _No response_ when found by reading the code>

### Expected
<what should happen, or _No response_ when obvious>

### Actual
<what happens instead; error, log line or screenshot>

### Environment
<production, staging or local>, <URL, version or tenant>

### Proposed fix
<the fix you have in mind, files and lines; or _No response_>

### Acceptance criteria
- [ ] <one checkable line each>

### Related
- xpirience-infra/<repo>#<number>
```

## Feature body

```markdown
### Problem
<who needs this and why; what they do today without it>

### Context
<where this comes from: audit, review, client request, meeting; what was checked>

### Proposal
<what should change, as the user sees it>

### Acceptance criteria
- [ ] <one checkable line each>

### Out of scope
<what this issue does not cover>

### Related
- xpirience-infra/<repo>#<number>
```

## Epic body

```markdown
### Goal
<what the whole feature gives, and to whom>

### Context
<where this comes from: audit, review, client request, meeting; what was checked>

### Repos
- <repo>: <what changes there>

### Definition of done
- [ ] <when the epic can close, beyond its sub-issues being closed>
```

## Task body

```markdown
### Goal
<what to do and why>

### Context
<where this comes from: audit, review, client request, meeting; what was checked>

### Acceptance criteria
- [ ] <one checkable line each>

### Related
- xpirience-infra/<repo>#<number>
```

## Decision body

A choice to make before anything is built. Type: Task. Once decided, fill in `Decision` with the date, close the issue, and open the Bug, Feature or Task that follows, with this issue in its `Related`.

```markdown
### Question
<the question to answer, in one or two sentences>

### Context
<what exists today, where this comes from, what was checked>

### Options
1. <option: what it costs (days, risk) and what it gives>

### Decided by
<Tristan, Christophe or the client>

### Decision
_No response_

### Related
- xpirience-infra/<repo>#<number>
```

Acceptance criteria are the most important section: each line must be something a reviewer, or a test, can check as true or false.

## Create it

Write the body to a file, then:

```
gh issue create -R xpirience-infra/<repo> \
  --title "<short title, what changes>" \
  --body-file <file> \
  --type <Bug|Feature|Epic|Task> \
  --project "Roadmap xPirience" \
  --label area:<api|web|portal|infra>   # only if the repo has area labels
```

- `--project` needs a `gh` login with the `project` scope.
- Sub-issue of an epic: add `--parent <epic URL>`. The epic can be in another repo of the org. For an issue that exists: `gh issue edit <number> -R xpirience-infra/<repo> --parent <epic URL>`.
- Fix the type later: `gh issue edit <number> -R xpirience-infra/<repo> --type <type>`.

## Labels

- Repos with several parts have `area:*` labels for the part of the code (`area:api`, `area:web`, `area:portal`, `area:infra`), only the ones that exist there. See them with `gh label list -R xpirience-infra/<repo> --search area:`. Add one when the repo has them; more than one is fine when the issue really spans them. One-part repos have none: leave `--label` out.
- The type replaces the `bug` and `enhancement` labels: do not add them to new issues.
- Never add `kaizen`, `kaizen:small`, `kaizen:big` or `kaizen:rejected`: only the Kaizen agent sets them (a person may add `kaizen:rejected` to drop an idea).
- `e2e` is a pull request label that runs the end-to-end suites. Not for issues.

## On the board

- **Status**: new issues start in Backlog. Move to Ready once the acceptance criteria are agreed.
- **Priority**: Urgent (drop everything), High (this week), Medium (this month), Low (some day). Set it on the board.
- **Size**: XS to XL, set on the board.
- Links that are not parent and child go in `Related`, as `xpirience-infra/<repo>#<number>`.
