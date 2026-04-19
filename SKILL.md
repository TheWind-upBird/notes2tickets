---
name: notes2tickets
description: Turn meeting notes, transcripts, and AI-generated summaries into structured, assignable tickets. Seven backends — Markdown (default, zero-side-effect), Linear, GitHub Issues, Jira, Asana, ClickUp, Trello. Reads Zoom / Google Meet / Teams / Webex transcripts, AI note-takers (Otter, Fathom, Grain, Fireflies, Gemini, Copilot, etc.), Notion / Google Docs / Confluence / Obsidian, Slack-style chats, and Feishu / Tencent Meeting / DingTalk. English and Chinese are symmetric — not one-with-fallback. Extracts owners and deadlines, classifies as feature / bug / research / followup / decision, resolves "next Wednesday" and "下周三" to ISO dates, deduplicates against existing tickets, verifies AI summaries against the transcript. Previews in Markdown; writing to shared systems requires explicit confirmation. Use when the user says "extract action items", "turn these notes into tickets", "from this Zoom / Otter / Fathom / Notion into Linear / Jira", "把会议纪要转成 ticket", "提取 action items".
allowed-tools: Read, Write, Bash, WebFetch, Grep, Glob
---

# notes2tickets

A focused skill for converting meeting artifacts into tracked work. Multi-backend. Bilingual.

## When I fire

Invoke me when the user:

- pastes meeting notes and asks "extract action items"
- wants to convert a standup / design review summary into tickets
- needs to create issues from what was discussed
- is cleaning up a Feishu / Tencent Meeting / DingTalk export
- wants a decision log from a meeting (even without action items)

**Trigger phrases (EN):** "extract action items", "make tickets from this", "turn these notes into issues", "what are the TODOs from this meeting", "create tickets"

**Trigger phrases (ZH):** "提取 action item", "把会议纪要转成 ticket", "这个会要跟进的事", "从这个文档建 issue", "会议纪要整理"

## How I work

```
meeting notes (md/txt/paste/.vtt)
      ↓
[0] format sniff          ← see parsers/western-tools.md
                            + parsers/chinese-specific.md
    • Zoom VTT / Teams VTT / Otter / Fathom / Grain / Fireflies
    • Notion / Google Docs / Confluence / Obsidian / Logseq
    • Slack / Discord / Teams chat threads
    • Feishu / Tencent Meeting / DingTalk
      ↓
[1] language detect (zh / en / mixed)
      ↓
[2] parse action items  ← see parsers/action-items.md
    • extract "owner will do X by Y"
    • extract "@mention", "action:", Chinese/English patterns
    • recognize universal "## Action Items" heading across tools
      ↓
[3] classify              ← see classifiers/category-rubric.md
    • feature / bug / research / followup / decision-log
      ↓
[4] resolve owners        ← see workflows/owner-mapping.md
    • map nicknames → emails via config/owners.yaml
    • unknown names → ask user once, remember
      ↓
[5] parse deadlines       ← see parsers/deadlines.md
    • "next Thursday" → absolute date
    • "下周三" → absolute date
    • "尽快" / "ASAP" → no deadline, priority high
      ↓
[6] deduplicate           ← see workflows/dedup-check.md
    • fuzzy-match against existing tickets in chosen backend
    • flag likely duplicates for user review
      ↓
[7] render tickets        ← see templates/ticket.{en,zh}.md
    • title / description / acceptance / owner / deadline / priority
      ↓
[8] dry-run preview       ← HARD RULE: see workflows/dry-run-first.md
    • default backend: Markdown (zero side-effect)
    • Linear/GitHub/Jira only on explicit user confirmation
```

## Output mode — choose a backend

See [backends/](backends/) for the full list. Summary:

| Backend | Side effect | Best for | File |
|---|---|---|---|
| **Markdown** (default) | None | Drafts, review, exporting later | [backends/markdown.md](backends/markdown.md) |
| **Linear** | Creates issues | Linear-using teams | [backends/linear.md](backends/linear.md) |
| **GitHub Issues** | Creates issues | OSS / GitHub-native teams | [backends/github-issues.md](backends/github-issues.md) |
| **Jira** | Creates tickets | Enterprise with Jira | [backends/jira.md](backends/jira.md) |
| **Asana** | Creates tasks | Asana-using teams with custom fields | [backends/asana.md](backends/asana.md) |
| **ClickUp** | Creates tasks | Teams that use ClickUp's list-status model | [backends/clickup.md](backends/clickup.md) |
| **Trello** | Creates cards | Kanban-heavy teams | [backends/trello.md](backends/trello.md) |

Backend selection logic: see [backends/backend-selection.md](backends/backend-selection.md).

## Hard rules

### 1. Default backend is Markdown

Writing to a shared system (Linear/GitHub/Jira) is a side-effect that affects multiple people. **Never** write to a shared system without explicit user confirmation. See [workflows/dry-run-first.md](workflows/dry-run-first.md).

