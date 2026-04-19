# Example — 1-hour design review to Linear

## Input

Meeting notes pasted in:

```markdown
# Design review: cache redesign
2026-04-18, 10:00–11:00 PT

Attendees: Alice, Bob, Carol, Dave, Ella (PM)

## Background
We currently use Memcached for the primary cache but hit memory ceiling 
last month during traffic spikes. Discussion is about moving forward.

## Discussion
Alice presented the proposal. Three options considered:
1. Scale Memcached vertically (more RAM)
2. Switch to Redis with cluster mode
3. Hybrid: Memcached for hot, Redis for sessions

Bob argued that (2) is cleanest. Carol pushed back citing operational 
complexity. Dave pointed out we already have Redis for pub/sub.

## Decisions
- Going with option (3) — hybrid
- Memcached stays for product catalog cache (hot reads, simple TTL)
- Redis (existing cluster, expanded) for session store, 
  rate-limit counters, and pub/sub (no change there)
- Decision: NOT replacing Memcached wholesale. 
  Rationale: migration risk vs. marginal benefit.

## Action items
- Alice to write ADR by next Tuesday
- Bob to benchmark Redis capacity needs (session + rate limit 
  workload) by end of week
- Carol to draft runbook for hybrid operational model (Q2 work, no rush)
- Dave to add memory monitoring dashboards for both caches ASAP 
  (prod already saw one spike this week)
- Ella to update the Q2 roadmap to reflect this work

## Follow-ups / open questions
- Do we need to coordinate with the platform team on Redis capacity? 
  (unclear — will ask)
```

User request: "create tickets in Linear, default team"

---

## Skill's run

### Step 1: Parse

```
Language: English
Meeting: design review (1 hour)
Identified sections: Background, Discussion, Decisions, Action items, Follow-ups
```

The skill knows:
- "Decisions" section → decision-log, not tickets
- "Action items" → tickets
- "Follow-ups / open questions" → may be followup tickets if owner exists

### Step 2: Extract

Action items:
```
1. Alice — write ADR         → deadline: next Tuesday = 2026-04-22
2. Bob — benchmark Redis     → deadline: end of week = 2026-04-19 (Friday)
3. Carol — draft runbook     → deadline: Q2 = 2026-04-01 … 2026-06-30, priority P3
4. Dave — memory monitoring  → ASAP, priority P0 (prod spike seen)
5. Ella — update Q2 roadmap  → no explicit deadline, P2
```

Follow-ups section → one item:
```
6. Someone (?) — coordinate with platform team about Redis capacity
   → owner unresolved, flag
```

Decisions (NOT tickets):
```
D1. Going with hybrid cache (Memcached + Redis)
D2. NOT replacing Memcached wholesale (rationale logged)
```

### Step 3: Classify

```
1. Alice ADR     → feature (writing artifact)    [actually: research-output]
2. Bob benchmark → research (measure capacity)
3. Carol runbook → feature (writing artifact)
4. Dave monitor  → feature (adding monitoring)
5. Ella roadmap  → followup (update doc, align)
6. Platform coordination → followup (but no owner)
```

### Step 4: Resolve owners

All 5 known owners resolve from `owners.yaml`. Ella (PM) has `role: pm` in config.

### Step 5: Parse deadlines + priority

```
1. "next Tuesday" → 2026-04-22, priority P2
2. "end of week" → 2026-04-19, priority P2
3. "Q2, no rush" → 2026-Q2 window, explicit P3 ("no rush")
4. "ASAP, prod spike" → no date, P0
5. no deadline → P2 default
6. (ambiguous, no owner)
```

### Step 6: Dedup

```
Linear team: default team (from config)
Querying 73 open issues...

No close matches for items 1–5.
Item 6 "platform team Redis capacity" has weak similarity to 
issue PLAT-890 "Redis capacity planning" but MED confidence. 
Leave as an open question in the log.
```

### Step 7: Preview

```
📋 Preview — would create 5 Linear issues in default team

┌───┬────────────────────────────────┬─────────┬────────────┬──────┬──────────┐
│ # │ Title                          │ Owner   │ Deadline   │ Kind │ Priority │
├───┼────────────────────────────────┼─────────┼────────────┼──────┼──────────┤
│ 1 │ Write ADR for hybrid cache      │ @alice  │ 2026-04-22 │ res. │ P2       │
│ 2 │ Benchmark Redis capacity        │ @bob    │ 2026-04-19 │ res. │ P2       │
│ 3 │ Draft hybrid cache runbook      │ @carol  │ 2026-Q2    │ feat │ P3       │
│ 4 │ Add memory monitoring for caches│ @dave   │ asap       │ feat │ P0       │
│ 5 │ Update Q2 roadmap (hybrid cache)│ @ella   │ —          │ f.up │ P2       │
└───┴────────────────────────────────┴─────────┴────────────┴──────┴──────────┘

Decisions logged (2, NOT created as issues):
  D1. Going with hybrid cache (Memcached + Redis)
  D2. Not replacing Memcached wholesale
  → will save to decisions-2026-04-18.md

Open questions (NOT tickets, preserved in decisions.md):
  Q1. Do we need to coordinate with platform team on Redis capacity?
      (no owner — keeping as open question for Alice to resolve)

Dedup check: clean
Owner resolution: complete

Approve:
  [A] Approve all and create 5 Linear issues + write decisions.md
  [S] Select
  [M] Markdown only
  [X] Cancel
```

### Step 8: User: [A]

```
Creating Linear issues...

✅ LIN-4501  Write ADR for hybrid cache → @alice (P2, due 2026-04-22)
✅ LIN-4502  Benchmark Redis capacity → @bob (P2, due 2026-04-19)
✅ LIN-4503  Draft hybrid cache runbook → @carol (P3, Q2 window)
✅ LIN-4504  Add memory monitoring → @dave (P0, asap)
✅ LIN-4505  Update Q2 roadmap → @ella (P2)

✅ Wrote decisions-2026-04-18.md (2 decisions + 1 open question)

Summary:
  5 Linear issues created
  2 decisions archived
  1 open question deferred to Alice

Links:
  https://linear.app/acme/issue/LIN-4501
  https://linear.app/acme/issue/LIN-4502
  https://linear.app/acme/issue/LIN-4503
  https://linear.app/acme/issue/LIN-4504
  https://linear.app/acme/issue/LIN-4505

Audit trail: .notes2tickets/history.log
```

---

## Key moves in this example

1. **Decisions extracted separately.** The D1 / D2 decisions went to `decisions.md`, not Linear. That's the right place for them — they're historical record, not work.

2. **Open question preserved without forcing a ticket.** The unresolved "platform team coordination?" is logged but doesn't become a ticket (no owner, no commitment). Future Alice can either resolve and create a ticket, or just keep it as a question.

3. **Q2 date window preserved.** Carol's runbook has a date window `2026-Q2` rather than a single ISO date. Some backends (Linear, Jira) support due-date ranges; otherwise it becomes a text note.

4. **P0 on monitoring is correct** — "prod already saw one spike this week" is a real urgency signal. The skill rightly elevated this to P0 even without explicit "P0" wording.

5. **Rationale captured in decisions.** The "why" of choosing hybrid is recorded, not just "we chose hybrid." Future engineers reading `decisions-2026-04-18.md` understand the tradeoff.
