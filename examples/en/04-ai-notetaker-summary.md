# Example — AI note-taker summary (Fathom → Linear)

Demonstrates parsing a Fathom-style summary, with the extra caution required for AI-sourced action items.

---

## Input

User pastes a Fathom summary:

```markdown
# Meeting with Engineering weekly sync
2026-04-18 · 42 minutes · 4 participants

## Summary
The team discussed rollout of the new auth flow, current payment 
module bugs, and infrastructure cost optimization. Alice led the 
auth discussion. Bob raised two bugs currently in production affecting 
checkout. Carol proposed deferring the cost work to next quarter.

## Highlights
- Auth flow rollout targeted for April 30
- Two checkout bugs: sometimes 502, occasionally wrong totals
- Cost optimization deferred to Q3 per Carol's recommendation

## Action items
- [ ] Alice: finalize auth rollout plan [due Apr 22]
- [ ] Bob: fix 502 on checkout [due EOW]
- [ ] Bob: investigate total-mismatch bug [due next week]
- [ ] Carol: draft Q3 cost plan [due Q3 start]
- [ ] Dave: reach out to billing team about invoice issue [due Fri]

## Transcript
[00:01:23] Alice: Let's kick off. Auth rollout — I think we can hit April 30.
[00:02:11] Bob: On checkout side, we still have the 502 issue intermittently.
[00:04:45] Bob: Also hearing reports that totals are sometimes off by a penny.
[00:09:12] Carol: On costs, I'd recommend we push that to Q3. Too much on our plate.
[00:12:03] Alice: Agreed on Q3.
[00:33:17] Alice: Dave, can you handle the invoice question from finance?
[00:33:42] Dave: Yes, I'll ping billing by Friday.
```

User request:

> turn this Fathom summary into Linear tickets

---

## Skill's run

### Step 1: Format detection

```
🔍 Format detected: Fathom AI summary (based on heading structure + 
   "[due X]" bracketed deadline pattern + "## Transcript" section 
   appended)

source_tool: fathom
confidence_baseline: MED (AI-generated requires verification)
```

### Step 2: Extract from Action Items section + verify against transcript

The `## Action items` section has 5 checkbox items. The skill extracts them AND cross-references against the transcript section:

```
Cross-check:

1. "Alice: finalize auth rollout plan [due Apr 22]"
   Transcript match: [00:01:23] Alice: "Auth rollout — I think we can hit April 30"
   → Verified: Alice is the owner. But note: transcript says target
     "April 30" not "Apr 22". The Fathom summary's date is derived, 
     possibly from "finalize plan by Apr 22 to hit Apr 30 rollout".
   Confidence: MED (date discrepancy — flag to user)

2. "Bob: fix 502 on checkout [due EOW]"
   Transcript match: [00:02:11] Bob raised this. Bob did not explicitly 
     commit "I'll fix it by EOW" — this is AI-inferred.
   Confidence: MED (no explicit Bob commitment; only him raising the issue)

3. "Bob: investigate total-mismatch bug [due next week]"
   Transcript match: [00:04:45] Bob raised the penny-mismatch issue.
     No explicit deadline in transcript.
   Confidence: MED (AI inferred deadline)

4. "Carol: draft Q3 cost plan [due Q3 start]"
   Transcript match: [00:09:12] Carol recommended pushing to Q3.
     She did not commit to "drafting" the Q3 cost plan herself.
   Confidence: LOW ⚠️ — Carol recommended deferral, not plan authorship.
     This may be a Fathom hallucination.

5. "Dave: reach out to billing team [due Fri]"
   Transcript match: [00:33:42] Dave: "Yes, I'll ping billing by Friday"
   → Verified: explicit commitment with explicit deadline.
   Confidence: HIGH ✓
```

### Step 3: Present with confidence flags

