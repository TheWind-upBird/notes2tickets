# Classifier: Priority Heuristics / 优先级启发式

How the skill assigns priority (P0 … P4) to each ticket based on signals in the meeting notes.

---

## The 5 levels

| Level | Semantic | Typical "due" |
|---|---|---|
| **P0** | Blocker / urgent / drop everything | This week or immediate |
| **P1** | High priority, needs to ship | This sprint |
| **P2** | Normal priority, scheduled | Next sprint or two |
| **P3** | Nice to have, when time allows | Quarter or later |
| **P4** | Someday / backlog | Unscheduled |

Default: **P2** when no signals present.

---

## Signal sources (combined)

Priority is derived from multiple signals, weighted:

### 1. Explicit priority markers

Highest weight. If the note says it outright, use it.

**EN:** "P0", "P1", …; "priority: high", "high priority", "urgent", "blocker", "critical"
**ZH:** "P0", "P1"; "紧急", "优先", "阻塞", "关键", "高优"

### 2. Deadline proximity

| Deadline | Implied priority |
|---|---|
| today / 今天 | P0 |
| tomorrow / 明天 / EOW / 周末前 | P0 or P1 |
| this week / 本周 | P1 |
| next week / 下周 | P2 |
| this month / 本月 | P2 |
| this quarter / 本季度 | P3 |
| no deadline | (depends on other signals) |

### 3. Urgency phrases without dates

| Phrase | Priority |
|---|---|
| "ASAP", "right away", "now" | P0 |
| "soon", "next up", "尽快" | P1 |
| "this week sometime" | P1 |
| "when you can", "有空的时候" | P3 |
| "eventually", "long-term", "以后再说" | P4 |

### 4. Impact language

Language describing scope/severity:

| Phrase | Impact on priority |
|---|---|
| "customers are hitting this", "users complaining" | +1 (bump up) |
| "production is impacted", "线上出问题" | P0 |
| "security implication", "compliance", "legal" | P0 or P1 |
| "blocks other work", "其他人等这个" | +1 |
| "minor styling", "小问题", "不急" | -1 |

### 5. Ownership hints

- If action item is for an exec / senior person → likely higher priority (they don't take menial tasks)
- If action item is assigned as "someone should" with no specific owner → lower priority (nobody's actually on the hook)

---

## Algorithm

1. Start with default P2
2. Apply explicit priority if present → use it, done
3. Apply deadline-based priority (from [parsers/deadlines.md](../parsers/deadlines.md))
4. Apply urgency-phrase adjustments
5. Apply impact-language adjustments (±1 where applicable)
6. Clamp to [P0, P4]

### Worked example

Action item: "Alice to fix the login bug — users are hitting it"

- Default: P2
- No explicit priority marker
- No deadline mentioned
- No urgency phrase
- Impact: "users are hitting it" → +1 bump

Result: **P1**

Another: "Bob to clean up some CSS when he gets a chance"

- Default: P2
- No explicit priority
- No deadline
- Urgency phrase: "when he gets a chance" → -1
- No impact signal

Result: **P3**

---

## Mixed signals

When signals conflict, the highest (most urgent) wins:

```
"Eventually we should fix this — security implication"
```

- "Eventually" suggests P4
- "security implication" suggests P0 or P1

Security wins. Output P1 with a flag:

```
Priority: P1 (security implication overrides "eventually" phrasing)
```

---

## Chinese-specific priority signals

Chinese business communication has politeness patterns that mask urgency:

```
"麻烦尽快处理一下..."
```

"麻烦" and "一下" are polite softeners — they don't mean "not important." "尽快" is the load-bearing word. Priority: P0.

```
"有时间的话可以看一下..."
```

"有时间的话" is genuine deferral. Priority: P3.

```
"这个事情比较急"
```

"比较" softens but "急" is the core. Priority: P1 (not P0 — "比较急" is less than "非常急").

---

## Priority shown in preview

The preview shows priority with a brief reason when it's derived (not explicit):

```
┌───┬───────────────────────────────┬──────┬──────────────────────────────┐
│ # │ Title                         │ Pri  │ Priority reason              │
├───┼───────────────────────────────┼──────┼──────────────────────────────┤
│ 1 │ Fix login bug                 │ P0   │ explicit: "ASAP" + "prod"    │
│ 2 │ Add rate limiting             │ P1   │ deadline: this week          │
│ 3 │ Clean up deprecated models    │ P3   │ phrase: "when you can"       │
│ 4 │ Research caching options      │ P2   │ default (no signals)         │
└───┴───────────────────────────────┴──────┴──────────────────────────────┘
```

This transparency lets user override with confidence ("actually that's not P0 — we have a workaround").

---

## Backend mapping

Different backends use different priority taxonomies:

| Our level | Linear | GitHub Issues | Jira |
|---|---|---|---|
| P0 | Urgent (0) | label: `urgent` | Highest |
| P1 | High (1) | label: `high-priority` | High |
| P2 | Medium (2) | no label | Medium |
| P3 | Low (3) | label: `low-priority` | Low |
| P4 | No priority | label: `backlog` | Lowest |

The backend renderer in [backends/](../backends/) handles these mappings.

---

## Team tuning

Teams can override defaults via `.notes2tickets/config.yaml`:

```yaml
priority:
  default: P3   # team runs leaner, defaults lower
  urgency_aliases:
    asap: P1    # P0 reserved for true emergencies only
    紧急: P1
```

---

## When to ask instead of derive

Some edge cases require human judgment:

- Explicit "P0" but no actual urgency signal → ask if this is the user's P0 or the note author's
- Conflicting signals that don't resolve cleanly
- First time the skill sees a unique urgency phrase

Rather than guessing, surface:

```
⚠️ Can't confidently derive priority for item #3:
   "We really need to get this soon-ish"
   
   Confidence MED. Default P2. Change?
```
