# Parser: Deadlines / 解析 deadline

How the skill converts phrases like "next Wednesday", "ASAP", "下周三", "春节前", "Q2" into absolute ISO dates or structured no-date markers.

---

## Output contract

Every deadline phrase resolves to one of these structures:

| Result type | Example | Ticket field |
|---|---|---|
| Absolute date | `2026-04-22` | `deadline: 2026-04-22` |
| Date range | `2026-04-20 … 2026-04-26` | `deadline_window: ...` |
| Quarter / period | `2026-Q2` | `period: 2026-Q2` |
| Priority signal | `asap` / `P0` | `deadline: null, priority: P0` |
| No deadline | `whenever` | `deadline: null` |
| Needs user input | `TBD` / `"?"` | `deadline: null, flag: ambiguous` |

**Critical:** always record the original phrasing too. The ticket description retains "due next Wednesday (2026-04-22)" so provenance isn't lost.

---

## English phrases

### Relative to today

| Phrase | Resolution |
|---|---|
| "today", "EOD today" | Today's date |
| "tomorrow", "EOD tomorrow" | Today + 1 |
| "day after tomorrow" | Today + 2 |
| "end of week", "EOW", "by Friday" | Next Friday (or today's Friday if not yet) |
| "next week" | Monday of next calendar week |
| "next Monday/Tuesday/..." | First such day strictly after today |
| "this Monday/..." | The such day in current week (past or future) |
| "in 2 weeks" | Today + 14 days |
| "end of month", "EOM" | Last day of current month |
| "next month" | 1st of next month |
| "end of quarter", "EOQ" | Last day of current quarter |
| "Q2", "in Q2" | Quarterly range (e.g., 2026-04-01 … 2026-06-30) |
| "by end of year", "EOY" | December 31st of current year |

### Priority / urgency, not dates

| Phrase | Resolution |
|---|---|
| "ASAP" | `priority: P0, deadline: null` |
| "urgent" | `priority: P0` |
| "soon" | `priority: P1, deadline: null` |
| "when you can", "no rush" | `priority: P3, deadline: null` |
| "eventually", "whenever" | `priority: P4, deadline: null` |

### Ambiguous / needs user

| Phrase | Action |
|---|---|
| "soon-ish" | Ambiguous — ask user |
| "in a few days" | Default to +5 days, flag for confirm |
| "later this week" | Default to Friday of current week, flag |
| "before the launch" | Ambiguous if launch date not known; ask |

### Specific-date formats

| Format | Resolution |
|---|---|
| "by 4/25", "by April 25" | `2026-04-25` (assume current year if month ≥ current) |
| "by 25th" | 25th of current month (or next month if past) |
| "2026-04-22" | Direct ISO |

---

## Chinese phrases

### 相对今天

| 说法 | 解析 |
|---|---|
| "今天"，"今晚" | 今天日期 |
| "明天" | 今天 + 1 |
| "后天" | 今天 + 2 |
| "大后天" | 今天 + 3 |
| "这周"，"本周"，"周末前" | 本周周五 |
| "下周" | 下周一 |
| "下周三"，"下周五" | 下周的周三/周五 |
| "这周三" / "本周三" | 当前周的周三（不管过去或未来） |
| "两周后" | 今天 + 14 天 |
| "月底"，"这个月底" | 本月最后一天 |
| "下个月" | 下月 1 日 |
| "季度末" | 本季度最后一天 |
| "Q2" | 2026-04-01 … 2026-06-30 |
| "年底" | 12 月 31 日 |

### 优先级信号

| 说法 | 解析 |
|---|---|
| "尽快"，"ASAP" | P0，无日期 |
| "紧急" | P0 |
| "优先" | P1 |
| "有空的时候"，"不急" | P3 |
| "择日"，"以后再说" | P4 |

### 中文节日（动态计算）

| 说法 | 解析（需计算年份） |
|---|---|
| "春节前" | 当年春节日期（农历正月初一的前 N 天） |
| "春节后" | 当年春节后 14 天（节后工作恢复约略） |
| "国庆前" | 10-01 之前 |
| "年前" | 12-31（但口语里常指春节前，需要在歧义时问用户） |
| "清明前" | 当年清明（4 月 4 日或 5 日） |
| "十一前" / "十一后" | 10-01 前后 |
| "元旦前" / "元旦后" | 01-01 前后 |

**歧义处理：** "年前" 在中文语境下常常指春节前而不是公历年末。skill 应提示用户确认。

---

## Algorithm

### Step 1: Tokenize

Scan the action item's raw text and the sentences near it. Look for date phrases using the above patterns. An item may have:

- No date phrase → `deadline: null, priority: P3` (default)
- One date phrase → extract and resolve
- Multiple date phrases → take the first; flag the item for user review
- Priority phrase + date phrase → combine (e.g., "ASAP by Friday" = `priority: P0, deadline: Friday-of-this-week`)

### Step 2: Resolve relative to "now"

"Now" = the user's current date (from environment). The skill confirms the detected current date at the start of processing:

> "Using today's date: 2026-04-18 (Saturday). If your notes are from a different date, tell me now."

This matters when processing old meeting notes — "next Wednesday" from a 2-week-old note means something different than from today.

### Step 3: Emit resolved structure

```yaml
deadline_raw: "下周三前"
deadline_resolved: "2026-04-22"
priority_inferred: P2   # default if no explicit priority
```

### Step 4: Render in ticket description

Always preserve both:

```
Due: 2026-04-22 (原文：下周三前)
```

Or in English:

```
Due: 2026-04-22 (original: "by next Wednesday")
```

This lets reviewers sanity-check the interpretation.

---

## Timezone handling

By default, use the user's local timezone for "today" resolution. If the meeting note mentions explicit timezone (e.g., "EOD PT Friday"), use that.

For Chinese notes without explicit TZ, assume `Asia/Shanghai` (UTC+8). For English without TZ, assume user's local.

---

## Testing calibration

These should be unambiguous tests the skill runs against at start of each session:

- "Today is {today's date}. What's next Wednesday?" → correct ISO date
- "下周三" (Chinese) → same result as "next Wednesday" (English)
- "春节前" given today is late January → correct Chinese New Year resolution
- "ASAP" → `priority: P0, deadline: null`

If the skill is unsure about a date, it should ask, not guess. Wrong dates on tickets are worse than missing dates.
