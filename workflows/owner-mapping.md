# Workflow: Owner Mapping / 负责人映射

The full flow for taking a name / nickname from meeting notes → canonical identifier usable by the backend (email, Linear user, GitHub username, Jira accountId).

从会议笔记里的名字/昵称 → 后端可用的标准身份（邮箱、Linear 用户、GitHub 用户名、Jira accountId）的完整流程。

---

## The flow

```
┌────────────────────────┐
│ Raw name from notes     │  e.g., "小王" / "Alice" / "@bob"
└─────────┬──────────────┘
          ↓
┌────────────────────────┐
│ Normalize               │  strip whitespace, lowercase Latin,
│                         │  fullwidth → halfwidth, strip @
└─────────┬──────────────┘
          ↓
┌────────────────────────┐
│ Check session cache     │  resolved earlier in this run?
└─────────┬──────────────┘
          ↓ no match
┌────────────────────────┐
│ Check owners.yaml       │  main alias resolver
│ (project → user)        │
└─────────┬──────────────┘
          ↓ no match
┌────────────────────────┐
│ Prompt user             │  "who is this? options:"
└─────────┬──────────────┘
          ↓
┌────────────────────────┐
│ Save to config          │  (if user chose permanent)
└─────────┬──────────────┘
          ↓
┌────────────────────────┐
│ Resolve to backend ID   │  user entry → Linear/GitHub/Jira handle
└────────────────────────┘
```

---

## Source files (resolution order)

### 1. `.notes2tickets/owners.yaml` (project)

Takes precedence. Shared with the team via git (but exclude if sensitive).

### 2. `~/.notes2tickets/owners.yaml` (user)

User-level fallback, private. Useful when you work with multiple teams.

### 3. Session cache (in-memory)

Resolutions within a single skill invocation are remembered so you're not asked twice in the same session.

### 4. Interactive prompt

When none of the above have an answer, prompt the user.

---

## Normalization rules

Before matching, normalize the raw name:

| Input | Normalized |
|---|---|
| `@alice` | `alice` (strip @) |
| `Alice Chen` | `alice chen` (lowercase) |
| `  小王  ` | `小王` (strip whitespace) |
| `ａｌｉｃｅ` | `alice` (fullwidth → halfwidth) |
| `Wang，Xiaoming` | `wang,xiaoming` (normalize commas) |

Chinese names are NOT lowercased (Chinese has no case).

---

## Alias matching in owners.yaml

```yaml
owners:
  wang_xiaoming:
    email: wang.xiaoming@company.com
    display: 王小明
    linear: xiaoming
    github: wang-xm
    jira_account_id: 5f2b3c4d5e6f7a8b
    aliases:
      - "小王"
      - "王小明"
      - "Wang Xiaoming"
      - "wang xiaoming"
      - "xiaoming"
      - "wang.xiaoming"
      - "wangxm"
```

Matching is:

1. **Exact match** against any alias
2. **Case-insensitive match** (for Latin aliases only)
3. **Normalized match** (after normalization above)
4. **Fuzzy match** — if no exact, offer candidates with high similarity

---

## Interactive prompt flow

When no automated match:

```
Unknown owner in notes: "小李" (appears 3 times)

Options:
  (a) Add to .notes2tickets/owners.yaml permanently — recommended
  (b) Use for this session only
  (c) Skip these items (mark owner as "?")

> a

Who is 小李?
  email? lixiao@company.com
  display name? 李晓
  Linear handle (or skip)? lixiao
  GitHub username (or skip)? lixiao-dev
  Jira accountId (or skip — will look up from email later)? 
  
✅ Saved "小李" → lixiao@company.com to owners.yaml

   Added aliases: 小李, 李晓. Add more? [y/N]
```

After this, future runs resolve `小李` automatically.

---

## Ambiguous matches

If multiple entries match the normalized input:

```
"Alice" matches multiple owners:
  (a) alice@company.com (Alice Chen — alice)
  (b) alice.wong@company.com (Alice Wong — alice-wong)
  (c) add new

Which? 
```

Never auto-pick. Ambiguous = ask.

---

## Backend-specific resolution

Once the canonical user is identified, backend writers map to their system:

| Backend | Needs | Lookup if missing |
|---|---|---|
| Markdown | Display name + email | Always present in owners.yaml |
| Linear | Linear user ID | From `linear` field or MCP lookup by email |
| GitHub | GitHub username | From `github` field or `gh api /users` lookup |
| Jira | Jira accountId | From `jira_account_id` or REST lookup by email |

If a backend-specific field is missing, the skill either:

1. Looks it up via the backend API (and caches result back to `owners.yaml`)
2. Asks the user if lookup fails or API is unreachable

---

## Role-based owners

Some action items target a role, not a person:

```
- QA to add this to the regression suite
- 运维 申请 staging 环境
```

Config can define roles:

```yaml
roles:
  qa:
    display: "QA Team"
    aliases: ["QA", "qa team", "测试", "测试团队"]
    linear_team_id: "team-qa-abc"
    github_team: "company/qa"
  ops:
    display: "Ops Team"
    aliases: ["运维", "ops", "operations", "SRE"]
```

Role-based owners are valid. The backend writer renders them appropriately (team mention in GH, team assignment in Linear if supported, etc.).

---

## "Unassigned" as a valid owner

If the action item has no clear owner and the user doesn't want to assign one:

```
Owner: unassigned
```

Valid. Backend will create the ticket with no assignee. Someone can triage later. Better than making up an owner.

---

## Self-reference

If the user's own identity is known (from Claude Code's `userEmail`), the skill can auto-resolve mentions of the user's own name/handle:

```
Claude Code env: userEmail = alice@company.com

Notes: "Alice will handle the migration"
→ auto-resolved to self
```

Confirm once per session:

```
I see mentions of "Alice" / "@alice" in the notes. Is that you 
(alice@company.com)? I'll auto-resolve if yes. [Y/n]
```

---

## Privacy

`owners.yaml` contains personally identifiable information (emails, handles, display names). Treat it as sensitive:

- Add to `.gitignore` by default
- Example file (`owners.example.yaml`) is safe to commit
- User can opt-in to committing real file if team conventions allow

---

## Caching resolved handles

When the skill looks up a backend user (e.g., GitHub `/users/alice` to confirm that user exists), it caches:

- Exists: adds `github: alice` to owners.yaml
- Doesn't exist: notes `github_not_found: true` so we don't re-lookup
- API failure: doesn't cache (retries next time)

---

## Summary

1. Normalize raw name
2. Session cache → project owners.yaml → user owners.yaml → prompt
3. On successful interactive resolve, offer to save permanently
4. Ambiguous matches always ask, never guess
5. Role-based + unassigned are valid outcomes
6. Backend-specific IDs looked up on demand and cached
