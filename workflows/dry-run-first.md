# Hard Rule: Dry-run first / 硬规则：默认 dry-run

No writes to external systems (Linear, GitHub Issues, Jira) happen without an explicit user confirmation step. Markdown preview always comes first.

所有对外部系统（Linear、GitHub Issues、Jira）的写入都必须先有用户明确确认。Markdown 预览永远先行。

---

## Why this rule

Writing to a shared ticketing system is a **shared-state mutation**:

- Other people get notified
- The ticket shows up in queries, dashboards, standup feeds
- Assignees see new work on their lists
- Wrong tickets are visible before you can delete them

Compare to local file writes: if a Markdown file is wrong, no one else notices until you share it. The blast radius is zero.

This asymmetry means the user **must** be able to see what's about to happen before it happens.

---

## The mandated sequence

Every backend invocation follows this sequence. Even when the user specified "create in Linear."

### Step 1: Parse + render to Markdown

Run the full pipeline: extract action items, classify, resolve owners/dates, dedup check, render to the standard Markdown template.

### Step 2: Show preview

Display the rendered Markdown as the "dry run" — this is exactly what would be created (minus backend-specific IDs). Include:

- All tickets with full field detail
- Dedup warnings for each
- Unresolved owners / ambiguous dates as flagged rows
- Summary counts (N tickets, N decisions, N unresolved)

### Step 3: Approval gate

Explicit prompt with default "no":

```
Review the preview above. Proceed to create in Linear?

  [A] Approve all and create in Linear
  [S] Select specific tickets to create (skip others)
  [E] Edit a specific ticket before creating
  [M] Keep as Markdown only (do NOT write to Linear)
  [X] Cancel entirely

Default: M (Markdown only)
```

**Default must be Markdown-only** (or cancel). Never default to writing to the external system.

### Step 4: On approval — backend write

Only after explicit [A] or [S] selection. The skill then:

- Does final dedup check (in case of staleness since Step 1)
- Writes each ticket to the backend
- Collects returned IDs/URLs
- Reports successes and failures

### Step 5: Record what was written

Save a record of what was created to `.notes2tickets/history.log`:

```
2026-04-18 14:32  LIN-2001  created  "Add rate limit to public API"
2026-04-18 14:32  LIN-2002  created  "Fix timezone bug"
2026-04-18 14:32  LIN-2003  created  "Evaluate Redis"
```

This is the audit trail. Useful for: "what did I create from that meeting?" queries, and for rollback if a batch goes wrong.

---

## Exceptions — when dry-run preview can be skipped

**None.** Even if the user says "just do it in Linear, I trust you" — the skill should still show the preview. The cost of a 5-second preview is trivial; the cost of a wrong batch is painful.

The skill may *shorten* the preview in high-trust scenarios:

```
Quick preview (trust mode):
  4 Linear issues to create. Any dups with ENG-4321 (similarity 68%).
  Owners: @alice (2), @bob (1), @carol (1). All resolved.
  Dates: 2 specific, 2 "ASAP" (no date, P0 priority).
  
Approve? [y/N]
```

Shorter than full preview, but still a confirmation step.

---

## What counts as "external write"

| Action | External write? |
|---|---|
| Writing `tickets.md` locally | No — local only |
| Writing `decisions.md` locally | No — local only |
| `gh issue create` | **Yes** — confirmation required |
| Linear API call to create | **Yes** |
| Jira MCP create | **Yes** |
| Linear / Jira search (for dedup) | No — read-only |
| `gh issue list` | No — read-only |
| Posting a Slack message | **Yes** — confirmation required |
| Commenting on an existing ticket | **Yes** — confirmation required |

The rule is "anything that creates visible state for other humans."

---

## Partial approval

User can approve a subset:

```
[S] Select specific tickets to create

Tickets:
  [✓] 1. Add rate limit to public API
  [✓] 2. Fix timezone bug
  [ ] 3. Evaluate Redis    ← excluded (has dup warning)
  [✓] 4. Confirm with legal

Create the 3 selected? [y/N]
```

The skill creates only the selected 3, leaves the 4th out of any backend. The user can re-run on the excluded ones later.

---

## Mid-batch failure

If 3 of 4 creates succeed and the 4th fails:

- Don't roll back the 3 successes (they're already visible; rolling back is another destructive op)
- Report clearly what succeeded and what failed
- Offer to retry the failed one

```
✅ Created 3 of 4:
  LIN-2001  Add rate limit
  LIN-2002  Fix timezone bug
  LIN-2003  Confirm with legal

❌ Failed 1:
  "Evaluate Redis" — Linear error: project not found
  
Retry that one? [y/N]
```

---

## Markdown-only as the final-answer option

When user picks [M] Markdown only (or cancels), the skill still produces `tickets.md` and `decisions.md` locally. The user can later:

- Paste tickets manually into their tracker
- Re-run the skill with a specific backend once ready
- Share the markdown with the team for async review

Markdown output is always the safe fallback.

---

## In Chinese output

```
请查看上方预览。是否在 Linear 创建？

  [A] 批准全部并创建到 Linear
  [S] 选择特定 ticket 创建
  [E] 创建前修改某条
  [M] 保留为 Markdown，不写入 Linear
  [X] 整体取消

默认：M（仅 Markdown）
```

---

## Summary

1. Preview first, always
2. Default answer = "Markdown only" (no external write)
3. Require explicit [A]/[S] for external writes
4. Markdown backend is always safe and always the fallback
5. Record what was written for audit trail

This rule + dedup-check + owner-mapping are the three safety rails of `notes2tickets`.
