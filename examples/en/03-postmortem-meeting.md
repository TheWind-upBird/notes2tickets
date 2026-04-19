# Example — Postmortem meeting notes to mixed backends

## Input

```
# Postmortem: payment API outage 2026-04-15

Participants: Alice (oncall), Bob (platform), Carol (on-call comms), 
              Dave (SRE), Ella (engineering manager)

## Incident summary
From 14:02–14:47 PT on 2026-04-15, the /payment/process endpoint 
returned 5xx for ~40% of requests. Root cause: a deploy landed a 
config change that made the connection pool size 10x smaller than 
intended.

## Timeline
(...omitted...)

## Root cause
Config value was stringly-typed in the values.yaml and a typo in a 
string ("100" → "10") slipped through code review. Existing tests 
didn't cover pool-size bounds.

## Remediation action items
- Bob: add schema validation to values.yaml to catch out-of-bound 
  integers at CI time (P0, this sprint)
- Dave: add smoke test verifying min pool size after deploy 
  (P0, this week)
- Alice: update runbook with "how to check pool size" steps 
  (P1, next sprint)
- Carol: coordinate post-incident customer comms (followup with 
  support team today)
- Ella: raise the stringly-typed config issue at next eng all-hands 
  (P3, next all-hands is Apr 25)

## Decisions
- Going forward, all values.yaml changes require a dedicated CI job
- Decided against rolling back to older deploy: the regression was 
  isolated and forward-fixing was faster

## Follow-up questions
- Should we invest in a typed config DSL? (deferred to next quarter)
- Do we need SLO revision given the severity? (Ella to bring to leadership)
```

User request: "create tickets — Bob/Dave's items go to our infra repo on GitHub, the rest go to Linear"

---

## Skill's run

This is a **multi-backend** routing scenario.

### Step 1: Parse + classify

5 action items:

```
1. Bob — schema validation for values.yaml (bug / process / preventive)
2. Dave — smoke test for pool size       (bug / preventive)
3. Alice — update runbook                (feature / followup — doc update)
4. Carol — customer comms coord          (followup — align with support)
5. Ella — raise at all-hands             (followup — meeting contribution)
```

Classification note: items 1 and 2 are **technically "features"** (adding new checks) but they exist *because* of a bug. The skill labels them `feature` but tags them `post-incident` / `related-to:payment-outage-2026-04-15`.

### Step 2: Routing inference

The skill looks for backend signals:

```
User said: "Bob/Dave → infra repo on GitHub, rest → Linear"

Routing plan:
  Item 1 (Bob):   GitHub company/infra
  Item 2 (Dave):  GitHub company/infra
  Item 3 (Alice): Linear (default team)
  Item 4 (Carol): Linear (default team)
  Item 5 (Ella):  Linear (default team)
```

### Step 3: Owners, deadlines, dedup

All resolved from `owners.yaml`. Deadlines:

```
1. "this sprint" → end of current sprint (need sprint end date from config) → flagged for user if no date
2. "this week" → 2026-04-19
3. "next sprint" → next sprint dates (from config or ask)
4. "today" → 2026-04-18
5. "Apr 25" → 2026-04-25
```

For sprint-based deadlines, skill asks:

```
Current sprint ends: (I don't have this info)
What's your current sprint end date? 
  > 2026-04-25

OK — I'll use 2026-04-25 for "this sprint" deadlines and 2026-05-09 
for "next sprint" (assuming 2-week sprints).
```

(Alternatively, user pre-populates `.notes2tickets/config.yaml` with sprint calendar.)

Dedup:

```
Linear (default team): clean
GitHub company/infra: clean
```

### Step 4: Preview

```
📋 Preview — multi-backend create

=== GitHub (company/infra) — 2 issues ===

┌───┬─────────────────────────────────────┬────────┬────────────┬──────┬─────┐
│ # │ Title                                │ Owner  │ Deadline   │ Kind │ Pri │
├───┼─────────────────────────────────────┼────────┼────────────┼──────┼─────┤
│ 1 │ Add schema validation to values.yaml │ @bob   │ 2026-04-25 │ feat │ P0  │
│ 2 │ Add smoke test for min pool size     │ @dave  │ 2026-04-19 │ feat │ P0  │
└───┴─────────────────────────────────────┴────────┴────────────┴──────┴─────┘

=== Linear (default team) — 3 issues ===

┌───┬──────────────────────────────────────┬────────┬────────────┬──────┬─────┐
│ # │ Title                                 │ Owner  │ Deadline   │ Kind │ Pri │
├───┼──────────────────────────────────────┼────────┼────────────┼──────┼─────┤
│ 3 │ Update oncall runbook (pool size)     │ @alice │ 2026-05-09 │ feat │ P1  │
│ 4 │ Coordinate post-incident customer comms│ @carol │ 2026-04-18 │ f.up │ P1 │
│ 5 │ Raise stringly-typed config at all-hands │ @ella │ 2026-04-25 │ f.up │ P3 │
└───┴──────────────────────────────────────┴────────┴────────────┴──────┴─────┘

All tickets will be tagged: post-incident, related:payment-outage-2026-04-15

Decisions (NOT tickets):
  D1. All values.yaml changes require dedicated CI job
  D2. Against rollback: forward-fix was faster
  → decisions-2026-04-18.md

Open questions (deferred):
  Q1. Typed config DSL? → next quarter
  Q2. SLO revision? → Ella taking to leadership

Approve:
  [A] All (will create 2 GitHub + 3 Linear)
  [S] Select per-ticket
  [B] Exclude one backend entirely
  [M] Markdown only
  [X] Cancel
```

### Step 5: User: [A]

```
Creating GitHub issues in company/infra...
  ✅ #4501  Add schema validation to values.yaml
  ✅ #4502  Add smoke test for min pool size

Creating Linear issues in default team...
  ✅ LIN-5001  Update oncall runbook
  ✅ LIN-5002  Coordinate post-incident comms
  ✅ LIN-5003  Raise stringly-typed config

✅ Wrote decisions-2026-04-18.md

Cross-references:
  GitHub issues tagged with "related:payment-outage-2026-04-15"
  Linear issues tagged with "post-incident"
  
Summary: 5 issues across 2 backends, 2 decisions logged.
```

---

## Key moves

1. **Multi-backend routing.** User's natural language ("Bob/Dave to infra repo, rest to Linear") was parsed into explicit backend assignments.

2. **Sprint deadline resolution.** Skill asked for sprint end date rather than guessing. Could be pre-configured for automation.

3. **Incident context preserved.** All tickets tagged with `related:payment-outage-2026-04-15` so the cluster is findable later when someone asks "what came out of the April 15 outage?"

4. **Decisions separate from tickets.** D1 and D2 went to the decision log — they're historical record, not work. "Dedicated CI job for values.yaml" is a standard the team will reference, not a ticket to close.

5. **Open questions not forced into tickets.** The "typed config DSL" and "SLO revision" questions are preserved as questions, not converted into phantom tickets that would never get closed.

6. **Priority accurately derived.** Items 1 and 2 are P0 (prevent recurrence of a real outage); item 5 is P3 (policy discussion at all-hands is never urgent).
