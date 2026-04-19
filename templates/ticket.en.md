# Ticket Template (English)

Standard shape the skill fills in for each extracted action item. Used across all backends — each backend's renderer maps these fields to its system's specifics.

---

## The template

```markdown
## {title}

**Kind:** {feature | bug | research | followup}
**Owner:** {owner_email} ({owner_display})
**Priority:** {P0 | P1 | P2 | P3 | P4}
**Deadline:** {iso_date} (original: "{deadline_raw}")
**Tags:** {comma-separated labels}

### Context

From meeting on {meeting_date}:

> {relevant_quote_from_notes}

{optional_paragraph_with_extra_context}

### Acceptance criteria

- {criterion_1}
- {criterion_2}
- ...

### Related

- Source notes: {link_or_path}
- Related tickets: {dup_check_matches_if_any}
```

---

## Field-by-field guidance

### `title`

- Starts with a verb when possible: "Add …", "Fix …", "Investigate …", "Confirm …"
- ≤ 80 characters
- Includes primary object: "Fix timezone bug in weekly dashboard" rather than "Fix the bug"
- No meeting-reference prefix — don't write "From 2026-04-18 meeting: ...". That goes in the Context section.

**Good:**
- "Add rate limiting to public API"
- "Fix timezone issue in weekly dashboard"
- "Investigate p99 latency drift"
- "Confirm data retention policy with legal"

**Bad:**
- "API" (no verb, no object)
- "Need to fix the bug" (too vague)
- "From meeting: Alice will look into caching" (metadata in title)

### `owner`

Always resolved to canonical form: `email (display)`. Backends map further (Linear user ID, GitHub username, Jira accountId). If unresolved at preview time, shown as `?<raw_name>` and user must resolve before backend write.

### `priority`

From [classifiers/priority-heuristics.md](../classifiers/priority-heuristics.md). Backends map to their scale.

### `deadline`

Always both absolute and original:
```
Deadline: 2026-04-25 (original: "by next Friday")
```

If no deadline:
```
Deadline: none
```

### `tags`

Derived from:
- The action's domain (`api`, `frontend`, `auth`, ...)
- The kind (`feature`, `bug`) — sometimes mapped to backend label
- Any explicit hashtags in the original notes

### `context`

Quote the relevant passage from the meeting notes verbatim. This is critical because:
- The ticket reader can trace back to the original discussion
- Ambiguity is preserved (the quote may reveal uncertainty the ticket title papers over)
- Attributes the decision properly

The quote should be the *shortest excerpt* that carries the full context. If the action was stated in one bullet, one bullet is enough. If it emerged across a back-and-forth, quote the key exchange.

### `acceptance criteria`

Only include if the meeting notes gave clear acceptance criteria. Don't invent them. If the notes say only "Alice to add rate limiting," the acceptance criteria section can be:

```
### Acceptance criteria
(To be defined — meeting notes did not specify)
```

This is better than inventing plausible-but-fabricated criteria.

### `related`

- Link to source notes file or URL
- If dedup check found potential duplicates, list them with similarity score
- If the meeting discussed a related initiative, link that too

---

## Template variants by kind

Each kind slightly varies the template:

### `feature` — default template (above)

### `bug`

Adds:

```markdown
### Reproduction
(If meeting notes specified steps)

### Expected vs. actual
(If described)

### Impact
(From priority heuristics — users affected, blocker status)
```

### `research`

Replaces "Acceptance criteria" with "Questions to answer":

```markdown
### Questions to answer

- {q1}
- {q2}

### Outcome format

A brief doc / comment / ADR summarizing findings.
```

### `followup`

Adds:

```markdown
### Who to coordinate with

- {person_or_team}

### What to confirm

- {specific_thing_to_verify}
```

---

## Example rendered ticket

Input action item:
> "Alice will add rate limit to the public API by next Friday — we saw abuse patterns last week."

Rendered:

```markdown
## Add rate limit to public API

**Kind:** feature
**Owner:** alice@company.com (@alice)
**Priority:** P1
**Deadline:** 2026-04-25 (original: "by next Friday")
**Tags:** api, rate-limit, security

### Context

From meeting on 2026-04-18:

> Alice will add rate limit to the public API by next Friday — we 
> saw abuse patterns last week.

### Acceptance criteria
(To be defined — meeting notes did not specify specific thresholds)

### Related

- Source notes: ./meeting-notes/2026-04-18.md
- No existing tickets found (dedup check clean)
```

The ticket is complete, traceable, honest about what the meeting didn't specify.

---

## Multi-line description formatting

For rich backends (Jira ADF, GitHub/Linear markdown), the template renders in the backend's native format. The skill converts from this intermediate markdown to each backend's shape:

- **GitHub / Linear:** direct markdown, emit as-is
- **Jira:** convert to ADF via renderer
- **Markdown backend:** emit directly
