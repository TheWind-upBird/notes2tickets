# Changelog

All notable changes to notes2tickets will be tracked here. Uses [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) style.

---

## [Unreleased]

### Added
- `backends/asana.md` — Asana backend with GID-based user/project resolution + section routing
- `backends/clickup.md` — ClickUp backend with list-scoped workflow and numeric-priority mapping
- `backends/trello.md` — Trello backend using labels for kind+priority (since Trello has no native priority field)
- `docs/config-schema.md` — complete `.notes2tickets/config.yaml` schema reference with all fields documented
- `docs/faq.md` — 25+ FAQ entries covering backends, parsers, privacy, troubleshooting
- `CHANGELOG.md` — this file

### Changed
- Backend count: 4 → 7 (Markdown + Linear + GitHub Issues + Jira + Asana + ClickUp + Trello)

### Not yet but under consideration
- Notion database backend (different from Notion *page* as a source)
- Airtable backend
- Monday.com backend
- Height backend
- Japanese / Korean meeting-note parsers (first-class)

---

## [0.1.1] — Western tools expansion

### Added
- `parsers/western-tools.md` — parsing rules for 32 Western meeting/note tools: Zoom, Google Meet, Microsoft Teams, Webex, Otter.ai, Fathom, Grain, Fireflies.ai, Granola, tl;dv, Read AI, Supernormal, Krisp, Sembly AI, Notion, Google Docs, Confluence, Obsidian, Logseq, Roam Research, OneNote, Evernote, Coda, Bear, Slack, Discord, MS Teams chat, Mattermost, Matrix/Element
- `examples/en/04-ai-notetaker-summary.md` — Fathom → Linear with AI-hallucination verification
- `examples/en/05-zoom-transcript.md` — raw Zoom VTT → GitHub Issues
- Hard rule #6: AI summaries are verified, not trusted (cross-check against transcript)

### Changed
- SKILL.md description lists all 32 supported tools
- `parsers/action-items.md` adds 10+ new heading triggers + 10+ new patterns (Fathom checkbox, Fireflies timestamps, Sembly Roman numerals, Logseq DEADLINE, Obsidian emoji, Roam `::`, Confluence table)

---

## [0.1.0] — Initial public release

### Added
- Entry point: `SKILL.md`
- 4 parsers: action-items, deadlines, owners, chinese-specific
- 2 classifiers: category-rubric, priority-heuristics
- 4 backends: Markdown (default), Linear, GitHub Issues, Jira
- 3 templates: ticket.en, ticket.zh, decision-log
- 3 workflow hard rules: dry-run-first, dedup-check, owner-mapping
- `config/owners.example.yaml` — sample nickname map
- 6 worked examples (3 EN + 3 ZH) covering standup, design review, postmortem, Feishu 早会, 腾讯会议 周会, 钉钉 需求评审
- Bilingual EN/ZH documentation
- Install scripts for macOS / Linux / Windows
