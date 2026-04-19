# Parser: Chinese-Specific / 中文纪要专用处理

Chinese meeting notes — especially from Feishu (飞书), Tencent Meeting (腾讯会议), DingTalk (钉钉) — have patterns that pure English-trained parsers handle poorly. This file catalogues them and gives the skill guidance.

中文会议纪要 —— 特别是飞书、腾讯会议、钉钉导出的 —— 有很多英文训练出的 parser 处理不好的特征。本文列出这些特征和处理方式。

---

## Pattern 1: Subject omission / 省主语

Chinese leans heavily on implicit subjects when context is clear.

```
讨论了缓存方案。
决定用 LRU。
下周出设计稿。          ← 谁出？
还需要测试团队参与。      ← 谁需要？
```

### Strategy

- If the bullet is under a named person's section → that person is the default subject
- If the bullet follows another bullet with a named subject → carry forward (but flag low confidence)
- If no nearby named subject → owner = `?`, surface to user

### Example

```
王小明：
  - 下周三前完成缓存层设计
  - 跟 QA 对齐测试用例       ← 主语继承：王小明
  
老张：
  - 周四评审                  ← 主语：老张
  - 提前准备 pitch 稿         ← 主语继承：老张
```

The two "主语继承" items inherit from the explicit header above.

---

## Pattern 2: Chinese nickname conventions / 中文昵称

Chinese workplace nicknames follow patterns:

| Pattern | Example | Meaning |
|---|---|---|
| 小 + 姓 | 小王, 小李, 小张 | Junior / familiar form |
| 老 + 姓 | 老王, 老李, 老张 | Senior / respectful form |
| 姓 + 总 | 王总, 李总 | Executive / director title |
| 姓 + 老师 | 王老师 | Teacher / mentor (common in tech companies) |
| 姓 + 哥 / 姐 | 王哥, 李姐 | Informal senior |
| Full name Chinese | 王小明 | Formal |
| Pinyin | xiaoming, wangxm | Sometimes used in Slack-style channels |

**Challenge:** the same person appears as 小王 in one bullet, 王小明 in another, @xiaoming in a third, and Wang Xiaoming in the attendance list. All four must resolve to the same config entry.

### Solution: robust alias matching

The config's `aliases` field must include all these variants:

```yaml
owners:
  wang_xiaoming:
    email: wang.xiaoming@co.com
    display: 王小明
    aliases:
      - "小王"
      - "王小明"
      - "Wang Xiaoming"
      - "xiaoming"
      - "wangxm"
      - "wang.xiaoming"
```

When parsing, normalize before matching (strip whitespace, lowercase Latin parts, fullwidth → halfwidth).

### Handling "小王" ambiguity

"小王" literally just means "young Wang" — there could be 3 people surnamed 王 on the team. If config has multiple Wangs, ask:

```
笔记里提到 "小王"。配置里有多个姓王的：
  (a) 王小明（wang.xiaoming@co.com）
  (b) 王建华（wang.jianhua@co.com）
  (c) 新增
> 
```

---

## Pattern 3: Bullet structures common in 飞书/腾讯会议/钉钉

### 飞书 export format

Feishu exports often look like:

```
# 会议主题
## 参会人
王小明、张磊、李晓

## 会议内容
1. 缓存方案讨论
   - 决定用 LRU
   - 需要改 payment 模块

## 行动项
| 负责人 | 事项 | 截止 |
|--------|------|------|
| 王小明 | 缓存层设计 | 下周三 |
| 张磊   | 部署脚本   | 月底   |
```

Feishu's table format is **clean gold** — structured directly into action items. The skill should look for markdown tables under 行动项 / Action Items and prefer them.

### 腾讯会议 transcript-ish format

Tencent Meeting exports often merge transcribed speech with manual notes:

```
10:15 王小明：我们这周把缓存问题搞定
10:16 张磊：同意，我这边跟一下部署
10:17 王小明：那下周三我出设计稿
10:20 李晓：需要我帮忙吗？
10:20 王小明：你帮我看下 QA 用例就行
```

**Challenge:** this is conversational, not written-up. Commitments ("我出设计稿") must be extracted with speaker context.

**Strategy:** parse lines of form `时间 姓名：内容`. Maintain speaker state. Commit-verbs ("我会", "我来", "我出", "我搞") tied to the line's speaker become action items for that speaker.