### 2. Deduplicate before creating

Before writing a new ticket to any backend, check for fuzzy-matched existing tickets in that backend. If a likely duplicate exists, flag it and let the user decide: update existing? skip? create anyway? See [workflows/dedup-check.md](workflows/dedup-check.md).

### 3. Owner resolution is interactive once, then cached

Unknown nicknames ("小王", "Alex-but-which-one") prompt the user once. Answer stored in `config/owners.yaml` (project-level) so future runs don't re-ask. See [workflows/owner-mapping.md](workflows/owner-mapping.md).

### 4. Relative dates resolve to absolute

"Next Wednesday" / "下周三" / "春节前" / "Q2" all get converted to absolute ISO dates based on the current date. The absolute date appears in the ticket description alongside the original phrasing, so provenance is preserved.

### 5. Chinese and English are first-class

Not "English with Chinese fallback." Symmetric format support:

- English-speaking world: [parsers/western-tools.md](parsers/western-tools.md) covers Zoom, Google Meet, Microsoft Teams, Webex, Otter.ai, Fathom, Grain, Fireflies.ai, Granola, tl;dv, Read AI, Supernormal, Krisp, Sembly AI, Notion, Google Docs, Confluence, Obsidian, Logseq, Roam, OneNote, Evernote, Coda, Bear, Slack, Discord, Teams chat, Mattermost, Matrix/Element.
- Chinese-speaking world: [parsers/chinese-specific.md](parsers/chinese-specific.md) covers Feishu, Tencent Meeting, DingTalk — with dedicated handling of colloquial / subject-omitted / mixed-language patterns.

### 6. AI-generated summaries are verified, not trusted

Outputs from AI note-takers (Otter, Fathom, Grain, Fireflies, Gemini, Copilot, etc.) occasionally invent action items or mis-attribute speakers. When the source is a known AI tool, the skill flags each extracted item with `source: ai-summary`, lowers the confidence of items that don't have a matching commitment in the transcript, and surfaces uncertain items for user review before writing to a backend. See [parsers/western-tools.md#e4](parsers/western-tools.md) section E.4.

## Output language

Match the input by default:
- English notes → English tickets
- Chinese notes → Chinese tickets
- Mixed notes → ask user which language the tickets should be in (they often differ from meeting language — e.g., Chinese meeting but English-speaking ticket consumers)

## Typical workflow

1. User provides meeting notes (pasted or file path)
2. Skill detects language, parses, classifies, resolves owners, parses dates
3. Skill produces Markdown preview — shows what tickets *would* be created
4. User reviews, adjusts, approves
5. If Markdown-only → write to a `tickets.md` file in the project
6. If a live backend → **deduplicate check first**, then prompt for approval, then create

## Output format

Every run produces this structure:

```
📋 notes2tickets — Dry Run Preview
Notes language: en | zh | mixed
Detected backend: markdown (default)
Items extracted: 7
Classification: 4 feature, 2 bug, 1 decision-log

Tickets:

┌───┬───────────────────────┬────────────┬──────────────┬──────┬──────────┐
│ # │ Title                 │ Owner      │ Deadline     │ Kind │ Priority │
├───┼───────────────────────┼────────────┼──────────────┼──────┼──────────┤
│ 1 │ Add rate-limit on...  │ @alice     │ 2026-04-25   │ feat │ P1       │
│ 2 │ Fix timezone bug in...│ @bob       │ asap         │ bug  │ P0       │
│ ... │                     │            │              │      │          │
└───┴───────────────────────┴────────────┴──────────────┴──────┴──────────┘

Unresolved owners:
  "小王" → which of: wang.xiaoming@co.com, xwang@co.com, ... ?

Ambiguous deadlines:
  "尽快" (item #2) — interpreted as "no date, P0 priority"; confirm?

Decisions (logged separately, not tickets):
  1. "Agreed to use PostgreSQL 16 for new services" — 2026-04-18

Full rendered tickets below. Confirm to write:
  [M] write tickets.md (default, no shared-system side effects)
  [L] write to Linear
  [G] write to GitHub Issues
  [J] write to Jira
  [E] edit a specific ticket
  [X] cancel

(Detailed ticket renders follow...)
```

## What I do NOT do

- **Summarize meetings.** I extract action items, not narratives.
- **Take meeting notes.** I process notes that already exist.
- **Transcribe audio.** Separate tooling.
- **Update existing tickets.** I can dedup-detect them and flag for user review, but I don't mutate existing tickets.
- **Post messages to Slack / email / etc.** Ticket creation only.
- **Guess owners.** Unknown names = ask.

## Related skills

- [name-doctor](https://github.com/<user>/name-doctor) — for the refactor tickets you extract
- [excuse-generator](https://github.com/<user>/excuse-generator) — for when a ticket's deadline slips
