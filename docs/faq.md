# FAQ / 常见问题

---

## Q: What backends does notes2tickets support?

Seven first-party: **Markdown** (default, zero-side-effect), **Linear**, **GitHub Issues**, **Jira**, **Asana**, **ClickUp**, **Trello**. See [backends/backend-selection.md](../backends/backend-selection.md) for how to choose.

**支持的后端：** Markdown（默认、无副作用）/ Linear / GitHub Issues / Jira / Asana / ClickUp / Trello 共 7 个。

---

## Q: What input formats are supported?

35+ tools across four categories:

- **Video conferencing:** Zoom, Google Meet, Microsoft Teams, Webex
- **AI note-takers:** Otter.ai, Fathom, Grain, Fireflies, Granola, tl;dv, Read AI, Supernormal, Krisp, Sembly, Zoom AI Companion, Gemini for Meet, Copilot for M365
- **Documents/notes:** Notion, Google Docs, Confluence, Obsidian, Logseq, Roam Research, OneNote, Evernote, Coda, Bear
- **Chat threads:** Slack, Discord, Teams chat, Mattermost, Matrix
- **Chinese tools (一等公民):** 飞书 · 腾讯会议 · 钉钉

See [parsers/western-tools.md](../parsers/western-tools.md) and [parsers/chinese-specific.md](../parsers/chinese-specific.md) for format-specific parsing.

---

## Q: Why is Markdown the default instead of Linear / Jira / etc.?

Because writes to shared systems affect multiple people (notifications, dashboards, sprint views). Markdown is zero-side-effect — perfect for preview. Once the user confirms the preview looks right, they can re-run with a live backend, or just paste the markdown in manually.

**中文：** Markdown 默认是因为往共享系统写会影响多人。Markdown 零副作用，适合先预览。

---

## Q: I approved tickets but some failed to create. What now?

