# Configuration schema / 配置完整规范

Full reference for `.notes2tickets/config.yaml` (project-level) and `~/.notes2tickets/config.yaml` (user-level).

`.notes2tickets/config.yaml`（项目级）和 `~/.notes2tickets/config.yaml`（用户级）的完整字段参考。

---

## Location and precedence

The skill reads in order (later overrides earlier):

1. `~/.notes2tickets/config.yaml` — your personal defaults
2. `<project-root>/.notes2tickets/config.yaml` — project overrides
3. Session-level user prompts — runtime overrides

---

## Full schema

```yaml
# ============================================================
# Top-level settings
# ============================================================

# Default backend if user doesn't specify
default_backend: markdown          # markdown | linear | github-issues | jira | asana | clickup | trello

# Default language for tickets when detection is ambiguous
default_language: auto             # auto | en | zh

# Timezone for resolving relative dates
timezone: "Asia/Shanghai"          # IANA timezone name; defaults to system

# Sprint cadence (for "this sprint" / "next sprint" resolution)
sprint:
  current_end: "2026-04-25"        # end of current sprint
  length_days: 14                  # sprint length (for "next sprint" calc)

# ============================================================
# Owner resolution
# ============================================================

# See also: .notes2tickets/owners.yaml (separate file)
# This section controls *how* resolution works.

owner_resolution:
  prompt_unknown: true             # ask user when nickname not found
  auto_save_resolved: true         # save resolved nicknames to owners.yaml
  allow_role_assignments: true     # allow assigning to roles (e.g., "运维")
  fuzzy_match_threshold: 0.7       # for alias matching (0-1)

# ============================================================
# Deduplication
# ============================================================

dedup:
  enabled: true
  similarity_threshold: 0.5        # flag at this score
  strong_threshold: 0.7            # strongly flag at this score
  include_closed: false            # also check closed/done tickets
  closed_age_threshold_days: 90    # if include_closed, how far back
  query_limit: 100                 # max tickets to fetch per backend

# ============================================================
# Dry-run defaults
# ============================================================

dry_run:
  always: false                    # if true, never write to any backend
                                    # (even on explicit user approval)
  default_answer: markdown         # on preview prompt, default = Markdown-only
  require_confirmation_above: 5    # if more than N tickets, extra confirm step

# ============================================================
# Priority defaults
# ============================================================

priority:
  default: P2                      # when no signals
  urgency_aliases:                 # additional words → priority
    "asap": P0
    "urgent": P0
    "尽快": P0
    "soon": P1
    "when you can": P3
    "有空": P3

# ============================================================
# Classification
# ============================================================

classification:
  severity_bumps_on_exported: 1    # not applicable here; naming-doctor leftover
  
  # Keyword overrides — add team-specific words
  feature_keywords: ["add", "implement", "build", "create", "支持", "新增"]
  bug_keywords: ["fix", "repair", "resolve", "patch", "修", "修复"]
  research_keywords: ["investigate", "research", "evaluate", "POC", "调研"]
  followup_keywords: ["confirm", "align", "check in", "跟进", "对齐"]

# ============================================================
# Backend-specific sections
# ============================================================

# Each backend section is optional. Fill in only the backends you use.

linear:
  default_team: "team-abc-123"
  team_aliases:
    backend: "team-backend-456"
    frontend: "team-frontend-789"
  state_new: "Backlog"
  labels_from_kind:
    feature: "feature"
    bug: "bug"
    research: "spike"
  priority_mapping:
    P0: 1    # Urgent
    P1: 2    # High
    P2: 3    # Medium
    P3: 4    # Low
    P4: 0    # No priority

github:
  default_repo: "company/backend"
  repo_aliases:
    backend: "company/backend"
    frontend: "company/frontend"
    infra: "company/infra"
  labels_from_kind:
    feature: "enhancement"
    bug: "bug"
    research: "question"
  labels_from_priority:
    P0: "priority:critical"
    P1: "priority:high"
    P2: null
    P3: "priority:low"
  milestone_from_deadline: true
  role_to_team:
    ops: "company/ops-team"
    qa: "company/qa-team"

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
  assign_to_active_sprint: false

asana:
  workspace_gid: "1234567890"
  default_project_gid: "2345678901"
  project_aliases:
    backend: "project-gid-backend"
    frontend: "project-gid-frontend"
  section_from_kind:
    feature: "section-gid-features"
    bug: "section-gid-bugs"
    research: "section-gid-research"
  custom_fields:
    priority_field_gid: "field-gid-priority"
    priority_mapping:
      P0: "option-gid-urgent"
      P1: "option-gid-high"
      P2: "option-gid-medium"
      P3: "option-gid-low"
      P4: "option-gid-backlog"

clickup:
  team_id: "1234567"
  default_list_id: "234567890"
  list_aliases:
    backend: "list-id-backend"
    frontend: "list-id-frontend"
    bugs: "list-id-bugs-triage"
  status_from_kind:
    feature: "to do"
    bug: "backlog"
    research: "planning"
  priority_mapping:
    P0: 1
    P1: 2
    P2: 3
    P3: 4
  tag_from_kind:
    feature: "feature"
    bug: "bug"
    research: "spike"

trello:
  default_board_id: "boardid123"
  default_list_id: "listid-todo-456"
  list_aliases:
    bugs: "listid-bugs-789"
    features: "listid-features-abc"
  label_ids_from_kind:
    feature: "label-green-feat"
    bug: "label-red-bug"
    research: "label-blue-spike"
    followup: "label-yellow-followup"
  label_ids_from_priority:
    P0: "label-red-urgent"
    P1: "label-orange-high"
    P2: null
    P3: "label-gray-low"

# ============================================================
# Parser tuning
# ============================================================

parser:
  min_commitment_confidence: "MED"  # skip action items below this confidence
  carry_forward_subject: true       # Chinese subject-omission carry-forward
  ai_summary_verification: true     # cross-check AI summaries vs transcript

# ============================================================
# Output
# ============================================================

output:
  language: auto                    # auto | en | zh (overrides default_language)
  frontmatter: false                # emit YAML frontmatter on markdown tickets
  attribution_in_description: true  # include "Source: meeting from <date>" line
  preserve_original_quote: true     # include verbatim quote in description
```

