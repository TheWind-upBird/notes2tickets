# Backend: Asana

For teams using Asana for task management. Integrates via Asana's REST API.

---

## Access method

### Option A: Asana CLI (`asana-cli` or similar)

If the user has an Asana CLI installed, the skill invokes it:

```bash
asana task create --workspace <ws_gid> --project <project_gid> \
  --name "..." --notes "..." --assignee <user_gid>
asana task list --project <project_gid>
```

### Option B: Asana REST API direct

Using a Personal Access Token (`ASANA_ACCESS_TOKEN` env var):

```bash
curl -H "Authorization: Bearer $ASANA_ACCESS_TOKEN" \
  -X POST "https://app.asana.com/api/1.0/tasks" \
  -H "Content-Type: application/json" \
  -d @payload.json
```

---

## Required config

In `.notes2tickets/config.yaml`:

```yaml
asana:
  workspace_gid: "1234567890"     # required
  default_project_gid: "2345678901"
  project_aliases:
    backend: "project-gid-backend"
    frontend: "project-gid-frontend"
    infra: "project-gid-infra"
  section_from_kind:                # optional: route to sections within project
    feature: "section-gid-features"
    bug: "section-gid-bugs"
    research: "section-gid-research"
  tag_from_kind:                    # alternative: use tags instead of sections
    feature: "tag-gid-feature"
    bug: "tag-gid-bug"
```

**Asana's GID system:** Everything in Asana has a global ID (GID). Users, projects, workspaces, tasks, tags. Config stores these as strings. The skill can look up GIDs from human names at config time (first run) and cache.

---

## Workflow

### Step 1: Dedup

```bash
asana task list --project <project_gid> --completed_since=now  # only incomplete
```

Fetch task summaries (`name` field) and fuzzy-match proposed titles.

### Step 2: Preview

```
📋 Will create 5 Asana tasks in project "Engineering Backlog"

┌───┬──────────────────────────────┬─────────────┬────────────┬──────┬──────┐
│ # │ Title                         │ Assignee    │ Due        │ Kind │ Pri  │
├───┼──────────────────────────────┼─────────────┼────────────┼──────┼──────┤
│ 1 │ Add rate limit to public API  │ @alice      │ 2026-04-25 │ feat │ High │
│ 2 │ Fix timezone bug in dashboard │ @bob        │ today      │ bug  │ Urgent │
│ ... │                             │             │            │      │      │
└───┴──────────────────────────────┴─────────────┴────────────┴──────┴──────┘

Routing:
  All 5 → project "Engineering Backlog"
  Section by kind: Features → Feature section; Bugs → Bug section; etc.

Dedup check: clean

Approve [A]/[S]/[X]
```

### Step 3: Create

For each approved task, call Asana API:

```json
{
  "data": {
    "workspace": "1234567890",
    "projects": ["2345678901"],
    "memberships": [{"project": "...", "section": "..."}],
    "name": "Add rate limit to public API",
    "notes": "<markdown-flavored description>",
    "assignee": "user-gid-alice",
    "due_on": "2026-04-25",
    "tags": ["tag-gid-feature", "tag-gid-api"]
  }
}
```

---

## Field mapping

| Our field | Asana field |
|---|---|
| Title | `name` |
| Description | `notes` (supports basic formatting) |
| Owner | `assignee` (by GID) |
| Deadline | `due_on` (date) or `due_at` (datetime) |
| Kind | Section assignment (via `memberships`) or tag |
| Priority | Custom field (Asana's default doesn't have priority — teams add one) |
| Tags | Tag GIDs |

### Asana priority handling

Asana doesn't have a built-in Priority field. Teams typically create a Custom Field with options like "Urgent / High / Medium / Low / Backlog."

Config must specify the custom-field mapping:

```yaml
asana:
  custom_fields:
    priority_field_gid: "field-gid-priority"
    priority_mapping:
      P0: "option-gid-urgent"
      P1: "option-gid-high"
      P2: "option-gid-medium"
      P3: "option-gid-low"
      P4: "option-gid-backlog"
```

If the project doesn't have a priority custom field configured, the skill falls back to embedding priority in the task description:

```
Priority: P0 (Urgent)
```

---

## Owner → Asana user GID resolution

`owners.yaml` should include Asana GID:

```yaml
owners:
  alice:
    email: alice@company.com
    asana_gid: "1234567890123"
```

If `asana_gid` is missing, the skill looks up by email:

```
GET /api/1.0/users/me (for current user's workspace list)
GET /api/1.0/workspaces/<ws>/users?workspace=<ws>
  filter: email contains "alice@company.com"
```

Cache back to `owners.yaml` on success.

---

## Asana-specific features the skill uses

### Sections

If target project has sections (e.g., "Todo", "In Progress", "Done"), new tasks default to "Todo" or an explicitly-configured new-section.

```yaml
asana:
  default_section_gid_for_new: "section-gid-todo"
```

Without this, new tasks appear at top of the project (uncategorized).

### Dependencies

Asana supports task dependencies. If meeting notes explicitly say "X depends on Y," the skill can create both and set dependency via:

```
POST /api/1.0/tasks/<dependent_gid>/addDependencies
  {"dependencies": ["dependency_task_gid"]}
```

This is opt-in (not all notes make dependencies explicit).

### Subtasks

If an action item is clearly composed of sub-actions:

```
- Launch new auth system
  - alice: prototype
  - bob: migration script
  - carol: docs
```

The skill creates 1 parent task + 3 subtasks with parent link.

---

## Error handling

- **Invalid workspace/project GID:** prompt user for correct GID; cache
- **User can't create in project:** "Your token doesn't have write access to this project. Check Asana permissions."
- **Rate limit (150 req/min):** back off and retry
- **Missing required custom field:** offer to skip that field or abort

---

## Example end-to-end

```
User: extract action items and create Asana tasks in project "Engineering Backlog"

→ Skill parses notes
→ Resolves 5 action items
→ Maps owners to Asana GIDs (some via cache, 1 looked up)
→ Queries Asana project for existing incomplete tasks (dedup)
→ Shows preview with routing
→ User approves
→ Skill creates 5 tasks via Asana API
→ Reports task URLs
```

---

## Related

- [backends/backend-selection.md](backend-selection.md) — when Asana is the right backend
- [backends/markdown.md](markdown.md) — dry-run format
- [workflows/dedup-check.md](../workflows/dedup-check.md) — Asana-aware dedup
