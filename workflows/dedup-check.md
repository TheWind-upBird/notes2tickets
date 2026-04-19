# Workflow: Deduplication Check / 去重检查

Before creating any ticket in a backend, query existing open tickets and check for likely duplicates.

在任何后端创建 ticket 之前，先查询已有的 open ticket，检查可能重复。

---

## Why

Meeting participants often forget what's already in the backlog. Action items like "someone should improve the user onboarding flow" often already have existing tickets — sometimes with work in progress.

Creating duplicates:
- Splits the conversation (discussion happens on 2 tickets instead of 1)
- Confuses assignees (which one is real?)
- Wastes time for whoever has to merge / close duplicates

A 5-second dedup check avoids this.

---

## Workflow

### Step 1: Query existing open tickets

Per backend:

| Backend | Query |
|---|---|
| Linear | `lr list --team=<team> --state=open --limit=100` or MCP `list_issues` |
| GitHub | `gh issue list --repo=<repo> --state=open --limit=100 --json number,title,labels` |
| Jira | JQL `project = <key> AND statusCategory != Done` (limit 100) |
| Markdown | Read existing `tickets*.md` in working directory |

For very large backlogs (>100 open), the check can be scoped to the team/project of the proposed ticket, or to the past N days.

### Step 2: Extract comparison tokens

For each existing ticket, extract:

- Title (primary signal)
- Description first sentence (secondary signal)
- Labels/tags (weak signal)

For each proposed new ticket, extract the same.

### Step 3: Compute similarity

Use token-based similarity:

- Tokenize title (strip stopwords)
- Compute Jaccard similarity of token sets
- Threshold: **0.5 token overlap** → possible duplicate; flag for user
- Threshold: **0.7 token overlap** → probable duplicate; strong flag

For Chinese titles, use character-level 2-grams instead of word tokenization (Chinese word segmentation is noisy; n-grams are more robust).

Optional: semantic similarity using embeddings, if the backend/config permits. Not required — token similarity catches 90% of real dups.

### Step 4: Flag in preview

In the dry-run preview:

```
2. [bug/P0] Fix timezone bug in weekly dashboard
     → would assign @bob
     ⚠️ Possible duplicate of LIN-1234 "Dashboard timezone issues" 
         (similarity: 70%; open since 2 days ago, assigned @alice)
         
         Options:
         (a) Skip — don't create; comment on LIN-1234 instead
         (b) Create anyway (distinct enough)
         (c) Update LIN-1234 with info from this meeting
         
         Decide at approval time or tell me now.
```

### Step 5: User decision at approval

When the user hits approve, any flagged dups require per-ticket decision:

- **Skip:** don't create. Optionally add a comment to the existing ticket linking the meeting notes as new context.
- **Create anyway:** the skill creates. Adds a "Related: LIN-1234 (possible parent)" line to the new ticket description.
- **Update existing:** skill refuses to mutate existing ticket silently. Instead, it drafts a suggested comment or update and asks the user to approve posting it.

---

## What counts as a duplicate

### Likely duplicate (flag HIGH)

- Title tokens overlap ≥ 70%
- Same owner
- Same time window (created within the last 30 days)

### Possible duplicate (flag MED)

- Title tokens overlap 50–70%
- Same area (label, tag, or team)
- Similar description

### Probably different (don't flag)

- Title overlap < 50%
- Different owner AND different area
- Existing ticket is old (>90 days) and stalled — new meeting context may be legitimately new

---

## False positive handling

Generic titles collide easily. Examples of frequently-repeated legitimate tickets:

- "Fix flaky tests" — there are 5 of these, each about a different suite
- "Update README" — happens every quarter

Heuristic: if the existing ticket has a very short, generic title AND the proposed ticket has more specific detail, bias toward "not a duplicate."

If the user repeatedly says "it's not a dup" for the same pattern, the skill should learn to suppress those warnings for that tenant/project via session cache.

---

## Chinese dedup

Chinese tickets have the word-segmentation issue. Token-level Jaccard doesn't work cleanly. Use:

- **Character-level 2-grams** for similarity:
  ```
  "修复 payment 模块的超时问题" → ["修复", "复p", "pa", "ay", ...]
  ```
- **Cross-language match:** Chinese tickets may duplicate English ones in mixed teams. Skill can use key technical tokens (Latin) as secondary signal:
  - "Fix payment timeout" vs "修复 payment 模块的超时问题" — both share "payment" and "timeout"
  - Token "payment" appearing in both strongly suggests same topic

### Example

New proposal: "修复 payment 模块在高并发下的超时问题"

Existing open tickets:
- LIN-1001 "Fix payment timeout under load" — similarity via shared token "payment" + semantic match = HIGH flag
- LIN-1002 "修复订单模块超时" — shared "修复" + "超时" = MED flag (but different module — let user decide)

---

## Markdown backend dedup

For the Markdown backend, dedup compares against existing `tickets*.md` files in the directory:

```
Checking for dupes in:
  tickets-2026-04-10.md (5 tickets)
  tickets-2026-04-15.md (3 tickets)
  
Result: 1 possible duplicate in tickets-2026-04-15.md
```

User can choose to merge the new tickets into an existing file or create a new one.

---

## Dedup with closed tickets

Default: dedup only against **open** tickets. Closed tickets might be legitimately re-raised (the fix regressed, or a similar issue).

User can opt-in to closed-ticket dedup:

```
config.yaml:
  dedup:
    include_closed: true
    closed_age_threshold: 90   # only check closed tickets < 90 days old
```

When enabled and a match is found in closed tickets:

```
⚠️ Similar to LIN-999 (closed 14 days ago, "Fix dashboard timezone")
   Was the fix recent enough that this may be a regression?
   
   (a) Create new ticket referencing LIN-999 as related
   (b) Reopen LIN-999 (skill refuses — reopening is user's job)
   (c) Create and mark as regression
```

---

## Dedup rate limiting

Querying backends for dedup is cheap but not free. The skill caches dedup queries for 5 minutes per run, so if the user invokes the skill multiple times in the same session against the same backend, repeated queries are skipped.

---

## What the skill never does

- **Never mutates existing tickets silently.** Even if dedup finds a perfect match, the skill doesn't post comments / change assignee / update description without explicit user approval.
- **Never auto-closes a flagged duplicate.** That's a user decision.
- **Never assumes "high similarity = same ticket."** Threshold flags, doesn't decide.

---

## Summary

1. Query open tickets in target backend
2. Compute similarity for each proposed ticket
3. Flag likely / possible dupes in preview
4. User decides per-ticket: skip, create anyway, or update existing
5. Never mutate existing tickets silently
