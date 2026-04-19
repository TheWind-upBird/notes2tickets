# Example — 5-minute standup to GitHub Issues

## Input

User pastes this into Claude Code:

```
Standup 2026-04-18 (English team)

Attendees: Alice, Bob, Carol, Dave

Updates:
- Alice: migrating user service to v2 — on track for Friday
- Bob: found a P0 bug in checkout, dropping everything to fix today
- Carol: back from vacation, picking up the Redis eval from last week
- Dave: blocked on design review for the notification redesign

Action items:
- @alice: send Friday demo invite by Wed
- @bob: file a postmortem once checkout bug is fixed
- @carol: decide Redis vs Memcached by next standup
- @dave: ping @ella (design) for review slot this week
- need someone to take the on-call escalation for Friday night — 
  not resolved in standup, Alice will ping channel later
```

User request:

> Turn these into GitHub Issues in our backend repo.

---

## Skill's run

### Step 1: Detect

```
📥 Parsing standup notes
   Language: English
   Source: pasted
   Meeting date: 2026-04-18

Detected backend request: GitHub Issues
   Target repo: (using default from config: company/backend)
```

### Step 2: Extract action items

The skill identifies 5 action items:

```
1. "@alice send Friday demo invite by Wed"
2. "@bob file a postmortem once checkout bug is fixed"  
3. "@carol decide Redis vs Memcached by next standup"
4. "@dave ping @ella for review slot this week"
5. "take on-call escalation for Friday night" (owner unresolved)
```

Updates section (like "Alice on track for Friday") is NOT an action item — it's status. Skill correctly filters these out.

### Step 3: Classify

```
1. alice — demo invite                   → followup (coordinate with people)
2. bob — postmortem                      → followup (write-up after fact)
3. carol — decide Redis vs Memcached     → research (evaluate, outcome = decision)
4. dave — ping ella for slot             → followup (scheduling coordination)
5. on-call escalation (unresolved)       → flagged — no owner, skill asks
```

### Step 4: Resolve owners

```
Owner resolution:
  @alice → alice@company.com ✓ (from owners.yaml)
  @bob → bob@company.com ✓
  @carol → carol@company.com ✓
  @dave → dave@company.com ✓
  @ella → ⚠️ not in owners.yaml
  
Prompt: "@ella" is new. What's her info?
  (a) Add permanently
  (b) Session only
  (c) Leave as @? for now
  
> (a)
  email? ella@company.com
  display? Ella (Design)
  github? ella-design
  
✅ Saved @ella → ella@company.com
```

Note: @ella isn't an owner of an action item — she's mentioned as a coordination target in Dave's item. But the skill still needs to know her for proper mention formatting.

### Step 5: Parse deadlines

```
Item 1: "by Wed" → 2026-04-22 (next Wednesday)
Item 2: "once checkout bug is fixed" → no deadline (dependency-conditional)
Item 3: "by next standup" → 2026-04-20 (assumed next standup date)
Item 4: "this week" → 2026-04-20 (EOW Friday)
Item 5: "Friday night" → 2026-04-19 (this Friday)
```

### Step 6: Dedup against existing open issues

```
Querying github: company/backend ...
Fetched 43 open issues.

Fuzzy matches:
  "decide Redis vs Memcached" ↔ #2301 "Evaluate Redis caching" 
      (similarity: 68%, assigned @carol, age: 14 days)
      → MED flag. Possibly the same eval Carol started before vacation.
```

### Step 7: Preview

```
📋 Preview — would create 4 GitHub issues in company/backend

┌───┬──────────────────────────────┬─────────┬────────────┬──────┬──────────┐
│ # │ Title                         │ Owner   │ Due        │ Kind │ Priority │
├───┼──────────────────────────────┼─────────┼────────────┼──────┼──────────┤
│ 1 │ Send Friday demo invite       │ @alice  │ 2026-04-22 │ f.up │ P2       │
│ 2 │ Write checkout postmortem     │ @bob    │ (conditional) │ f.up │ P1    │
│ 3 │ Decide Redis vs Memcached     │ @carol  │ 2026-04-20 │ res. │ P2       │
│ 4 │ Ping ella for notification    │ @dave   │ 2026-04-20 │ f.up │ P2       │
│   │   redesign review             │         │            │      │          │
└───┴──────────────────────────────┴─────────┴────────────┴──────┴──────────┘

Flags:
  ⚠️ Item #3 may duplicate issue #2301 "Evaluate Redis caching" 
     (68% similarity, open 14d, @carol assigned)
     → Suggest: skip creating; comment on #2301 with new deadline

Unresolved:
  ⚠️ Item #5 "On-call escalation for Friday night" — no owner
     Alice will ping channel later per notes. Skill suggests:
     → Skip creating now; Alice can manually create when resolved
     → Or: create with owner=unassigned for triage

Approve:
  [A] Approve all and create (will create 4, skip #5, flag #3 for merge)
  [S] Select specific tickets to create
  [M] Keep as markdown only — don't write to GitHub
  [X] Cancel
```

### Step 8: User choice

```
> S

Select which to create:
  [✓] 1. Send Friday demo invite
  [✓] 2. Write checkout postmortem
  [ ] 3. Decide Redis vs Memcached  ← comment on #2301 instead
  [✓] 4. Ping ella for review slot
  [ ] 5. On-call escalation         ← skip for now

For item #3: add comment to #2301 instead of creating new?
> yes. comment: "Revisited in standup 2026-04-18 — Carol to decide by 
  2026-04-20. Next standup."

Proceed? [Y/n] > y
```

### Step 9: Backend execution

```
→ gh issue create --repo company/backend --title "Send Friday demo invite" ...
  ✅ Created: #2345

→ gh issue create --repo company/backend --title "Write checkout postmortem" ...
  ✅ Created: #2346

→ gh issue comment 2301 --repo company/backend --body "Revisited in standup..."
  ✅ Comment added

→ gh issue create --repo company/backend --title "Ping ella for notification redesign review" ...
  ✅ Created: #2347

✅ Done. 3 issues created, 1 existing issue commented.

Links:
  https://github.com/company/backend/issues/2345
  https://github.com/company/backend/issues/2346
  https://github.com/company/backend/issues/2301 (commented)
  https://github.com/company/backend/issues/2347

Not created (per your choice):
  #5 On-call escalation — Alice handling manually
```

---

## Key observations

1. **Updates vs action items.** The skill correctly distinguishes "Alice on track" (status) from "Alice: send Friday demo invite" (action).

2. **Unresolved owner handled gracefully.** Item #5 wasn't forced — the skill recognized "unresolved in standup" and offered appropriate handling.

3. **Existing ticket surfaced as dedup.** Item #3 avoided creating a duplicate of #2301. Instead, comment on existing — the right move.

4. **New person in notes prompts cleanly.** @ella was added to owners.yaml once, won't ask again.

5. **Conditional deadline preserved.** Bob's postmortem is "once checkout bug is fixed" — that dependency is in the ticket description rather than a false ISO date.
