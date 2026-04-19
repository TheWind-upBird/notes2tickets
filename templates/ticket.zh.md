# Ticket 模板（中文）

skill 为每个 action item 填充的标准结构。所有后端共用 —— 各后端 renderer 再映射到自己系统的具体字段。

---

## 模板

```markdown
## {标题}

**类别：** {feature | bug | research | followup}
**负责人：** {owner_email}（{owner_display}）
**优先级：** {P0 | P1 | P2 | P3 | P4}
**截止：** {iso_date}（原文："{deadline_raw}"）
**标签：** {逗号分隔标签}

### 上下文

{meeting_date} 会议：

> {笔记里的相关原文}

{如有补充上下文}

### 验收标准

- {标准 1}
- {标准 2}
- ...

### 相关

- 原始纪要：{链接或路径}
- 相关 ticket：{若有去重匹配}
```

---

## 各字段规范

### `标题`

- 尽量用动词开头："加..."、"修..."、"调研..."、"确认..."
- ≤ 80 字符
- 包含主对象："修 weekly dashboard 的时区 bug" 好过 "修 bug"
- 不要在标题里带会议引用前缀 —— 不要写 "2026-04-18 会议：..."，那个放到 "上下文" 里

**好的标题：**
- "给公共 API 加 rate limit"
- "修周报 dashboard 的时区问题"
- "调研 P99 延迟漂移"
- "跟法务确认数据保留政策"

**不好的标题：**
- "API"（无动词、无主对象）
- "修一下那个 bug"（太泛化）
- "会议里说的 Alice 看看缓存"（元信息混到标题）

### `负责人`

永远以标准形式显示：`邮箱 (显示名)`。后端再映射到具体字段（Linear user ID、GitHub username、Jira accountId）。预览时如未解析，显示为 `?<原始名>`，用户必须在写入之前解决。

### `优先级`

来自 [classifiers/priority-heuristics.md](../classifiers/priority-heuristics.md)。后端各自映射到自己的优先级体系。

### `截止`

绝对日期 + 原文同在：
```
截止：2026-04-25（原文："下周三"）
```

无截止：
```
截止：无
```

### `标签`

来自：
- 动作的领域（`api`、`frontend`、`auth` ...）
- 类别（`feature`、`bug`，有些后端映射成 label）
- 笔记里的显式 hashtag

### `上下文`

**原文引用相关段落**。这一段极关键，因为：
- ticket 读者可以追溯到原始讨论
- 保留了 ticket 标题掩盖的歧义
- 正确归属决策来源

引用应该是**承载完整上下文的最短片段**。如果动作在单条 bullet 里说完了，就一条。如果是来回讨论出来的，引用关键对话。

### `验收标准`

只在笔记给了明确标准时包含。**不要编**。如果笔记只说 "小王加一下 rate limit"，验收标准区域可以是：

```
### 验收标准
（会议未明确，待讨论）
```

这比编一个看起来合理的标准更好。

### `相关`

- 链接到原纪要文件或 URL
- 如果去重检查找到可能的重复，列出并附相似度
- 如果会议提到相关倡议，也链上

---

## 不同类别的变体

每个 `kind` 稍微变化模板：

### `feature` —— 默认模板（上面）

### `bug`

增加：

```markdown
### 复现步骤
（如果笔记里写了）

### 预期 vs 实际
（如果描述了）

### 影响面
（优先级启发式 —— 影响用户数、是否阻塞）
```

### `research`

用 "待回答的问题" 替换 "验收标准"：

```markdown
### 待回答的问题

- {q1}
- {q2}

### 产出形式

一份简短的文档 / 评论 / ADR，总结调研结果。
```

### `followup`

增加：

```markdown
### 协同对象

- {某人或某团队}

### 要确认的内容

- {具体要核实的事项}
```

---

## 渲染示例

输入 action item：
> "小王下周三前给公共 API 加 rate limit —— 上周看到滥用模式。"

渲染结果：

```markdown
## 给公共 API 加 rate limit

**类别：** feature
**负责人：** wang.xiaoming@company.com（王小明）
**优先级：** P1
**截止：** 2026-04-22（原文："下周三前"）
**标签：** api, rate-limit, security

### 上下文

2026-04-18 会议：

> 小王下周三前给公共 API 加 rate limit —— 上周看到滥用模式。

### 验收标准
（会议未明确具体阈值，待讨论）

### 相关

- 原始纪要：./meeting-notes/2026-04-18.md
- 未找到现有 ticket（去重检查通过）
```

完整、可追溯、诚实地承认会议没说清的地方。

---

## 中英混合场景

中文会议里出现英文技术词是常态：

```
## 给公共 API 加 rate limit 和 backoff 策略
```

**不要翻译** 技术词。"rate limit"、"backoff"、"monitoring"、"dashboard" 等术语保留英文是团队共识。

例外：完整概念有普遍接受的中文翻译时可以用（如 "单元测试" 而非 "unit test"），但技术短语保留。

---

## 多行描述

富文本后端（Jira ADF、GitHub/Linear markdown）按各自格式渲染。skill 从这个中间 markdown 转到各后端：

- **GitHub / Linear：** 直接 markdown
- **Jira：** 通过 renderer 转 ADF
- **Markdown 后端：** 直接 emit

---

## 参见

- [templates/ticket.en.md](ticket.en.md) —— 英文版
- [templates/decision-log.md](decision-log.md) —— 决议（不是 ticket）
- [classifiers/category-rubric.md](../classifiers/category-rubric.md) —— 类别判断
