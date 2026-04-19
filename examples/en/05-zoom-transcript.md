# Example — Raw Zoom transcript (VTT) to GitHub Issues

Demonstrates parsing a raw WebVTT transcript from Zoom — the hardest case, because there's no structured "Action Items" section. The skill must reconstruct commitments from conversation flow.

---

## Input

User has a Zoom VTT file from a 30-minute architecture discussion:

```
WEBVTT

00:00:02.340 --> 00:00:05.120
<v Alice Chen>Hey everyone, thanks for jumping on. Short one today.

00:00:05.560 --> 00:00:09.080
<v Alice Chen>I want to align on the retry strategy for the payment service.

00:00:10.120 --> 00:00:13.440
<v Bob Smith>Good timing, we've been hitting issues downstream.

00:00:13.800 --> 00:00:18.220
<v Alice Chen>Right, so the question is — exponential backoff or fixed?

00:00:19.000 --> 00:00:23.500
<v Carol Wong>I've looked at the data. Exponential is better for us.

00:00:23.800 --> 00:00:27.600
<v Carol Wong>The downstream is slow-recovery, so hammering it linearly makes it worse.

00:00:28.120 --> 00:00:30.560
<v Bob Smith>Agreed, exponential it is.

00:00:31.000 --> 00:00:34.100
<v Alice Chen>Great. Carol, can you write that up as an ADR?

00:00:34.500 --> 00:00:37.920
<v Carol Wong>Sure, I can have it by Wednesday.

00:00:38.440 --> 00:00:42.340
<v Alice Chen>Perfect. Also — who's going to implement the actual retry logic?

00:00:42.800 --> 00:00:45.120
<v Bob Smith>I'll take that. Probably two days of work.

00:00:45.560 --> 00:00:49.180
<v Alice Chen>OK, so Bob, aim for end of next week?

00:00:49.600 --> 00:00:51.080
<v Bob Smith>Yep, done.

00:00:51.500 --> 00:00:56.240
<v Alice Chen>One more thing — we saw a spike in timeouts yesterday. 
Anyone looking at that?

00:00:56.800 --> 00:01:01.300
<v Carol Wong>Not yet. I can take a look tomorrow morning.

00:01:01.700 --> 00:01:04.080
<v Alice Chen>Great. Let me know if it's related to the retries.

00:01:04.500 --> 00:01:08.880
<v Dave Kumar>Heads up — I'll be out Thursday and Friday, FYI.

00:01:09.300 --> 00:01:11.200
<v Alice Chen>Got it, thanks.

00:01:11.600 --> 00:01:14.400
<v Alice Chen>OK, that's all from me. Thanks team.
```

User request:

> I have a Zoom transcript from a 30-minute arch meeting. Turn it 
> into GitHub Issues for our backend repo.

---

## Skill's run

### Step 1: Format detection

```
🔍 Format detected: Zoom WebVTT transcript
   (WEBVTT header + <v Speaker> prefix + timestamp ranges)

source_tool: zoom-vtt
No "Action Items" section — requires commitment-extraction from flow.
confidence_baseline: needs speaker-level analysis
```

### Step 2: Speaker-aware commitment extraction

The skill parses each caption block and tracks who commits to what. Commitment verbs: "I can", "I'll", "I will", "sure", "yes", "done", "I got it", "I'll take", "aim for".

```
Scanning transcript...

Commitment detected:
  [00:00:34] Carol Wong: "Sure, I can have it by Wednesday"
    → Context (previous): Alice at 00:00:31 asked Carol to write an 
      ADR about exponential backoff.
    → Extracted: Carol will write retry-strategy ADR by Wednesday.

Commitment detected:
  [00:00:42] Bob Smith: "I'll take that"
    → Context: Alice at 00:00:38 asked "who's going to implement 
      the actual retry logic?"
    → Extracted: Bob will implement exponential retry logic.
  [00:00:49] Bob Smith: "Yep, done" (in response to Alice's 
    "aim for end of next week")
    → Extracted deadline: end of next week = 2026-05-01

Commitment detected:
  [00:00:56] Carol Wong: "I can take a look tomorrow morning"
    → Context: Alice at 00:00:51 asked about timeout spike from yesterday.
    → Extracted: Carol will investigate timeout spike. 
      Deadline: "tomorrow morning" = 2026-04-19 morning.

Status mention (not a commitment):
  [00:01:04] Dave Kumar: "Heads up — I'll be out Thursday and Friday"
    → Not an action item. Informational.

Decisions detected:
  [00:00:28] Bob + Carol converge on "exponential backoff over fixed"
    → Logged as D1 decision (rationale in transcript).
```

### Step 3: Build extracted items

```
1. Carol — Write retry-strategy ADR
   Deadline: 2026-04-23 (Wednesday)
   Kind: research (ADR writing)
   Priority: P2 (no urgency signal)
   Evidence: [00:00:31–00:00:34]

2. Bob — Implement exponential retry logic
   Deadline: 2026-05-01 (end of next week)
   Kind: feature
   Priority: P2
   Evidence: [00:00:38–00:00:51]

3. Carol — Investigate timeout spike
   Deadline: 2026-04-19 morning (tomorrow)
   Kind: research (debugging)
   Priority: P1 (recent production signal)
   Evidence: [00:00:51–00:00:56]

Decision:
  D1. Exponential backoff chosen over fixed for payment service retries
      Rationale: downstream is slow-recovery; linear retries worsen it
      Attendees: Alice, Bob, Carol
      Deciding speakers: Carol (proposed), Bob (agreed)
```

