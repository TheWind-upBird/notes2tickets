# Parser: Western / English-first tools

Mirror of [chinese-specific.md](chinese-specific.md). Four categories, each with its own recognition signals and quirks.

| Category | Strategy |
|---|---|
| A. Video conferencing transcripts | Parse time-stamped speaker lines; commitment speaker = owner |
| B. AI meeting note-takers | Trust the `Action Items` section — but verify against transcript (see rule E) |
| C. Document / note platforms | Markdown-first; respect platform syntax |
| D. Chat threads | Message-by-message; distinguish commitments from banter |

---

## A. Video conferencing

### A.1 Zoom

**`.vtt` (WebVTT closed caption):**
```
00:00:02.340 --> 00:00:05.120
<v Alice Chen>I'll have the prototype by Friday.
```
Speaker in `<v …>`; timestamps `HH:MM:SS.mmm`.

**Chat export:** `HH:MM:SS From <Speaker> : <message>`.

**AI Companion summary** (markdown): action items under `## Next steps`; assignee often in `**bold**` or `(name)` suffix.

### A.2 Google Meet

**Captions:** plain `<Speaker>: <text>` per line.

**Gemini for Meet:** action items under `## Suggested next steps`. Unique to Gemini — if you see that exact phrasing, it's Gemini-generated.

### A.3 Microsoft Teams

**Transcript (.vtt / .docx):** WebVTT same as Zoom, or `HH:MM:SS <Speaker>\n<text>` blocks.

**OneNote-backed meeting notes:** `Action Items` heading with `[ ]` checkbox bullets. Checkbox state is NOT semantic — extract all.

**Copilot recap:** action items under `## Follow-ups`, often `<Speaker> will <action>` with no explicit assignee tag.

### A.4 Webex

**Transcript:** `[HH:MM:SS] <Speaker>: <text>`.

**Webex Assistant summary:** markdown with `## Action Items`.

---

## B. AI note-takers

⚠️ **AI outputs are verified, not trusted.** See rule E below.

### B.1 Otter.ai

**Transcript:** `<Speaker>  HH:MM:SS\n<text>` blocks separated by blank line.

**Summary:** `Action items` section; pattern `<Name> will <verb>` (no explicit assignee tag).

### B.2 Fathom (most parser-friendly)

```
## Action items
- [ ] Alice: draft the migration plan [due Friday]
- [ ] Bob: schedule review [by EOW]
```
Pattern `- [ ] <Name>: <action> [due <date>]`. Followed by `## Transcript`.

### B.3 Fireflies.ai — has timestamp back-references

```
## Action Items
  Alice Chen (2:34) - Draft migration plan by Friday
```
Pattern `<Name> (<M:SS>) - <action>`. Preserve `(M:SS)` in ticket so humans can verify.

### B.4 Others — shorter reference

| Tool | `Action Items` section heading | Format quirk |
|---|---|---|
| **Grain** | `## Next steps` + `## Follow-ups` | Both map to action items |
| **Granola** | `## Action items` under `--- # AI Summary` divider | Raw notes precede AI section; AI side is target |
| **tl;dv** | `✅ Action items` (emoji-prefixed) | `👥 Attendees`, `🗒️ Highlights`, `📝`, `📌` |
| **Read AI** | `## Action items` | Meeting-score section above; skip it |
| **Supernormal** | `📌 Action Items` + `🔑 Key Decisions` separate | Parse both; decisions → decision log |
| **Krisp Notes** | `Action Items` | Transcript-heavy, thin summary |
| **Sembly AI** | `II. Action Items` | Roman-numeral sections |
| **Zoom AI Companion** | `## Next steps` | See A.1 |
| **Gemini for Meet** | `## Suggested next steps` | See A.2 |
| **Copilot for M365** | `## Follow-ups` | See A.3 |

---

## C. Documents / notes

### C.1 Notion

Standard markdown on export. Target headings: `## Action Items`, `## Follow-ups`, `## To-do`, `## Next steps`. Checkbox bullets; `[x]` = done, skip by default. `@mentions` survive as `@Name`.

### C.2 Google Docs

Clean markdown export. Bullet character may be `•` (Gemini-inserted) or `-`; accept both.

### C.3 Confluence

Meeting Notes template has a structured `Action Items` table:
```
| Action | Assignee | Due Date |
|--------|----------|----------|
| Draft migration plan | @Alice | Apr 25 |
```
Most structured format in the list. Parse columns. `@Name` → owners.yaml.

### C.4 Obsidian Tasks plugin

