# Decision Log Template / 决议记录模板

Decisions don't become tickets. They go into a separate decision log — a standalone Markdown file by default, or optionally a comment on an umbrella issue.

决议不是 ticket。它们进入独立的决议日志 —— 默认单独的 markdown 文件，也可以作为伞形 issue 的评论。

---

## Why decisions are separate

A decision is "what we agreed on." A ticket is "what someone will do." Mixing them:
- Pollutes the ticket backlog with non-actionable items
- Loses the historical record of decisions when the ticket is closed
- Confuses new team members — is this something to work on or just information?

Good decisions live in a log the team can search later. Bad decisions stay hidden in Slack / meeting notes / personal memory.

---

## Output format — `decisions.md`

```markdown
# Decisions from meeting on {date}

Source: {meeting_source_link_or_path}

---

## D1. {Short decision statement}

**Decided:** {date}
**Context:** {one-sentence meeting context}
**Attendees:** {list from notes, if available}

### What was decided

{fuller statement of the decision}

### Rationale

{why this choice won — from the meeting discussion}

### Alternatives considered

{other options discussed, if captured in the notes}

### Implications

{what downstream work is affected — potentially link to related tickets}

---

## D2. {Another decision}

...
```

---

## Example rendered (English)

```markdown
# Decisions from meeting on 2026-04-18

Source: ./meeting-notes/2026-04-18-cache-redesign.md

---

## D1. Use PostgreSQL 16 for new services

**Decided:** 2026-04-18
**Context:** Cache redesign meeting
**Attendees:** Alice, Bob, Carol, Dave

### What was decided

New services will default to PostgreSQL 16. Existing services on older
versions will migrate opportunistically (no forced timeline).

### Rationale

- JSONB enhancements in 16 simplify the event-sourcing schema
- Team has existing PG experience; MySQL 8 would require re-training
- Logical replication improvements help multi-region story

### Alternatives considered

- MySQL 8 (rejected: team expertise gap)
- CockroachDB (rejected: premature for current scale)
- Continue with PG 14 (rejected: missing JSONB features we need)

### Implications

- New infrastructure provisioning defaults to PG 16
- Related ticket: INFRA-4500 "Update provisioning defaults"
```

---

## Example rendered (Chinese)

```markdown
# 2026-04-18 会议决议

来源：./meeting-notes/2026-04-18-缓存重构.md

---

## D1. 新服务默认用 PostgreSQL 16

**决定时间：** 2026-04-18
**上下文：** 缓存重构评审
**与会：** 小王、老张、小李、小张

### 决议内容

新服务默认用 PostgreSQL 16。老服务按机会迁移（不强制时间线）。

### 理由

- PG 16 的 JSONB 增强让 event-sourcing schema 更简洁
- 团队有 PG 经验；换 MySQL 8 需要重新培训
- 逻辑复制的改进对多区域有帮助

### 备选考虑过

- MySQL 8（否决：团队经验不足）
- CockroachDB（否决：当前规模用不上）
- 继续用 PG 14（否决：缺我们要的 JSONB 特性）

### 影响

- 新基础设施 provisioning 默认 PG 16
- 相关 ticket：INFRA-4500《更新 provisioning 默认值》
```

---

## Optional: decisions as backend comments

If the meeting has an umbrella "meeting ticket" in Linear / GitHub / Jira (e.g., a recurring "Weekly sync" issue), decisions can be added as a comment on that ticket:

```yaml
decision_log:
  mode: comment              # "comment" | "separate_file" (default)
  target_issue: "ENG-0000"   # or Linear URL, or GitHub repo#number
```

The skill posts the decisions as a single comment on the target issue with the same structure.

---

## Extracting decisions from notes

Signals that a passage is a decision, not an action (see [classifiers/category-rubric.md](../classifiers/category-rubric.md)):

**English:**
- "Agreed to X"
- "Decided X"
- "We'll go with X"
- "Chose X over Y"
- "Settled on X"

**Chinese:**
- "决定 X"
- "同意 X"
- "定了 X"
- "选 X，不选 Y"
- "就用 X"

---

## What makes a good decision entry

Good entries capture:

1. **What** was decided (the statement itself)
2. **Why** (rationale discussed in the meeting)
3. **What was rejected** (alternatives and why they lost)
4. **What this implies** (downstream work, related tickets)

If the meeting notes don't capture rationale, the skill leaves those sections empty rather than inventing:

```
### Rationale

(Not captured in meeting notes — consider adding via ADR)
```

---

## Rejecting non-decision items

Not every "we should" is a decision. Things that look like decisions but aren't:

- Aspirations ("we should really improve test coverage") → no decision
- Questions ("should we cache this?") → no decision
- Restatements ("as discussed, we're using PG") → if this references an earlier decision, skip
- Future decisions deferred ("let's decide next week") → not a decision yet; capture as a followup ticket instead
