# Parser: Action Items / 解析 action item

How `notes2tickets` finds the sentences in meeting notes that represent actual follow-up work.

skill 如何从会议纪要里找出代表真实跟进工作的句子。

---

## The detection strategy

Action items can appear in three forms:

1. **Explicit** — meeting has a dedicated "Action items" section
2. **Semi-explicit** — scattered bullets with action-like patterns ("@alice will...")
3. **Implicit** — prose that implies commitment ("We agreed Alice would look into the caching issue")

The skill processes all three, weighted by confidence:

| Form | Confidence | Extraction rule |
|---|---|---|
| Explicit section | HIGH | Extract everything under the heading |
| Semi-explicit bullets | HIGH | Match against patterns below |
| Implicit prose | MED | Match against verb-commitment patterns, surface to user for confirmation |

---

## Explicit sections — headings that trigger extraction

Any meeting note heading matching these is treated as an action-item section:

**English:**
- "Action items" / "Action Items" / "action items" / "Action-Items"
- "TODOs", "To-do", "To Do", "Tasks"
- "Next steps", "Follow-ups", "Follow ups", "Follow-up", "Outcomes"
- "AIs" (common abbreviation)
- "Suggested next steps" (Gemini-for-Meet signature)
- "Next Steps" (Grain default)
- "Action Items" with emoji prefix: `📌`, `✅`, `🗒️`, `📝` (tl;dv, Supernormal)
- "II. Action Items" — Sembly's roman-numeral convention
- `- [ ] <assignee>: <action>` (Fathom / Microsoft Teams Copilot format, with checkbox bullets)
- "Decisions" / "Key Decisions" / "Agreed" → treated as decision-log, not tickets (see [classifiers/category-rubric.md](../classifiers/category-rubric.md))

For the full list of tool-specific section headings (Zoom AI Companion, Gemini, Copilot, Otter, Fathom, Grain, Fireflies, Granola, tl;dv, Read AI, Supernormal, Krisp, Sembly), see [parsers/western-tools.md](western-tools.md).

**Chinese:**
- "行动项", "Action Item"
- "待办", "待跟进", "后续跟进"
- "任务", "任务分解"
- "决议" → decision-log
- "下一步", "下一步计划"
- "TODO", "todo" (even in Chinese notes, often kept in English)

Headings are matched case-insensitively. Markdown `#`/`##` levels are ignored — any heading at any level.

---

## Pattern matchers — semi-explicit

### English patterns

```
<owner> will <verb> <object>
  Alice will investigate the caching issue.
  Bob to write up the design doc.
  Carol — send invoice by Friday.

@<mention> <verb> …
  @alice to follow up on the Stripe webhook.
  @bob can you handle the migration?

Action: <owner>: <description>
  Action: Dave: schedule the security review.

<owner> owns <item>
  Eve owns the cleanup of the legacy parser.

TODO(<owner>): <description>
TODO: <description>
  TODO(frank): write migration script.

Checkbox with assignee (Fathom / Teams Copilot / Notion):
- [ ] Alice: draft the migration plan
- [ ] Bob: schedule review [due Friday]

Name + timestamp back-reference (Fireflies.ai):
  Alice Chen (2:34) - Draft migration plan by Friday

Name + em-dash + action (Read AI, tl;dv):
  Alice — draft migration plan (by Fri)
  Bob — schedule review

Roman-numeral section entry (Sembly AI):
  II. Action Items
    1. Alice will draft migration plan (Due: Friday)

Outliner TODO with priority + deadline (Logseq):
  TODO [#A] Alice — draft migration plan DEADLINE: <2026-04-25>

Obsidian Tasks plugin syntax:
- [ ] Alice: draft plan 📅 2026-04-25 ⏫
  where: 📅 = date, ⏫ 🔺 🔼 🔽 ⏬ = priority

Attribute-style (Roam Research):
  Assignee:: Alice
  Due:: Apr 25

Confluence table row:
| Draft migration plan | @Alice | Apr 25 |
```

### Chinese patterns

```
<owner> 负责 <object>
  小王 负责 写缓存层。
  老张 负责 处理 Stripe webhook。

<owner> 跟进 <object>
  小李 跟进 迁移脚本。

<owner> 来 <verb> <object>
  小王来写。

@<mention> <verb> …
  @alice 跟进一下 Stripe 的集成问题。

action: / 待办: / 任务:
  action: 小王：补充 API 文档
  待办：运维同事部署到 staging

<owner>: <description> at start of bullet
  - 小王：缓存层的单测要补
```

