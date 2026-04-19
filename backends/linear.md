# Backend: Linear

Create issues in Linear. First-class backend for this skill — most existing meeting-to-ticket skills are Jira-only, leaving Linear users underserved.

---

## Access method

Two options for talking to Linear:

### Option A: Linear MCP server (preferred if available)

If the user has the official Linear MCP server configured in Claude Code, the skill uses those tools directly (tool names like `mcp__linear__create_issue`, `mcp__linear__list_issues`, etc.).

**Setup check:** The skill detects MCP availability at session start. If absent, falls back to CLI.

### Option B: Linear CLI (`lr` or `linear-cli`)

For users who don't have MCP set up, this skill can use the unofficial [Linear CLI](https://github.com/evangodon/lr). Commands:

```bash
lr create --team=<team-id> --title=<title> --description=<body> --priority=<1-4>
lr list --team=<team-id> --query=<fuzzy-match>
```

### Option C: Direct API

As a last resort, direct HTTP calls to the Linear GraphQL API using a token from `LINEAR_API_KEY` env var. Discouraged because of complexity; prefer MCP or CLI.

---

## Required config

In `.notes2tickets/config.yaml`:

```yaml
linear:
  default_team: "team-abc-123"      # team ID to create issues in
  team_aliases:                      # optional: map team words to IDs
    backend: "team-backend-456"
    frontend: "team-frontend-789"
    platform: "team-platform-abc"
  state_new: "Backlog"               # default state for new issues
  labels_from_kind:                  # map our kind → Linear labels
    feature: "feature"
    bug: "bug"
    research: "spike"
    followup: "followup"
  priority_mapping:                  # our P0..P4 → Linear 0..4
    P0: 1   # Urgent
    P1: 2   # High
    P2: 3   # Medium
    P3: 4   # Low
    P4: 0   # No priority
```

If config is missing, skill asks user at runtime for the minimum required (team ID).

---

## Workflow

### Step 1: Dedup check

Before creating any issue, query Linear for existing open issues with fuzzy-matched titles:

```
lr list --team=<team> --state=open --limit=100
```

Compare proposed titles against results using fuzzy string matching (threshold: 70% token overlap). Flag likely dupes.

### Step 2: Preview

Show the preview in the same format as the Markdown backend, but annotated:

```
📋 Will create 5 Linear issues in team "Backend":
  1. [feature/P1] Add rate limit to public API
     → will assign @alice
  2. [bug/P0] Fix timezone bug in weekly dashboard
     → will assign @bob
     ⚠️ Possible duplicate of LIN-1234 "Dashboard timezone issues"
         (67% title similarity). Review?
  3. ...

Approve each [A]ll / [S]elect / [X]cancel
```

### Step 3: Create

For each approved ticket, call Linear's create endpoint. Record the created issue ID.

### Step 4: Report

```
✅ Created 4 Linear issues, skipped 1 (flagged as dup of LIN-1234)

Links:
  LIN-2001 — Add rate limit to public API → assigned @alice
  LIN-2002 — Fix timezone bug → assigned @bob (linked to existing LIN-1234)
  LIN-2003 — Evaluate Redis vs Memcached → assigned @carol
  LIN-2004 — Check data retention with legal → assigned @dave

Decisions logged to: decisions-2026-04-18.md (2 decisions)
```

---

## Field mapping

| Our field | Linear field |
|---|---|
| Title | Issue title |
| Kind | Label (via `labels_from_kind` config) |
| Priority | Issue priority (via `priority_mapping`) |
| Owner | Assignee (by Linear user ID or email) |
| Deadline | Due date |
| Description | Issue description with original meeting quote |
| Tags | Additional labels |
| Decision log | NOT a Linear issue — goes to `decisions.md` (see [markdown.md](markdown.md)) |

---

## Owner → Linear user resolution

`owners.yaml` should include Linear handle or user ID:

```yaml
owners:
  alice:
    email: alice@company.com
    linear: alice.dev            # or the user UUID
```

The skill resolves owner → Linear user ID using:

1. `linear` field in owners.yaml (exact)
2. `email` field → query Linear for user with that email
3. Failure → ask user to pick from Linear team members list

Never assign blindly. Wrong assignee = wrong notifications.

---

## Team detection for mentions

If a meeting note says "Ops needs to handle this" rather than naming a person, the skill can:

- If `team_aliases` includes a mapping for "ops" → use that team as assignee (Linear supports team-level assignment)
- If no mapping → leave assignee empty and flag in preview as `@?team:ops`

---

## Error handling

If Linear API call fails:

- **Auth error:** "Linear token expired or invalid. Set `LINEAR_API_KEY` or re-login to MCP server. Skipping this batch."
- **Network error:** "Linear unreachable. Writing to `tickets-<date>.md` instead as fallback."
- **Rate limit:** "Linear rate-limited. Waiting 30s and retrying..."
- **Partial success:** if 3 of 5 creates succeed, report clearly which succeeded and which didn't. Offer to retry the failed ones individually.

**Never silently fail.** If any create fails, the user must know about it — otherwise they'll think the ticket was created when it wasn't.

---

## Cross-references

If the source meeting has a document URL (e.g., Feishu doc, Confluence page):

```yaml
# Input notes frontmatter
source_url: https://company.feishu.cn/docx/ABC
```

Each created Linear issue includes this URL in its description:

```
Source: https://company.feishu.cn/docx/ABC (meeting on 2026-04-18)
```

This gives a clickable link back to the conversation that spawned the ticket — invaluable during backlog refinement.

---

## Optional: project / milestone linking

If config specifies `default_project` or `default_milestone`:

```yaml
linear:
  default_team: team-abc-123
  default_project: "Q2 2026 Roadmap"
```

All created issues attach to that project. Useful when the meeting's tickets all belong to the same initiative.

---

## Example end-to-end

```
User: extract action items from meeting-2026-04-18.md, use Linear backend

→ Skill parses notes
→ Resolves 4 action items
→ Queries Linear for existing open issues (dedup)
→ Shows preview with 1 dup flag
→ User approves, excluding the dup
→ Skill creates 3 issues via MCP calls
→ Reports links
→ Writes decisions to decisions-2026-04-18.md
```

---

## Related

- [workflows/dedup-check.md](../workflows/dedup-check.md) — Linear-aware dedup rules
- [backends/backend-selection.md](backend-selection.md) — when to use Linear vs other backends
- [backends/markdown.md](markdown.md) — the dry-run format that precedes Linear writes