### Step 4: Dedup check on GitHub

```
Checking open issues in company/backend...
  43 open, searching for matches...

Possible match found:
  Item #1 "retry-strategy ADR" ↔ issue #3201 "Exponential backoff design"
    similarity: 55% (title tokens "retry" + "strategy" + "ADR" vs 
    "exponential" + "backoff" + "design")
    → MED flag, surface to user
  
No other matches.
```

### Step 5: Preview

```
📋 Preview — would create 3 GitHub issues in company/backend

┌───┬─────────────────────────────────────────┬──────┬──────────────────────┐
│ # │ Title                                    │ Pri  │ Source evidence      │
├───┼─────────────────────────────────────────┼──────┼──────────────────────┤
│ 1 │ Write retry-strategy ADR (exponential)   │ P2   │ [00:00:31–00:00:34]  │
│   │ Owner: @carol-chen                       │      │                      │
│   │ Due: 2026-04-23                          │      │                      │
│   │                                          │      │                      │
│   │ ⚠️ Possible dup of #3201 "Exponential    │      │                      │
│   │    backoff design" — review?             │      │                      │
│   │                                          │      │                      │
│ 2 │ Implement exponential retry logic        │ P2   │ [00:00:38–00:00:51]  │
│   │ Owner: @bob-smith                        │      │                      │
│   │ Due: 2026-05-01                          │      │                      │
│   │                                          │      │                      │
│ 3 │ Investigate yesterday's timeout spike    │ P1   │ [00:00:51–00:00:56]  │
│   │ Owner: @carol-chen                       │      │                      │
│   │ Due: 2026-04-19                          │      │                      │
└───┴─────────────────────────────────────────┴──────┴──────────────────────┘

Decision log (not a ticket):
  D1. Exponential backoff chosen over fixed for payment retries
  
Not included (not a commitment):
  Dave's "I'll be out Thursday and Friday" — informational only.

Backend: GitHub Issues in company/backend
Approve:
  [A] create all 3 + log decision
  [S] select
  [M] markdown only
  [X] cancel
```

### Step 6: User picks [S], excludes item #1 (is the dup)

```
Review:
  [ ] 1. Write retry-strategy ADR  — skip, add comment on #3201 instead
  [✓] 2. Implement exponential retry logic
  [✓] 3. Investigate timeout spike

For item #1 — add comment on #3201 linking this discussion?
> yes

Comment text:
  "Discussed in arch meeting 2026-04-18. Carol will write the ADR 
   by 2026-04-23. Rationale: downstream is slow-recovery; linear 
   retries worsen it."
> looks good
```

### Step 7: Execute

```
→ gh issue comment 3201 --repo company/backend --body "..."
  ✅ Comment added to #3201

→ gh issue create --repo company/backend --title "Implement exponential retry logic" ...
  ✅ Created #3450

→ gh issue create --repo company/backend --title "Investigate yesterday's timeout spike" ...
  ✅ Created #3451

✅ Wrote decisions-2026-04-18.md (1 decision)

Summary:
  2 GitHub issues created
  1 existing issue (#3201) updated with new context
  1 decision archived

Links:
  https://github.com/company/backend/issues/3450
  https://github.com/company/backend/issues/3451
  https://github.com/company/backend/issues/3201 (commented)
```

---

## Key moves in this example

1. **Raw transcript parsing worked.** No "Action Items" section existed. The skill reconstructed commitments from conversation flow using speaker + commitment-verb tracking.

2. **Proposer vs committer distinction.** Alice asked "who's going to implement?" — but Bob said "I'll take that." Bob is the owner, not Alice. This is the fundamental rule in transcript parsing.

3. **Implicit deadlines extracted correctly.** Alice said "aim for end of next week"; Bob said "yep". The commitment deadline is "end of next week" (2026-05-01), not undefined.

4. **Dave's status was not converted to an action.** "I'll be out Thursday and Friday" is informational. The skill correctly recognized the pattern and didn't create a phantom ticket.

5. **Decision logged separately.** The exponential-vs-fixed decision with its rationale is archived. Not a ticket, but recorded.

6. **Dedup avoided a duplicate ADR ticket.** #3201 already existed for this topic. Adding a comment linking the meeting context is the right move, not creating a second one.

7. **Evidence preserved in ticket descriptions.** Every ticket cites the exact transcript timestamps. A future reader can jump to that moment if they want to verify or get richer context.

---

## What this illustrates about Zoom transcripts specifically

Raw Zoom VTT files are the **hardest format** for this skill to handle. AI summarizers (Otter, Fathom, Grain) pre-parse into "Action Items" sections, reducing our work to verification. Raw transcripts require the skill to do both the parsing AND the reconstruction.

**Practical advice:** if you run Zoom with AI Companion enabled (Zoom's own AI summarizer), use its markdown export instead of the raw VTT — it's easier to parse and verify.

**But when you only have the raw VTT**, this flow still works. The commitment-verb detection is what makes it possible.