```
📋 Preview — Fathom summary, 5 proposed tickets, verified vs transcript

┌───┬────────────────────────────────────┬──────┬─────────┬──────────────────────┐
│ # │ Title                               │Conf. │ Status  │ Note                 │
├───┼────────────────────────────────────┼──────┼─────────┼──────────────────────┤
│ 1 │ Finalize auth rollout plan          │ MED  │ ⚠️ date │ Fathom says Apr 22,  │
│   │ (Alice, due Apr 22)                 │      │ discrep.│ transcript: "Apr 30  │
│   │                                     │      │         │ rollout"             │
│ 2 │ Fix 502 on checkout                 │ MED  │ ⚠️ no   │ Bob raised but didn't│
│   │ (Bob, due EOW = 2026-04-19)         │      │ commit  │ commit to fix EOW    │
│ 3 │ Investigate total-mismatch bug      │ MED  │ ⚠️ no   │ Bob raised issue,    │
│   │ (Bob, due next week)                │      │ deadline│ no explicit deadline │
│ 4 │ Draft Q3 cost plan                  │ LOW  │ ❌ not  │ Carol recommended    │
│   │ (Carol, due Q3 start)               │      │ verified│ deferral, not        │
│   │                                     │      │         │ authorship           │
│ 5 │ Reach out to billing team           │ HIGH │ ✓       │ Dave explicit        │
│   │ (Dave, due 2026-04-19)              │      │         │ commitment           │
└───┴────────────────────────────────────┴──────┴─────────┴──────────────────────┘

⚠️ Fathom is an AI summarizer. Before creating tickets:
   - Item #1: confirm Apr 22 date (may actually be the soft deadline 
     to hit Apr 30 rollout)
   - Items #2, #3: Bob raised issues but the transcript doesn't show 
     him committing to fix them. Was he intended as owner?
   - Item #4: Carol pushed for deferral. Was she also volunteering to 
     draft the plan, or should this be on a different owner?
   - Item #5: ready as-is.

Options:
  [A] Create all 5 anyway (not recommended without clarification)
  [R] Review each flagged item before creating
  [V] Verified only — create only item #5, save others to markdown for review
  [M] All to markdown, nothing to Linear
  [X] Cancel
```

### Step 4: User chooses [R]

```
Reviewing item #1:
  "Finalize auth rollout plan" — Alice
  Fathom says due Apr 22. Transcript says Apr 30 rollout target.
  
  Is Apr 22 correct (intermediate plan deadline)? 
  > Yes, Apr 22 is the plan deadline, Apr 30 is the rollout.
  → marking as VERIFIED, confidence bumps to HIGH.

Reviewing item #2:
  "Fix 502 on checkout" — Bob, due EOW
  Bob raised this but didn't commit a date.
  
  Is Bob the owner for this? Is EOW the right deadline?
  > Yes Bob owns it. But not EOW — this is actually P0, should be today.
  → marking VERIFIED with corrected deadline: 2026-04-18, P0.

Reviewing item #3:
  Bob raised total-mismatch bug.
  
  Is this Bob's work?
  > No, this should go to @carol actually — she owns billing logic.
  → Changed owner to Carol. Confidence HIGH.

Reviewing item #4:
  Carol recommended deferring to Q3. Did she commit to drafting the plan?
  > No, that was AI hallucination. Drop this item.
  → SKIPPED by user.

Item #5 already verified.

Summary of reviewed batch:
  4 items to create (1 dropped as AI hallucination)
  2 with corrected owners/dates
  1 verified as-is
  1 upgraded from MED to HIGH via user confirmation
```

### Step 5: Create in Linear

```
Creating Linear issues in default team...

✅ LIN-6001  Finalize auth rollout plan → @alice (due 2026-04-22, P2)
✅ LIN-6002  Fix 502 on checkout → @bob (due today, P0)
✅ LIN-6003  Investigate total-mismatch bug → @carol (due Apr 25, P1)
✅ LIN-6004  Reach out to billing team about invoice → @dave (due 2026-04-19, P2)

Skipped (hallucinated by Fathom):
  Carol: draft Q3 cost plan — user verified was AI inference, dropped

Summary:
  4 Linear issues created
  1 item dropped as AI hallucination
  1 deadline corrected (item #2 from EOW → today)
  1 owner corrected (item #3 Bob → Carol)
```

---

## Key takeaways

1. **AI summaries are a starting point, not ground truth.** Every item from Fathom/Otter/Grain/Fireflies gets cross-referenced against the transcript when available.

2. **Confidence flagging prevents silent errors.** Item #4 would have created a ticket Carol never agreed to, leading to confusion. Flagging let the user catch it.

3. **Owner corrections are common.** AI misattributed item #3 to Bob (the raiser) when Carol (the owner of that area) is correct. User input fixed this.

4. **Deadline inference is the most common AI error.** Items #1 and #2 had dates Fathom inferred, not ones people actually agreed to. User review caught both.

5. **The verified path is fast.** Item #5 — a clear commitment with a clear deadline — needed no review. The skill moved it straight through.

6. **This workflow is still faster than manual.** 4 tickets created in under 5 minutes with user verification, vs 20+ minutes of copying into Linear by hand and picking assignees.

---

## Tool variants — same approach

The above flow applies equally to other AI summarizers with slightly different formats:

- **Otter.ai summary** — `Action items` section, `<Name> will <verb>` pattern
- **Grain** — `## Next steps` + `## Follow-ups`, same cross-verification
- **Fireflies.ai** — has timestamp back-references `(M:SS)`, making verification even easier
- **Gemini for Meet** — `## Suggested next steps`, treat as MED confidence
- **Copilot for M365** — `## Follow-ups`, often attaches meeting recap to Teams thread

See [parsers/western-tools.md](../../parsers/western-tools.md) sections B.1–B.10 for per-tool format details.