If 3 of 5 creates succeed:
- The 3 that succeeded are already visible in your backend (don't roll those back automatically)
- The 2 that failed: skill reports which + error reason
- Skill offers to retry the failed ones individually

See [workflows/dry-run-first.md](../workflows/dry-run-first.md) → "Mid-batch failure" section.

---

## Q: The skill didn't extract an action item I thought was obvious. Why?

Common reasons:

1. **No clear owner.** "We should fix X" without someone saying "I'll do it" is a wish, not a commitment. The skill surfaces as `?` owner unless you confirm.
2. **Ambiguous commitment verb.** "I'll look at it" is weaker than "I'll fix it by Friday." Skill may flag as LOW confidence.
3. **Phrased as status.** "Alice is working on X" describes current state, not a new commitment. Not extracted as a new ticket.
4. **Spoken but not written.** If you pasted a summary that didn't include the action, the skill can't see it.

If you see something missing, just tell the skill: "also create a ticket for [X], assign to [owner]."

---

## Q: Can the skill update existing tickets?

No — by design. The skill is additive. It flags duplicates and offers to comment on existing tickets (e.g., GitHub issue comments), but never mutates existing tickets' title/description/status/assignee.

If you need ticket updates, use the backend's UI or CLI directly.

**Why:** silent mutations to shared tickets are a trust violation. We'd rather under-deliver than risk corrupting state someone else is tracking.

---

## Q: What happens when I ask to create in Linear but the config doesn't have Linear set up?

The skill asks:

```
linear.default_team is not configured. Options:
  (a) Enter team ID now (one-time, for this session)
  (b) Save to config for future runs
  (c) Fall back to Markdown backend
  (d) Cancel
```

Option (b) is recommended if you'll use Linear regularly. Option (a) is fine for one-off use.

---

## Q: How does dedup handle cross-language titles?

See [workflows/dedup-check.md](../workflows/dedup-check.md) → "Chinese dedup" section. Short version: character-level 2-grams for Chinese, shared technical tokens (e.g. "payment") as bridge between EN and ZH tickets.

---

## Q: AI note-takers sometimes hallucinate action items. How does the skill handle that?

Every AI-sourced item gets cross-referenced against the transcript (if transcript is available):
- Matching commitment in transcript → confidence HIGH
- No clear match → confidence MED, flagged for user review
- Speaker never appeared in transcript → confidence LOW, surfaced as suspect

See [examples/en/04-ai-notetaker-summary.md](../examples/en/04-ai-notetaker-summary.md) for a worked example where Fathom hallucinated an action; skill caught it and user dropped it.

---

## Q: Can I batch-process multiple meetings?

Yes. Point the skill at a directory:

```
> extract action items from all files in ./meeting-notes/2026-04/
```

The skill processes each file sequentially. Each file's tickets and decisions go to the backend under the source file's context. Dedup runs cumulatively so you don't get duplicates across meetings.

---

## Q: How does the skill handle deadlines like "end of sprint"?

Needs `sprint.current_end` in config (see [docs/config-schema.md](config-schema.md)). If config is missing, the skill asks at runtime. Once set, "this sprint" / "next sprint" / "end of sprint" all resolve to absolute dates.

---

## Q: Can I edit a ticket's content before the backend write?

Yes. In the preview:

```
Approve:
  [A] all
  [S] select
  [E] edit specific ticket
  [M] markdown only
  [X] cancel
```

Pick [E]:

```
Which ticket to edit? > 3

Editing ticket 3:
  Title: Evaluate Redis options
  Owner: @carol
  ...
  
What do you want to change? (title / owner / deadline / priority / description)
> title to "Evaluate Redis vs Memcached for session store"

✅ Updated. Returning to batch view.
```

---

## Q: Does the skill support recurring action items?

No automatically. If a weekly meeting produces "Alice reviews the dashboard" every week, the skill creates a new ticket each week. This is by design — use your backend's recurring-task feature if you need that.

Future enhancement: a `recurring: weekly` flag could convert to a Linear / Asana recurring task. Not implemented yet.

---

## Q: How does owner resolution work in a new session?

First time the skill sees a new nickname:

```
Unknown owner: "Alex"

Options:
  (a) Add to .notes2tickets/owners.yaml permanently — recommended
  (b) Session-only (ask again next session)
  (c) Skip this owner (mark as "?")

> a
Email? alex@company.com
Display name? Alex Zhang
Linear handle (optional)? alex-z

✅ Saved.
```

From then on, "Alex" resolves automatically.

---

## Q: What about privacy — owners.yaml has emails and handles

By default, add `.notes2tickets/owners.yaml` to `.gitignore`. If your team wants to share it, check with security/legal first — it may be considered PII depending on jurisdiction.

Alternative: commit `owners.example.yaml` without real data.

---

## Q: Can I use this on personal notes / Obsidian?

Yes. Obsidian → markdown → skill → `tickets.md` in same Obsidian vault. Great for turning your daily note's "Tasks" section into trackable commitments. See [parsers/western-tools.md](../parsers/western-tools.md) section C.4.

---

## Q: Does the skill require internet?

- Markdown backend: **no**, fully offline
- Linear / GitHub / Jira / Asana / ClickUp / Trello: **yes** (API calls)

If you're offline, default to Markdown and write to live backend later.

---

## Q: What happens to decisions vs tickets?

Decisions (things decided, not things to do) go to a separate `decisions-<date>.md` file, not the ticket backend. See [templates/decision-log.md](../templates/decision-log.md) for the format.

Rationale: tickets rot when closed; decisions are historical record that stays searchable.

---

## Q: The skill identified "follow-up" tickets with no clear deliverable. Is that useful?

Yes, for alignment-type work:

- "Alice to confirm with legal about data retention" — deliverable is alignment, not code
- "Bob to schedule review with design" — deliverable is a meeting happening
- "Carol to sync with QA on priorities" — deliverable is a shared understanding

These tickets close when the follow-up happened, even without an artifact. Backends like Linear handle this fine; they just close without a PR link.

---

## Q: Troubleshooting — the skill isn't recognizing my meeting notes format

Check:
1. Does your format match something in [parsers/western-tools.md](../parsers/western-tools.md) or [parsers/chinese-specific.md](../parsers/chinese-specific.md)?
2. If unrecognized, tell the skill explicitly: "this is a [tool] export"
3. Worst case: paste the notes and manually say "these are the action items" — skill will still structure them into tickets

---

## Q: Does the skill work with Slack message pastes?

Yes. See [parsers/western-tools.md](../parsers/western-tools.md) section D.1. Caveat: Slack commitments are informal ("yep I got it"), so confidence defaults to MED. Review before bulk-creating.

---

## Q: Can I plug in a custom backend (e.g., internal tool)?

Yes, but requires contributing a `backends/<your-tool>.md` file. See [backends/markdown.md](../backends/markdown.md) as the simplest template. PRs welcome.

---

## Q: What about action items that belong to multiple people?

"Alice and Bob will pair on the migration" — the skill asks:

```
Item has co-owners "Alice and Bob". Options:
  (a) One ticket, assign Alice, note "pair with Bob"
  (b) Two tickets, one per person
  (c) One ticket, assign both (for backends that allow multiple assignees — ClickUp does, Linear doesn't)
```

Team convention determines the right answer.

---

## Q: How long does processing take?

- Parsing: sub-second for most notes, 1–3 seconds for very long transcripts
- Owner resolution: 2–5 seconds if lookups needed, instant from cache
- Backend dedup query: 1–5 seconds (depends on backend and backlog size)
- Create: 1 second per ticket

A typical 5-ticket meeting → end-to-end in under 30 seconds once you approve.
