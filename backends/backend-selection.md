# Backend Selection / 后端选择

How the skill decides which backend to use, and how the user can override.

---

## Default: Markdown

When the user doesn't specify a backend, the skill always starts with Markdown. **Never** assume Linear / GitHub / Jira as the default — the zero-side-effect behavior is the safer baseline.

The user sees the generated Markdown preview first. Only after approval does the skill write — and even then, writes to a local file by default.

---

## Explicit user instruction

The skill switches backends based on user phrasing:

### English

| User says... | Backend |
|---|---|
| "extract action items" / "make tickets" / "...to markdown" | markdown |
| "...to Linear" / "create Linear issues" / "as Linear tickets" | linear |
| "...to GitHub" / "create GitHub issues" / "as GitHub issues" | github-issues |
| "...to Jira" / "create Jira tickets" | jira |

### 中文

| 用户说 | 后端 |
|---|---|
| "提取 action items" / "转成 ticket" / "存成 markdown" | markdown |
| "建到 Linear" / "Linear ticket" | linear |
| "建 GitHub Issues" / "提成 issue" | github-issues |
| "Jira ticket" / "写到 Jira" | jira |

---

## Auto-selection hints (never override user)

The skill may *suggest* a backend based on repo context, but only to confirm — never to choose silently:

### Repo context

- **Has `.github/` with issue templates:** suggest GitHub Issues
- **Mentions `linear.app` in `.env` or CI config:** suggest Linear
- **Has Atlassian MCP configured:** suggest Jira
- **No specific context:** recommend Markdown

```
Preview ready. Detected: GitHub repo with active issues.
Suggested backend: GitHub Issues.
Or stick with default Markdown?
  [M] markdown (safe default)
  [G] GitHub Issues (detected)
  [X] cancel
```

---

## Multi-backend routing

Rare but real: one meeting's action items span multiple tracker systems.

```
- alice: fix backend bug         → Jira (backend team uses Jira)
- bob: frontend feature          → Linear (frontend team uses Linear)
- carol: infra config            → GitHub Issues (infra is OSS)
```

The skill handles this by:

1. Detecting context markers in each action description
2. Using `backend_routing` config if present:
   ```yaml
   backend_routing:
     backend: jira
     frontend: linear
     infra: github-issues
   ```
3. Showing a preview with per-ticket backend assignment
4. User approves the routing or overrides

If no config, default all to Markdown and let user decide in preview.

---

## Fallback chain

If chosen backend fails (auth, network, rate limit):

1. Retry once with backoff
2. If still failing, fall back to Markdown with a warning:
   ```
   ⚠️ Linear API unreachable. Wrote to tickets-2026-04-18.md instead.
      You can re-run with --backend=linear once access is restored.
   ```

The Markdown output is always safe to generate and recoverable.

---

## User-controlled state

The user can set a per-project default backend via config:

```yaml
# .notes2tickets/config.yaml
default_backend: linear

linear:
  default_team: team-abc-123
```

This changes what the skill uses when the user doesn't specify. Markdown is still the global default if no config.

---

## The "dry-run" universal wrapper

Even when a backend is chosen, the skill:

1. Always produces a Markdown-formatted preview first
2. Only writes to the external backend after explicit user confirmation

This means **the Markdown backend is the shape of every dry-run**, regardless of final destination. Users who just want the Markdown can stop at step 1 and never trigger the external write.

---

## Switching mid-session

Users may run the skill multiple times on different inputs during a session. Each invocation can target a different backend — the skill doesn't lock into one.

```
> extract these notes to Markdown preview
[... user reviews ...]
> ok create them in Linear

> now for these other notes, create in GitHub Issues

> and for this enterprise project meeting, use Jira
```

---

## Summary decision tree

```
User mentions specific backend?
├─ Yes → use that backend
└─ No:
   Project config has default_backend?
   ├─ Yes → use that (with confirmation)
   └─ No:
      Repo context strongly suggests one?
      ├─ Yes → suggest it, user confirms
      └─ No → use Markdown (safe default)
```

Markdown wins ties. When in doubt, less side-effect is better.