### 钉钉 with Chinese-native bulleting

DingTalk often uses:

```
一、本周进展
   1. ...
   2. ...
二、待跟进
   1. 小王跟运维确认资源
   2. 老张准备客户 demo
```

The Chinese numeric sectioning (一、二、三) is equivalent to headings. Treat sections named "待跟进 / 待办 / 行动项 / 下一步" as action-item sections.

---

## Pattern 4: Mixed Chinese / English tech terms

Chinese tech meetings routinely mix:

```
王小明：下周三之前把 API 的 rate limit 加上。
张磊：好的，我来做 monitoring 相关的 dashboard。
```

English tech terms ("rate limit", "monitoring dashboard") appear mid-sentence. The skill must not get confused — these are just nouns in a Chinese sentence. Preserve them verbatim in the rendered ticket title/description.

**Don't translate** tech terms. "Rate limit" in the original should stay "rate limit" in the ticket. Translating to "速率限制" is usually wrong — the team's shared vocabulary is the English term.

---

## Pattern 5: Politeness wrappers / 礼貌前后缀

Chinese notes often wrap real requests in politeness. Extract through the wrapper:

```
"麻烦小王这边跟进一下 Stripe 的问题" 
    → owner: 小王, action: 跟进 Stripe 问题

"希望张磊能尽快确认部署时间表"
    → owner: 张磊, action: 确认部署时间表, priority: P1 (from 尽快)

"建议下周王总定下缓存方案"
    → owner: 王总, action: 定缓存方案, deadline: 下周
    → but note "建议" (suggests) — not a firm commitment. Flag with confidence: MED.
```

**Signal words to watch:**
- "麻烦" / "请" / "有劳" → polite wrapper, extract action
- "希望" / "期望" → weaker commitment, confidence MED
- "建议" / "如果方便" → suggestion, low commitment, confidence LOW or skip
- "必须" / "一定" → firm, confidence HIGH

---

## Pattern 6: Chinese holiday / calendar expressions

See [parsers/deadlines.md](deadlines.md) for the full list. Key items requiring Chinese-specific date computation:

- 春节前 / 春节后 → needs lunar calendar lookup for year
- 国庆前 / 国庆后 → 10-01 ± offset
- 清明前 → current year's Qingming festival (April 4 or 5)
- 端午 / 中秋 → lunar-based

The skill should have access to a lunar-calendar resolver or ask the user to confirm the absolute date for these phrases.

---

## Pattern 7: Decision vs action confusion

Chinese meeting culture often lists **decisions** and **actions** together under "总结" or similar. The skill must distinguish:

```
1. 讨论后决定用 PostgreSQL 16      ← decision (no action)
2. 王小明跟运维申请环境            ← action (needs ticket)
3. 同意 API 版本升级到 v2          ← decision
4. 李晓更新 API 文档                ← action
```

Put decisions in a separate "decision log" section (see [classifiers/category-rubric.md](../classifiers/category-rubric.md)). Don't create tickets for decisions — they're knowledge, not work.

---

## Pattern 8: Speaker attribution ambiguity

In transcripts, the same line may have multiple implied speakers:

```
10:30 王小明：张磊，你这块能不能先做？
10:30 张磊：可以，我来。
```

Action items:
- 王小明 asks 张磊 to handle → 王小明 is the originator, 张磊 is the owner
- Ticket owner = 张磊 (the one who committed)

General rule: **the speaker who says "我来/我做/我跟进" is the owner**, not the one who asked. Look forward in the transcript for the committal response.

---

## Output augmentations

When processing Chinese notes, the skill's preview should:

- Show original Chinese phrasing alongside resolved fields
- Preserve Chinese in the ticket title if the team writes in Chinese (no auto-translation)
- Note ambiguities discovered that English-only parsing would miss ("语气不坚决，信心 MED")

Example preview row:

```
标题：缓存层设计
原文："王小明：下周三前把缓存层设计搞定"
Owner: @wang_xiaoming (王小明)
Deadline: 2026-04-22（原文：下周三前）
Priority: P2（根据时间推断）
Kind: feature
Confidence: HIGH（负责人 + 动词 + 时间 + 范围都明确）
```
