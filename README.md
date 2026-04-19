<h1 align="center">notes2tickets</h1>

<p align="center">
  <i>Meeting notes → structured tickets. Seven backends, bilingual, dry-run by default.</i><br>
  <i>会议纪要 → 结构化 ticket。七种后端，中英对称，默认 dry-run。</i>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/bilingual-EN%20%7C%20ZH-purple">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey">
</p>

---

## What it does

```
notes (paste / file / .vtt)
    ↓  parse action items · classify · resolve owners · resolve dates · dedup
    ↓  preview in Markdown (always)
    ↓  on approval → write to chosen backend
```

## Backends

| Backend | Side effect | Best for |
|---|---|---|
| **Markdown** (default) | None | Drafts, review, manual paste, fallback |
| **Linear** | Creates issues | Linear-using teams |
| **GitHub Issues** | Creates issues | OSS / GitHub-native teams |
| **Jira** | Creates tickets | Enterprise / Atlassian |
| **Asana** | Creates tasks | Asana + custom fields for priority |
| **ClickUp** | Creates tasks | ClickUp's list-status model |
| **Trello** | Creates cards | Kanban-heavy teams |

## Input sources

Video conferencing (Zoom / Google Meet / Teams / Webex) · AI note-takers (Otter, Fathom, Grain, Fireflies, Gemini, Copilot, etc.) · docs (Notion, Google Docs, Confluence, Obsidian, Logseq, Roam, …) · chat (Slack, Discord, Teams, Mattermost) · Chinese tools (飞书 / 腾讯会议 / 钉钉).

EN and ZH are **symmetric** — not one-with-fallback. See [parsers/western-tools.md](parsers/western-tools.md) and [parsers/chinese-specific.md](parsers/chinese-specific.md).

## Three rules it will not break

1. **Dry-run first.** Writing to shared systems requires explicit confirmation. Markdown preview always comes before any external write. See [workflows/dry-run-first.md](workflows/dry-run-first.md).
2. **Dedup before create.** Fuzzy-match against existing tickets. See [workflows/dedup-check.md](workflows/dedup-check.md).
3. **AI summaries are verified, not trusted.** Cross-check every action item against the transcript when available. See [parsers/western-tools.md](parsers/western-tools.md) §E.4.

## Install

```bash
git clone https://github.com/<you>/notes2tickets.git
cd notes2tickets && bash install.sh   # or .\install.ps1
```

## Use

```
> extract action items from this standup   [paste]

> from this Zoom transcript, create Linear tickets in the default team

> 把这份飞书周会纪要提取成 Jira ticket
```

## Configure

One file: [config/owners.example.yaml](config/owners.example.yaml) (copy to `.notes2tickets/owners.yaml`). Full config schema: [docs/config-schema.md](docs/config-schema.md).

## Does NOT do

Summarize meetings · transcribe audio · update existing tickets · post Slack / email. Strictly additive, strictly visible to the user before it touches anything shared.

## Inside

| Path | What |
|---|---|
| [SKILL.md](SKILL.md) | Entry point |
| [parsers/](parsers/) | Action items · deadlines · owners · EN tools · ZH tools |
| [classifiers/](classifiers/) | Category (feature/bug/research/followup/decision) · priority |
| [backends/](backends/) | Per-backend integrations |
| [templates/](templates/) | EN/ZH ticket · decision log |
| [workflows/](workflows/) | Three hard rules |
| [examples/en/](examples/en/), [examples/zh/](examples/zh/) | Worked end-to-end demos |
| [docs/faq.md](docs/faq.md) | 25+ Q&A |

## License

MIT.