---

## Minimal starter config

You don't need all the above. A minimal starter:

```yaml
default_backend: markdown
timezone: "Asia/Shanghai"

linear:
  default_team: "team-abc-123"
```

Everything else defaults sensibly. Add sections only as you use more backends.

**最小启动配置：** 只需 3 行 + 你用到的后端 section。其余自有默认。

---

## Environment variable fallbacks

For sensitive tokens, use env vars — don't put secrets in YAML:

| Env var | Purpose |
|---|---|
| `ANTHROPIC_API_KEY` | Claude Code itself |
| `LINEAR_API_KEY` | Linear API (if not via MCP) |
| `GITHUB_TOKEN` | `gh` CLI already handles this |
| `JIRA_EMAIL`, `JIRA_API_TOKEN` | Jira REST auth |
| `ASANA_ACCESS_TOKEN` | Asana REST |
| `CLICKUP_API_TOKEN` | ClickUp REST |
| `TRELLO_API_KEY`, `TRELLO_TOKEN` | Trello REST |
| `CLAUDE_SKILLS_DIR` | Override install location |

---

## Validating your config

The skill validates config at session start:

```
Reading .notes2tickets/config.yaml...
✅ Config valid
   default_backend: linear
   owner_resolution: prompt_unknown=true
   linear.default_team: team-abc-123
   
⚠️ Warnings:
   - `sprint.current_end` is in the past (2026-03-10) — "this sprint"
     resolution will fall back to 2-week window from today
   - `timezone` not set — using system default ("Asia/Shanghai")
```

If the config is malformed, the skill reports the line and falls back to defaults for that section.

---

## Gitignore recommendation

```gitignore
# Don't commit personal config; team-shared fields go in a separate file
.notes2tickets/owners.yaml
.notes2tickets/config.yaml
.notes2tickets/history.log
```

If team wants to share a base config, commit `.notes2tickets/config.example.yaml` and let each user copy it:

```bash
cp .notes2tickets/config.example.yaml .notes2tickets/config.yaml
# then edit personal values
```

---

## Programmatic access

Since the skill is markdown-driven, there's no API. But you can script config updates:

```bash
# Update a single field via yq
yq -i '.dedup.similarity_threshold = 0.6' .notes2tickets/config.yaml
```