### Chinese-specific challenge: subject omission

Chinese meeting notes often omit the subject when clear from context:

```
讨论了缓存方案。
→ 决定用 LRU。
→ 下周出设计稿。          ← who? (implicit, probably whoever proposed it)
→ 等运维确认资源。         ← who? (explicit: 运维)
```

**Strategy:** when subject is omitted, look at the nearest earlier subject in the bullet list. If uncertain, extract the item but mark owner as `?` and surface to user for resolution.

See [parsers/chinese-specific.md](chinese-specific.md) for the full Chinese handling.

---

## Implicit prose detection

Scan prose for verb-commitment patterns that aren't in explicit sections:

**English:**
- "We agreed <person> would <verb> <object>"
- "<person> offered to <verb> <object>"
- "<person> is going to <verb> <object>"
- "<person> said they'd <verb> <object>"
- "<person> will handle <object>"
- "We need to <verb>" (ambiguous ownership — surface with `?` owner)

**Chinese:**
- "<person> 说会 <动作>"
- "<person> 承诺 <动作>"
- "我们决定 <person> 来 <动作>"
- "要 <动作>" (implicit subject — surface with `?` owner)

Implicit matches have MED confidence. The skill should:
1. Extract the item
2. Mark it with `(inferred)` in the preview
3. Let the user confirm or reject

---

## What is NOT an action item

Heuristics to filter out false positives:

- **Decisions** ("We decided to use PG 16") → decision-log, not a ticket
- **Questions** ("Should we cache this?") → open question, not a ticket unless someone commits to resolving it
- **Historical context** ("Last quarter we tried X") → not an action
- **Restatements of existing work** ("I'm still working on Y") — not a new item, may be worth status-flagging but not creating a ticket
- **Aspirations without ownership** ("Someone should look at this") — no owner = no ticket (but surface so user can assign)

**Hard rule:** a true action item has **a verb + an object + an implied or explicit owner + (ideally) a time**. Missing any of the first three usually means it's not actually a ticket-worthy item.

---

## Extraction output format

Each action item extracted becomes an internal record:

```yaml
id: tmp-001
raw_text: "Alice will investigate the caching issue by next Wednesday"
owner_raw: "Alice"
owner_resolved: null  # filled later by owner resolver
verb: "investigate"
object: "caching issue"
deadline_raw: "next Wednesday"
deadline_resolved: null  # filled later by deadline parser
confidence: HIGH
source_line: 42
```

These records flow through the remaining pipeline stages (classify, resolve, dedup, render).

---

## Ambiguity handling

When an action item is ambiguous, don't guess — surface:

### Missing owner

```
Extracted: "Need to look into the Stripe issue by Friday"
⚠️ Owner not explicit. Options:
  (a) Inherit previous speaker (last named: Alice)
  (b) Mark as unassigned
  (c) You specify who it was
```

### Missing verb

If a bullet reads `- cache layer` without a verb, this is usually a design-decision note, not an action. Surface to user.

### Multiple owners in one item

```
"Alice and Bob will pair on the migration"
→ create 1 ticket with owner=alice, co-owner=bob, OR
→ create 2 tickets, one for each, OR
→ keep as 1 ticket with owner=alice, note "pair with bob" in description

Ask user for team convention.
```

---

## Deduplication within a single note

Sometimes the same action is restated in an explicit section and in prose. Detect near-duplicates within the note before emitting tickets:

```
Prose:     "Alice said she'd write the migration script."
Action:    "- Alice: write migration script"

→ Emit 1 ticket, not 2. Prefer the explicit-section version for structure.
```

Fuzzy match threshold: 70% token overlap. Surface uncertain matches to user.

---

## Passing to the next stage

Once parsing completes, each extracted record moves to:

1. [classifiers/category-rubric.md](../classifiers/category-rubric.md) — feature/bug/research/etc.
2. [parsers/owners.md](owners.md) — owner resolution
3. [parsers/deadlines.md](deadlines.md) — absolute dates
4. [workflows/dedup-check.md](../workflows/dedup-check.md) — dedup vs existing tickets in the chosen backend
