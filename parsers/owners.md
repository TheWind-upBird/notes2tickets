# Parser: Owners / 解析 owner

How the skill maps names and nicknames found in meeting notes to real people identifiable in the ticketing backend (email, Linear handle, GitHub username, etc.).

skill 如何把会议纪要里出现的人名/昵称映射到 ticket 系统里可识别的身份（邮箱、Linear 账号、GitHub 用户名等）。

---

## The three reference sources

The skill looks up owners in this order:

### 1. Project config (`.notes2tickets/owners.yaml`)

A file per project (or per user) that maps nicknames to canonical identifiers.

Example:

```yaml
owners:
  alice:
    email: alice@company.com
    linear: alice.dev
    github: alice-123
    slack: U12345
    display: Alice Chen

  # Multiple aliases for the same person
  bob:
    email: bob.smith@company.com
    linear: bob.smith
    github: bsmith
    display: Bob Smith
    aliases: ["Bob Smith", "B. Smith", "bob smith"]

  # Chinese names with pinyin / nicknames
  wang_xiaoming:
    email: wang.xiaoming@company.com
    linear: xiaoming
    display: 王小明
    aliases: ["小王", "王小明", "Wang Xiaoming", "wang xm"]

  zhang_lao:
    email: zhang.lei@company.com
    display: 张磊
    aliases: ["老张", "张磊", "Zhang Lei"]
```

The skill reads this file on each invocation from `.notes2tickets/owners.yaml` (project root) or `~/.notes2tickets/owners.yaml` (user-level fallback).

See [config/owners.example.yaml](../config/owners.example.yaml).

### 2. Previously-resolved session cache

Within a session, once the user resolves a nickname, the skill remembers it. Don't ask twice in one run.

### 3. Interactive resolution

When a nickname doesn't match config or session cache:

```
Unknown owner in notes:
  "小李" (appears 3 times in action items)

Who is this? Options:
  (a) Suggest I add to owners.yaml permanently
  (b) Use for this session only
  (c) Mark as unassigned

> (a) email?
> lixiao@company.com
> display name?
> 李晓

Updated config/owners.yaml. Future runs will map "小李" → lixiao@company.com automatically.
```

The skill offers option (a) as default because it's the highest-value choice long-term. But respects users who prefer session-only.

---

## Name extraction patterns

When action items are parsed, owner extraction looks for:

### English

| Pattern | Example |
|---|---|
| At start of bullet with colon | `- Alice: write the migration script` |
| After "will" / "to" / "owns" | `Alice will draft the doc`, `Bob to handle deploy` |
| `@<mention>` | `@alice follow up on X` |
| "by <person>" | `Review by Carol` |
| "assigned to <person>" | `assigned to Dave` |

### Chinese

| Pattern | Example |
|---|---|
| At start of bullet with colon / comma | `小王：补文档`, `小王，缓存的单测` |
| "负责", "跟进", "来做" | `小王负责缓存`, `老张跟进部署`, `小李来做迁移` |
| `@<mention>` | `@alice 跟进一下` |
| "由 <人> 来" | `由小王来做` |

### Ambiguous signals

Even with these patterns, real notes have edge cases:

- Action item with no clear owner at all → owner = `?` (prompts user)
- Owner named by first name only when multiple people share it → ask which
- Owner mentioned as "the PM" / "运维" without a specific name → keep as role, don't resolve to person

Role-based assignments are valid:

```yaml
raw_owner: "运维"
resolved_owner: "role:ops-team"    # not a person, but a valid target
```

The backend renderer handles these — Linear can assign to a team, GitHub can use a team mention, etc.

---

## Alias matching

When matching a nickname to config:

1. **Exact match** on nickname or any alias
2. **Case-insensitive match**
3. **Normalized match** (strip whitespace, honorifics)
4. **Pinyin match** if the nickname is Latin-transliterated (`wang xm` → `Wang Xiaoming`)

The matcher is permissive but surfaces uncertainty when confidence is low:

```
Name in notes: "Alice"
Candidates in config:
  - alice (alice@company.com)            [exact match]
  - alice-chen (alice.chen@company.com)  [partial alias match]

Use which? (a) / (b) / add new?
```

---

## Disambiguation flow

When two or more config entries match, always ask. Never guess when there's ambiguity — the cost of assigning a ticket to the wrong person is bad:

- Alice might be CC'd to work she doesn't know about
- Alice might be on vacation with notifications off
- The actual responsible person doesn't get the ticket

One wrong assignment = multiple frustrated humans.

---

## Self-reference

When the user's own name / handle appears in the notes, the skill uses the Claude Code environment's `userEmail` if available. If the user's email matches a config entry, owner is resolved to self. If not, ask user once at session start:

> "I see mentions of '<name>' in the notes. Is that you? If so, I'll map to your email for tickets assigned to yourself."

---

## Handling role-based assignments

Some action items target a role, not a person:

```
- 运维需要把这个加到部署流程
- QA to add this to the regression suite
- PM to confirm with legal
```

These are valid and should be rendered with a role token. Backends render differently:

- Linear: assign to a team (if team-to-role mapping is in config)
- GitHub: tag a team label (e.g., `team/ops`)
- Jira: assign to default role owner (per Jira config)
- Markdown: just leave the role text

Config extension for roles:

```yaml
roles:
  ops:
    display: "Ops team"
    linear_team: "team-abc-123"
    github_team: "company/ops"
    aliases: ["运维", "ops", "operations", "sre"]
  qa:
    display: "QA team"
    aliases: ["QA", "qa team", "测试", "测试团队"]
```

---

## Owner list in preview output

When showing the dry-run preview, the owner column is one of:

- `@alice` (resolved known user)
- `@?小李` (unresolved, prompts user at approval time)
- `@team:ops` (role-based)
- `@unassigned` (explicitly no owner)

The `?` prefix is the user's cue to resolve before they approve the batch.

---

## Privacy note

`owners.yaml` contains email addresses, Slack IDs, and handles. It should be gitignored by default unless the team consciously decides to share. The example file in `config/owners.example.yaml` is safe; the actual populated file lives outside version control.
