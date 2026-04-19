# Backend: Jira

For teams on Atlassian Jira. Integrates via the Atlassian MCP server when available.

---

## Access method

### Option A: Atlassian MCP server (strongly preferred)

Atlassian ships an official MCP for Claude Code: https://claude.com/plugins/atlassian

If installed, the skill uses these tools:
- `mcp__atlassian__create_issue`
- `mcp__atlassian__search_issues`
- `mcp__atlassian__update_issue`

**Setup check:** skill verifies MCP availability at session start. Falls back to REST API if absent.

### Option B: Jira REST API (fallback)

Using `curl` with basic auth (email + API token):

```bash
curl -u "$JIRA_EMAIL:$JIRA_API_TOKEN" \
  -X POST "https://<tenant>.atlassian.net/rest/api/3/issue" \
  -H "Content-Type: application/json" \
  -d @payload.json
```

---

## Overlap with Atlassian's own skill

Atlassian has an official [`capture-tasks-from-meeting-notes`](https://mcpservers.org/agent-skills/atlassian/capture-tasks-from-meeting-notes) skill. If the user has that installed and it meets their needs, this skill's Jira support is redundant for them.

This skill's Jira support exists for users who:
- Want **one skill across all backends** (Linear + GitHub + Jira + Markdown)
- Need **Chinese meeting note support** that Atlassian's skill lacks
- Prefer the dry-run-first safety model of this skill

If the user already uses Atlassian's skill for Jira, they can set `notes2tickets` to default to Linear/GitHub/Markdown and keep Atlassian's for Jira.

---

## Required config

In `.notes2tickets/config.yaml`:

```yaml
jira:
  tenant: "acme.atlassian.net"
  default_project: "ENG"
  project_aliases:
    backend: "BKND"
    frontend: "FE"
    infra: "INFRA"
  issue_type_from_kind:
    feature: "Story"
    bug: "Bug"
    research: "Spike"
    followup: "Task"
  priority_mapping:
    P0: "Highest"
    P1: "High"
    P2: "Medium"
    P3: "Low"
    P4: "Lowest"
  default_labels: ["from-meeting"]
```

---

## Workflow

### Step 1: Dedup check

Search existing open issues in target project(s):

```
JQL: project = ENG AND statusCategory != Done ORDER BY updated DESC
```

Fetch latest 100. Fuzzy-match proposed titles against these.

### Step 2: Preview

```
📋 Will create 5 Jira issues in project ENG:
  1. [Story/High] Add rate limit to public API
     Assignee: alice@company.com
  2. [Bug/Highest] Fix timezone bug in weekly dashboard
     Assignee: bob@company.com
     ⚠️ Possible duplicate of ENG-4321
  ...

Approve [A]/[S]/[X]
```

### Step 3: Create

Via MCP or REST:

```json
{
  "fields": {
    "project": {"key": "ENG"},
    "summary": "Add rate limit to public API",
    "description": {
      "type": "doc",
      "version": 1,
      "content": [...]
    },
    "issuetype": {"name": "Story"},
    "priority": {"name": "High"},
    "assignee": {"accountId": "<alice-id>"},
    "labels": ["from-meeting", "api"],
    "duedate": "2026-04-25"
  }
}
```

### Step 4: Report

```
✅ Created 4 Jira issues in ENG. 1 flagged as duplicate (skipped).

Issues:
  ENG-4500  Add rate limit to public API
  ENG-4501  Fix timezone bug
  ...

Decisions: decisions-2026-04-18.md
```

---

## Field mapping

| Our field | Jira field |
|---|---|
| Title | Summary |
| Kind | Issue Type (Story / Bug / Spike / Task) |
| Priority | Priority |
| Owner | Assignee (by accountId) |
| Deadline | Due Date |
| Description | Description (ADF format for v3 API) |
| Tags | Labels |

### Jira's Atlassian Document Format (ADF)

Jira v3 API requires ADF for descriptions, not plain markdown. The skill converts the rendered ticket markdown to ADF before sending. If using MCP, this conversion is handled by the MCP tool.

---

## Owner resolution — Jira's account ID quirk

Jira identifies users by `accountId`, not email or username. Resolution flow:

1. `owners.yaml` has `jira_account_id` field → use directly
2. Only email known → call `GET /rest/api/3/user/search?query=<email>` to find accountId
3. Cache the result back into `owners.yaml` on successful lookup

```yaml
owners:
  alice:
    email: alice@company.com
    jira_account_id: 5f2b3c4d5e6f7a8b9c0d1e2f   # populated after first lookup
```

Never assign by email or display name — Jira's API doesn't support it.

---

## Project routing

Multi-project orgs: meeting notes often span projects. The skill detects project context from action description:

```
- alice: fix backend timezone bug     → ENG/BKND
- bob: frontend UI for new feature    → FE
- carol: infra config for new region  → INFRA
```

Using config's `project_aliases`, auto-route. If ambiguous (word like "API" could be either backend or frontend), ask user.

---

## Sprint assignment

Optional: auto-assign to current active sprint.

```yaml
jira:
  assign_to_active_sprint: true
  active_sprint_field: "customfield_10020"   # varies per tenant
```

If enabled, skill queries the active sprint and assigns new issues. Disabled by default because sprint concepts vary widely.

---

## Epic linking

If the meeting is about a specific epic / initiative:

```
User: extract from notes, link all to epic ENG-1000

→ Skill adds `"customfield_epic_link": "ENG-1000"` to each create payload
```

---

## Error handling

- **MCP/Auth failure:** "Jira unreachable or unauthenticated. Falling back to Markdown preview."
- **Invalid project key:** "Project `XYZ` not found in acme.atlassian.net. Did you mean `ENG`?"
- **Missing required field:** Jira projects have varying required fields. If create fails with 400, parse the error and offer to fill the missing field interactively.
- **Permission:** "Your account can't create issues in project ENG. Talk to your admin."

---

## Sub-tasks and parent linking

Some meetings produce parent + subtask structures:

```
- Big initiative: Migrate to new auth system
  - alice: prototype library selection (research)
  - bob: write migration script
  - carol: update docs
```

The skill detects this nesting and can create:

- 1 parent issue (Task): "Migrate to new auth system"
- 3 subtask issues linked to it

User confirms the parent-child structure in preview.

---

## Example end-to-end

```
User: extract action items from design-review-2026-04-18.md, create Jira tickets in ENG

→ Skill parses notes
→ Resolves 5 action items
→ Queries Jira project ENG for open issues (dedup)
→ Converts markdown to ADF
→ Shows preview
→ User approves, excludes 1 dup
→ Skill creates 4 issues via MCP or REST
→ Reports Jira issue keys and URLs
```

---

## Related

- [backends/backend-selection.md](backend-selection.md) — when to use Jira vs others
- [backends/markdown.md](markdown.md) — dry-run format
- Atlassian's [capture-tasks-from-meeting-notes](https://mcpservers.org/agent-skills/atlassian/capture-tasks-from-meeting-notes) — related alternative skill
