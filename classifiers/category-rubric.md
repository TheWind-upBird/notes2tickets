# Classifier: Category / 分类规则

Every extracted action item is classified into one of these kinds. Classification determines template, label, and sometimes backend-specific field (e.g., Linear issue type).

每个提取出的 action item 都会归到以下类别之一。分类决定模板、标签、有时影响后端特定字段（如 Linear 的 issue type）。

---

## The 5 categories

| Kind | Label | Use when |
|---|---|---|
| `feature` | 功能 / Feature | Adding new capability |
| `bug` | 缺陷 / Bug | Fixing broken behavior |
| `research` | 调研 / Research | Investigate, learn, prototype |
| `followup` | 跟进 / Follow-up | Check-in, align, confirm, follow up |
| `decision-log` | 决议 / Decision | Document a decision (NOT a ticket) |

`decision-log` is special — it doesn't become a ticket. It goes to a separate decision log section in the output.

---

## Classification signals

### feature

Keywords in the action description:

**EN:** "add", "implement", "build", "create", "introduce", "support", "enable"
**ZH:** "加", "实现", "做", "新增", "引入", "支持", "上"

Example:
- "Alice to add rate limit to the API" → feature
- "小王加一个缓存层" → feature

Characteristics: new behavior that didn't exist before.

### bug

Keywords:

**EN:** "fix", "repair", "patch", "resolve", "address (the issue)", "regression", "broken"
**ZH:** "修", "修复", "fix", "处理 (问题)", "回归", "挂了", "异常"

Example:
- "Bob to fix the timezone bug in dashboards" → bug
- "老张修一下部署挂的问题" → bug

Characteristics: restoring expected behavior.

### research

Keywords:

**EN:** "investigate", "look into", "research", "explore", "evaluate", "prototype", "POC", "spike"
**ZH:** "调研", "研究", "看看", "探索", "评估", "原型", "对比"

Example:
- "Carol to investigate why the p99 is drifting" → research
- "李晓调研一下 Redis vs Memcached" → research

Characteristics: outcome is knowledge, not code.

### followup

Keywords:

**EN:** "confirm", "check", "align", "follow up", "check in with", "verify with"
**ZH:** "跟进", "对齐", "确认", "check", "跟... 确认", "catch up"

Example:
- "Dave to confirm with legal about the data retention" → followup
- "小王跟运维确认资源情况" → followup

Characteristics: outcome is alignment / verification / clarity, usually involves another person.

### decision-log

Keywords or patterns:

**EN:** "decided", "agreed", "chose", "will use", "will go with"
**ZH:** "决定", "同意", "选 X", "用 X", "定下 X"

Example:
- "Agreed to use PostgreSQL 16 for new services"
- "决定用 LRU 做缓存"

Characteristics: record of what was decided, no action needed beyond "remember this."

---

## Disambiguation rules

### "Fix + new feature" combo

```
Alice to add retry logic (current timeouts are too aggressive)
```

Is this a bug fix (current timeouts broken) or a feature (adding retry logic)?

**Rule:** if the current code **errors or mis-behaves**, it's a bug. If the current code **works but lacks a capability**, it's a feature. "Too aggressive timeouts" that cause real failures = bug. "Too aggressive timeouts" that are just suboptimal = feature.

When unclear, ask the user.

### "Investigate how to add X"

```
Dave to research adding SSO support
```

This is **research** — the deliverable is knowledge (what approach). Adding SSO once decided would be a later feature ticket.

Rule: if the verb is "research/investigate/evaluate", it's research regardless of what the subject is.

### "Follow up on bug"

```
Eve to follow up with QA on the crash bug
```

Is this followup or bug?

**Rule:** if the task is "verify / confirm / align / check in with person", it's followup. If the task is "make the code not broken", it's bug. "Follow up with QA" is followup (alignment with person), not bug (fixing code).

---

## Confidence levels

Each classification has a confidence level:

- **HIGH:** keyword unambiguous (e.g., "fix" verb)
- **MED:** keyword could fit multiple kinds, structure helps
- **LOW:** requires judgment, surface to user for confirmation

Low-confidence classifications are shown to user in preview:

```
⚠️ Unclear kind:
  Item #3: "clean up the user endpoint"
  Could be: feature (improve) / bug (fix issues) / research (assess first)
  Defaulting to: feature
  Change? [y/N]
```

---

## Chinese-specific classification

Chinese tends to be less verb-explicit than English. A few Chinese-specific rules:

### 问题 (problem) as both bug and research

```
"小王看一下 payment 模块的问题"
```

"问题" here is ambiguous:
- If the context implies something's already broken → bug
- If the context is discovery-phase → research

Rule: if surrounding context mentions errors, failures, users affected → bug. If context is discussion / discovery → research.

### 跟 vs 跟进 / 做 vs 搞

Chinese informal verbs:
- "做" / "搞" → feature (doing something new)
- "跟" → followup (following up with someone)
- "跟进" → followup
- "处理" → often bug, sometimes feature. Look at object: "处理这个 bug" = bug; "处理这块需求" = feature

---

## Special handling: decision-log vs ticket

The `decision-log` category is fundamentally different from the other four:

- It does NOT produce a ticket
- It goes into a separate section in the preview output
- For backends, it may be rendered as a comment on an umbrella meeting ticket, or as a doc update

### Example preview with decision log

```
📋 Preview

Action tickets (4):
  1. [feature] Alice — add rate limiting
  2. [bug] Bob — fix timezone issue
  3. [research] Carol — evaluate Redis
  4. [followup] Dave — confirm with legal

Decision log (2 — NOT tickets, but worth recording):
  1. "Agreed to use PostgreSQL 16 for new services"
     Date: 2026-04-18
     Context: cache redesign meeting
  2. "Chose LRU over LFU for cache eviction"
     Date: 2026-04-18
```

The decisions go into a separate `decisions.md` file by default, or can be attached as a comment on a parent Linear/GitHub issue if configured.

See [templates/decision-log.md](../templates/decision-log.md).

---

## Priority vs kind

**Category is not priority.** A bug can be P4 (minor styling bug); a feature can be P0 (critical launch blocker). Don't conflate.

Priority is derived separately; see [classifiers/priority-heuristics.md](priority-heuristics.md).

---

## How the skill uses this file

For each extracted action item:

1. Run keyword match against each category's signals
2. If a single category matches cleanly → use it, HIGH confidence
3. If multiple categories match → pick the one with stronger signal, flag as MED
4. If no category matches (rare) → default to `followup`, flag as LOW, ask user
5. Apply disambiguation rules for special cases
6. Pass classified record forward
