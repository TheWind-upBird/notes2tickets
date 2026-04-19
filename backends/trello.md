# Backend: Trello

For teams using Trello boards. Integrates via Trello's REST API.

Trello is intentionally simpler than Linear / Jira / Asana — cards on lists. The skill maps its richer model (priority, kind, deadline) into Trello's simpler primitives: lists, labels, and card due dates.

---

## Access method

Trello REST API with API key + token (`TRELLO_API_KEY` and `TRELLO_TOKEN` env vars):

```bash
curl -X POST "https://api.trello.com/1/cards" \
  --data-urlencode "key=$TRELLO_API_KEY" \
  --data-urlencode "token=$TRELLO_TOKEN" \
  --data-urlencode "idList=<list_id>" \
  --data-urlencode "name=..." \
  --data-urlencode "desc=..."
```

---

## Trello model primer

```
Workspace → Board → List → Card
```

- Cards belong to a List (e.g., "To Do" / "In Progress" / "Done")
- Cards can have Labels (colored tags), Members, Due date, Checklists, Description
- Cards move between Lists to reflect progress

Trello doesn't have a native "priority" concept. Teams typically use labels for priority.

---

## Required config

In `.notes2tickets/config.yaml`:

```yaml
trello:
  default_board_id: "boardid123"
  default_list_id: "listid-todo-456"       # where new cards land
  list_aliases:                              # route by keyword
    bugs: "listid-bugs-789"
    features: "listid-features-abc"
    backlog: "listid-backlog-def"
  label_ids_from_kind:                       # map kind → label ID
    feature: "label-green-feat"
    bug: "label-red-bug"
    research: "label-blue-spike"
    followup: "label-yellow-followup"
  label_ids_from_priority:                   # map priority → label ID
    P0: "label-red-urgent"
    P1: "label-orange-high"
    P2: null                                  # no label for medium
    P3: "label-gray-low"
    P4: null
```

---

## Workflow

### Step 1: Dedup

```bash
curl "https://api.trello.com/1/boards/<board_id>/cards?key=$KEY&token=$TOKEN&filter=open"
```

Fuzzy-match card names.

### Step 2: Preview

```
📋 Will create 5 Trello cards on board "Engineering" in list "To Do"

┌───┬──────────────────────────────┬──────────┬────────────┬────────────────┐
│ # │ Title                         │ Member   │ Due        │ Labels          │
├───┼──────────────────────────────┼──────────┼────────────┼────────────────┤
│ 1 │ Add rate limit to public API  │ @alice   │ 2026-04-25 │ feat · high    │
│ 2 │ Fix timezone bug in dashboard │ @bob     │ today      │ bug · urgent   │
│ ... │                             │          │            │                │
└───┴──────────────────────────────┴──────────┴────────────┴────────────────┘

Routing: all 5 → list "To Do" on board "Engineering"

Dedup check: clean

Approve [A]/[S]/[X]
```

### Step 3: Create

Per card:

```bash
curl -X POST "https://api.trello.com/1/cards" \
  --data-urlencode "key=$KEY" \
  --data-urlencode "token=$TOKEN" \
  --data-urlencode "idList=listid-todo-456" \
  --data-urlencode "name=Add rate limit to public API" \
  --data-urlencode "desc=<markdown-desc>" \
  --data-urlencode "idMembers=member-alice-gid" \
  --data-urlencode "idLabels=label-green-feat,label-orange-high" \
  --data-urlencode "due=2026-04-25T23:59:00.000Z"
```

### Step 4: Report

```
✅ Created 5 Trello cards

URLs:
  https://trello.com/c/abc/1-add-rate-limit-to-public-api
  ...
```

---

## Field mapping

| Our field | Trello field |
|---|---|
| Title | `name` |
| Description | `desc` (markdown) |
| Owner | `idMembers` (array) |
| Kind | Label (via `label_ids_from_kind`) |
| Priority | Label (via `label_ids_from_priority`) |
| Deadline | `due` (ISO 8601 string) |
| Tags | Additional labels |
| Acceptance criteria | Checklist item(s) in the card |

Trello's simplicity means less is set natively; more goes into description or checklists.

---

## Trello-specific features the skill uses

### Checklists for acceptance criteria

Trello's Checklists are a first-class card feature. The skill can turn "acceptance criteria" into a checklist:

```
Card: Add rate limit to public API

Checklist: Acceptance Criteria
  [ ] Rate limit rules applied to /api/v1/*
  [ ] 429 response on exceeded limit  
  [ ] Configurable per-endpoint threshold
```

### Multi-labels for kind + priority combo

Since Trello uses labels for both concepts, a card might have 2 labels:
- One color for kind (e.g., green = feature)
- One color for priority (e.g., orange = P1)

Config carefully separates the two mappings.

### Power-Ups (plugins)

Trello has Power-Ups like Custom Fields, Time Tracking, Calendar. If a team has Custom Fields enabled, the skill can write to them:

```yaml
trello:
  custom_field_mappings:
    priority: "custom-field-id-priority"     # use instead of labels
    estimate: "custom-field-id-estimate"
```

This is opt-in per-team. Label-based default works without Power-Ups.

---

## Owner → Trello member ID

```yaml
owners:
  alice:
    email: alice@company.com
    trello_member_id: "member-gid-alice"
```

If missing, look up:

```
GET /1/boards/<board_id>/members
  filter by email or username
```

Cache back.

---

## Error handling

- **Invalid board/list ID:** prompt user; cache correct values
- **Unknown member:** show available members, ask user to pick
- **Rate limit:** back off
- **Label doesn't exist:** offer to create (optional, user-confirmed) or skip

---

## Limitations of Trello as a backend

- **No native priority.** Label-based workaround works but is visual, not queryable by priority directly.
- **No sprint / milestone.** Lists can approximate (e.g., "Sprint 34" as a list name), but not native.
- **Lightweight description.** Markdown is supported but less rich than Jira/Linear.
- **Not great for large backlogs.** Trello shines at <200 cards per board; > 500 gets unwieldy.

For teams that need heavy ticketing, Linear / Jira / ClickUp suit better.

---

## Example end-to-end

```
User: create Trello cards from these meeting notes on board "Engineering"

→ Skill parses notes
→ Fetches board metadata (lists, labels, members)
→ Resolves owners to Trello member IDs
→ Queries open cards for dedup
→ Shows preview
→ User approves
→ Skill creates cards via Trello API
→ Reports card URLs
```

---

## Related

- [backends/backend-selection.md](backend-selection.md) — when Trello is the right backend
- [backends/markdown.md](markdown.md) — dry-run format
- [workflows/dedup-check.md](../workflows/dedup-check.md) — Trello-aware dedup
