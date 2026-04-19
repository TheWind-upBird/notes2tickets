# Backend: ClickUp

For teams using ClickUp for task management. Integrates via ClickUp's REST API.

---

## Access method

### Option A: ClickUp CLI

If user has a ClickUp CLI, skill invokes it directly.

### Option B: ClickUp REST API (primary)

Uses `CLICKUP_API_TOKEN` from env var:

```bash
curl -H "Authorization: $CLICKUP_API_TOKEN" \
  -X POST "https://api.clickup.com/api/v2/list/<list_id>/task" \
  -H "Content-Type: application/json" \
  -d @payload.json
```

---

## ClickUp hierarchy primer

ClickUp's entity hierarchy:

```
Workspace → Space → Folder (optional) → List → Task → Subtask
```

Tasks belong to a List. The skill must know which List to create in.

---

## Required config

In `.notes2tickets/config.yaml`:

```yaml
clickup:
  team_id: "1234567"                 # workspace/team
  default_list_id: "234567890"       # target list for tasks
  list_aliases:
    backend: "list-id-backend"
    frontend: "list-id-frontend"
    bugs: "list-id-bugs-triage"
  status_from_kind:                   # optional: set initial status
    feature: "to do"
    bug: "backlog"
    research: "planning"
  priority_mapping:                   # ClickUp uses 1-4, 1 = urgent
    P0: 1
    P1: 2
    P2: 3
    P3: 4
  tag_from_kind:
    feature: "feature"
    bug: "bug"
    research: "spike"
```

---

## Workflow

### Step 1: Dedup

Query open tasks:

```bash
curl "https://api.clickup.com/api/v2/list/<list_id>/task?archived=false&include_closed=false"
```

Match proposed titles against existing.

### Step 2: Preview

```
📋 Will create 5 ClickUp tasks in list "Backend Backlog"

┌───┬──────────────────────────────┬──────────┬────────────┬──────┬──────┐
│ # │ Title                         │ Assignee │ Due        │ Tag  │ Prio │
├───┼──────────────────────────────┼──────────┼────────────┼──────┼──────┤
│ 1 │ Add rate limit to public API  │ @alice   │ 2026-04-25 │ feat │ 2    │
│ 2 │ Fix timezone bug in dashboard │ @bob     │ today      │ bug  │ 1    │
│ ... │                             │          │            │      │      │
└───┴──────────────────────────────┴──────────┴────────────┴──────┴──────┘

Dedup check: 1 possible duplicate flagged (similarity 68%)

Approve [A]/[S]/[X]
```

### Step 3: Create

Per ClickUp's task-create endpoint:

```json
{
  "name": "Add rate limit to public API",
  "description": "<markdown description>",
  "assignees": [12345],
  "tags": ["feature", "api"],
  "status": "to do",
  "priority": 2,
  "due_date": 1714003200000,
  "due_date_time": false
}
```

Note: `due_date` is Unix timestamp in **milliseconds**. The skill converts ISO dates.

### Step 4: Report

```
✅ Created 4 ClickUp tasks in list "Backend Backlog"

URLs:
  https://app.clickup.com/t/abc123
  https://app.clickup.com/t/abc124
  ...
```

---

## Field mapping

| Our field | ClickUp field |
|---|---|
| Title | `name` |
| Description | `description` (markdown) |
| Owner | `assignees` (array of user IDs) |
| Priority | `priority` (1–4; 1 = urgent) |
| Deadline | `due_date` (ms timestamp) |
| Kind | `tags` + `status` (via config) |
| Tags | `tags` (string array) |

---

## ClickUp-specific features

### Custom statuses per list

Unlike Linear or GitHub, ClickUp lets each list define its own status vocabulary. Config maps our kind → the list's status.

Skill fetches available statuses at config time:

```
GET /api/v2/list/<list_id>
→ response includes list's statuses
```

Caches in `.notes2tickets/config.yaml` so user doesn't have to look up manually.

### Time estimates

ClickUp tasks can have time estimates. The skill doesn't auto-set these (meeting notes rarely contain estimate-worthy data), but preserves if present in the parsed action.

### Multiple assignees

Unlike Linear / Jira (typically one assignee), ClickUp allows multiple. If a meeting says "Alice and Bob will pair on this," the skill can create one task with both assignees.

### Checklists vs subtasks

Within a task, ClickUp supports both checklists (simple todo items) and subtasks (full task objects). For action items with sub-actions, prefer subtasks for richer tracking.

---

## Owner resolution

```yaml
owners:
  alice:
    email: alice@company.com
    clickup_user_id: 12345           # ClickUp numeric user ID
```

If missing, look up via:

```
GET /api/v2/team/<team_id>/member
→ find user by email match
```

Cache result.

---

## Error handling

- **401 unauthorized:** token invalid or expired
- **Rate limit (100 req/min):** back off
- **Invalid list_id:** prompt for correct value
- **Status doesn't exist in list:** fall back to list's default `to do` status

---

## Example end-to-end

```
User: extract action items, create in ClickUp list 234567890

→ Skill parses notes
→ Fetches list metadata to know available statuses
→ Resolves owners to ClickUp user IDs
→ Queries list for existing incomplete tasks (dedup)
→ Shows preview
→ User approves
→ Skill creates tasks via ClickUp API
→ Reports URLs
```

---

## Related

- [backends/backend-selection.md](backend-selection.md) — when ClickUp is the right backend
- [backends/markdown.md](markdown.md) — dry-run format
- [workflows/dedup-check.md](../workflows/dedup-check.md) — ClickUp-aware dedup
