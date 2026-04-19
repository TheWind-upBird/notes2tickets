# Backend: GitHub Issues

Create issues in a GitHub repo using the `gh` CLI. The OSS / small-team friendly backend.

---

## Access method

This backend uses the GitHub CLI (`gh`). User must have it installed and authenticated (`gh auth status` to check).

All commands the skill uses:

```bash
gh issue list --repo <owner/repo> --state open --limit 100 --json number,title,labels
gh issue create --repo <owner/repo> --title "..." --body "..." --label "bug,priority:high" --assignee "alice"
gh api /repos/<owner>/<repo>/issues -f title="..." -f body="..."    # fallback for complex creates
```

---

## Required config

In `.notes2tickets/config.yaml`:

```yaml
github:
  default_repo: "owner/repo"
  labels_from_kind:
    feature: "enhancement"          # GitHub default labels
    bug: "bug"
    research: "question"
    followup: "needs-triage"
  labels_from_priority:
    P0: "priority:critical"
    P1: "priority:high"
    P2: "priority:medium"
    P3: "priority:low"
    P4: "backlog"
  milestone_from_deadline: true     # auto-assign milestone if one matches
```

If `github` section is absent, the skill asks at runtime for `default_repo`.

---

## Workflow

### Step 1: Dedup check

```bash
gh issue list --repo <repo> --state open --limit 100 --json number,title,labels,assignees
```

Parse the JSON, fuzzy-match proposed titles against existing. Flag probable dupes (>70% token overlap).

### Step 2: Preview

Same preview format as other backends:

```
📋 Will create 5 GitHub issues in acme-co/backend:
  1. [feature/P1] Add rate limit to public API
     Labels: enhancement, priority:high
     Assignee: @alice
  2. [bug/P0] Fix timezone bug in weekly dashboard
     Labels: bug, priority:critical
     Assignee: @bob
     ⚠️ Possibly duplicate of #1234 "Dashboard timezone issues"
         (70% similarity). Review?
  ...

Approve [A]/[S]/[X]
```

### Step 3: Create

For each approved issue:

```bash
gh issue create \
  --repo acme-co/backend \
  --title "Add rate limit to public API" \
  --body "<markdown body>" \
  --label "enhancement,priority:high" \
  --assignee "alice"
```

Collect returned URLs.

### Step 4: Report

```
✅ Created 4 GitHub issues. 1 flagged as duplicate of #1234 (skipped).

Issues:
  #2001  https://github.com/acme-co/backend/issues/2001
  #2002  https://github.com/acme-co/backend/issues/2002
  #2003  https://github.com/acme-co/backend/issues/2003
  #2004  https://github.com/acme-co/backend/issues/2004

Decisions: decisions-2026-04-18.md (2 decisions — not created as issues)
```

---

## Field mapping

| Our field | GitHub Issues field |
|---|---|
| Title | Issue title |
| Kind | Label (from `labels_from_kind`) |
| Priority | Label (from `labels_from_priority`) |
| Owner | Assignee (GitHub username) |
| Deadline | Issue body + optional milestone match |
| Description | Issue body (markdown) |
| Tags | Additional labels |

### Milestone matching

GitHub milestones have due dates. If `milestone_from_deadline: true`:

- Query existing milestones: `gh api /repos/<repo>/milestones`
- If a milestone's due date >= ticket deadline, assign to the nearest one
- If no milestone matches, leave unassigned (don't auto-create milestones)

### Deadline in body

GitHub Issues doesn't have a first-class "due date" field, so the deadline goes in the body:

```markdown
## Add rate limit to public API

**Due:** 2026-04-25 (from meeting on 2026-04-18: "by next Friday")

**Context:** ...

**Acceptance criteria:**
- ...
```

---

## Owner → GitHub username resolution

`owners.yaml` should include GitHub username:

```yaml
owners:
  alice:
    email: alice@company.com
    github: alice-123
```

If `github` field is missing, skill asks user once per session. Can optionally use `gh api /users/<query>` to suggest candidates.

For external contributors or people without repo access, the skill warns:

```
⚠️ @alice-123 is not a collaborator on acme-co/backend. GitHub will 
   not assign to them. Add as collaborator or assign to a team member?
```

---

## Team mentions

GitHub supports team assignments (e.g., `@acme-co/ops-team`). If config maps role → team:

```yaml
github:
  role_to_team:
    ops: "acme-co/ops-team"
    qa: "acme-co/qa-team"
```

Role-based action items can then be assigned to a team. In issue body:

```
Assigned to team: @acme-co/ops-team
```

Note: GitHub Issues doesn't *assign* to teams technically (only individuals), but team mentions in the body trigger notifications.

---

## Error handling

- **`gh` not installed:** "GitHub CLI not found. Install: https://cli.github.com — or use markdown backend."
- **Not authenticated:** "`gh` not authenticated. Run `gh auth login`."
- **No permission:** "Your token can't create issues in `acme-co/backend`. Check repo permissions."
- **Rate limit:** "GitHub rate-limited. Waiting and retrying."
- **Label doesn't exist:** "Label `priority:high` doesn't exist in repo. Create it? [y/N]"

---

## Cross-repo action items

Sometimes one meeting produces tickets for multiple repos:

```
- alice: fix backend timezone issue         → acme-co/backend
- bob: update frontend to use new API       → acme-co/frontend
- carol: infra config for new service       → acme-co/infra
```

The skill detects this by context words in the action description ("backend", "frontend", "infra") and either:

1. Asks the user which repo for each (default)
2. Uses `repo_aliases` from config to auto-route:
   ```yaml
   github:
     repo_aliases:
       backend: "acme-co/backend"
       frontend: "acme-co/frontend"
       infra: "acme-co/infra"
   ```

---

## Example end-to-end

```
User: 把这个需求评审会的 action items 发到 acme-co/backend 的 GitHub Issues

→ Skill detects Chinese notes, parses
→ Extracts 4 action items, classifies, resolves owners
→ Queries GitHub for open issues (dedup)
→ Shows preview (in Chinese, since notes were Chinese)
→ User approves
→ Skill creates 4 issues via gh CLI
→ Reports URLs
```

---

## Related

- [backends/backend-selection.md](backend-selection.md) — when GitHub Issues is the right backend
- [backends/markdown.md](markdown.md) — dry-run format before creating
- [workflows/dedup-check.md](../workflows/dedup-check.md) — dedup logic