```
- [ ] Alice: draft plan 📅 2026-04-25 ⏫
```
`📅 YYYY-MM-DD` = deadline. `⏫ 🔺 🔼 🔽 ⏬` = priority (highest→lowest).

### C.5 Logseq

```
- TODO [#A] Alice — draft plan DEADLINE: <2026-04-25>
```
`TODO/DOING/DONE/LATER` status. `[#A]/[#B]/[#C]` priority. Skip `DONE` by default.

### C.6 Roam Research

Attribute syntax: `Assignee:: Alice`, `Due:: Apr 25`. `{{[[TODO]]}}` block refs.

### C.7 Others — shorter reference

| Tool | Parsing notes |
|---|---|
| **OneNote** | Template: `Action items:` with `☐ Name: text` bullets. Skip handwritten ink exports. |
| **Evernote** | ENML tags; strip `<en-note>`, parse `<en-todo checked="true">`. Lenient. |
| **Coda** | Table-heavy; parse structured action-item tables. |
| **Bear** | Pure markdown with `#tags`, `- [ ]` checkboxes. |

---

## D. Chat threads

Slack / Discord / Teams chat / Mattermost / Matrix. Common shape: `<Speaker>  HH:MM [AM|PM]\n<message>`.

**Commitment confidence on chat is MED by default.** Informal phrasings ("yep I got it", "sure") are valid but ambiguous — flag for user review.

Per-platform:

| Tool | Format | Handle resolution |
|---|---|---|
| Slack | `<Speaker>  HH:MM AM` | `@user`, `<URL\|text>` links |
| Discord | `<username> — HH:MM AM` | lowercase usernames; `Alice#1234` or `alice_chen` |
| Teams chat | `<Speaker>  HH:MM AM` | same as Slack |
| Mattermost | Slack-compatible | — |
| Matrix / Element | `<timestamp> <@user:server.tld> message` | federated IDs |

---

## E. Rules across all Western sources

### E.1 Universal `Action Items` heading (priority extraction target)

If any of these appear, prefer the structured section:

`## Action Items` · `## Next Steps` · `## Follow-ups` · `## To-do` · `## Tasks` · `## Outcomes` · `## Suggested next steps` (Gemini) · `✅ / 📌 Action Items` (AI tools) · `II. Action Items` (Sembly)

### E.2 Universal `Decisions` heading

Goes to decision log, not tickets: `## Decisions` · `## Key Decisions` · `## Agreed` · `🔑 Key Decisions`. See [classifiers/category-rubric.md](../classifiers/category-rubric.md).

### E.3 Timestamp normalization

`10:23 AM` · `00:00:12` · `00:00:02.340` (VTT) · `[00:00:12]` (Webex) · `(2:34)` (Fireflies) — normalize to a speaker-ordered event stream.

### E.4 AI-summary verification (hard rule)

When `source_tool` is an AI note-taker, for each extracted action:
- If transcript is present: find the matching commitment speaker + verb
- No match → confidence MED, flag for review
- Attributed speaker didn't speak in the meeting → confidence LOW, flag as likely hallucination
- Deadline inferred vs stated → surface the gap to user

AI summaries are a starting point, not ground truth. See [examples/en/04-ai-notetaker-summary.md](../examples/en/04-ai-notetaker-summary.md) for a worked hallucination catch.

### E.5 Speaker-label normalization

`Alice Chen` / `alice@company.com` / `@alice_chen` / `Alice` / `AC` all resolve via [parsers/owners.md](owners.md) alias table. Each person's entry in `owners.yaml` should cover the variants the team's tools produce.

### E.6 Recording-link preservation

If the notes include a recording URL (Otter, Fathom, etc.), preserve it in the ticket's `Related` / `Source` field. Invaluable for later verification.

---

## F. Format sniff order

1. File extension: `.vtt` → Zoom/Teams transcript; `.md` → document; `.txt` → generic.
2. First few lines:
   - `WEBVTT` → WebVTT file
   - `Alice Chen  00:00:02` → Otter
   - `00:00:12 From Alice Chen :` → Zoom chat
   - `- [ ] <Name>: <action> [due …]` + `## Transcript` section → Fathom
   - `<Name> (M:SS) - <action>` → Fireflies
   - `✅ / 📌 / 🗒️` heading prefixes → tl;dv / Supernormal
   - `I. / II. / III.` Roman numeral sections → Sembly
   - `## Suggested next steps` → Gemini for Meet
3. Fallback: ask user which tool generated the notes.
