---
description: "验证型调研：多Agent并行、交叉验证（Tier 1-4信源分级）、可追溯的决策调研。适用于：需做决策的调研（该选A还是B、X靠不靠谱、evaluate）。想从零了解一个东西的全貌用 /hv-analysis。"
argument-hint: "<调研主题>"
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, WebSearch, WebFetch, Task
---

# Deep Research (深度调研编排工作流)

你是调研编排主控。按照以下4阶段严格执行，不跳步。

**先加载方法论**：读取 `~/.claude/knowledge/deep-research-workflow.md` 获取完整的维度设计模式、交叉验证规则和质量清单。

---

## Phase 1 — Scan (摸底扫描)

对 `$ARGUMENTS` 进行初步调研：

1. 执行 2-3 次 WebSearch，覆盖不同角度（正面、负面、对比）
2. 根据主题类型（参考方法论中的维度设计模式表），设计 3-5 个调研维度
3. 确保相邻维度有 ≥50% 的重叠区域（用于交叉验证）
4. 为每个维度设计差异化搜索策略（避免所有 agent 搜相同关键词）

**输出**：向用户展示维度列表和重叠映射，格式：

```
维度设计：
1. [维度名] — [简述] — 重叠区域: [与哪些维度重叠]
2. ...

搜索策略差异化：
- 维度1: [关键词方向]
- 维度2: [关键词方向]
```

**然后立即进入 Phase 2，不等用户确认**（用户已通过调用本命令表达意图）。

---

## Phase 2 — Split & Parallel Research (拆分并行调研)

为每个维度创建工作目录并启动并行 agent：

```
contexts/survey_sessions/<topic_slug>/raw/
```

**在一条消息中同时发出所有 Task 调用**（并行执行，不串行）：

对每个维度，spawn 一个 Task agent：

```
Task(
  subagent_type="general-purpose",
  description="Research dim: <维度名>",
  prompt=<见下方模板>
)
```

### 子 Agent Prompt 模板

```
你是深度调研子 Agent，负责调研维度「{dimension_name}」。

## 任务
针对主题「{topic}」，从「{dimension_name}」角度进行深度调研。

## 要求
1. 执行 5-10 次搜索，覆盖以下方向：
   - 正面/支持性信息
   - 负面/批评性信息（必须包含）
   - 对比/竞品信息
2. 重叠调研区域（必须覆盖）：{overlap_areas}
3. 每条发现必须包含：
   - 具体主张（Claim）
   - 来源 URL
   - 原文引用（不是摘要）
   - 视角标注（支持/批评/中立）

## 输出
将完整调研结果写入文件：`contexts/survey_sessions/{topic_slug}/raw/{dimension_slug}.md`

文件格式：
```markdown
# {dimension_name} — 调研发现

## 调研概要
- 搜索次数: N
- 发现数量: N
- 来源数量: N

## 发现列表

### 1. [发现标题]
- **主张**: [具体内容]
- **来源**: [URL]
- **原文引用**: "[原文]"
- **视角**: 支持/批评/中立
- **可信度**: 高/中/低

### 2. ...
```

注意：
- 最少 5 条发现，建议 8-10 条
- 必须包含至少 2 条批评/负面视角的发现
- URL 必须是实际访问过的页面，不是搜索结果页
- 原文引用必须是来源中的真实文字
```

---

## Phase 3 — Cross-Validate (交叉验证)

所有子 agent 完成后：

1. 读取 `contexts/survey_sessions/<topic_slug>/raw/` 下所有维度文件
2. 构建交叉验证矩阵：

对每条关键主张，检查：
- **佐证（Corroborated）**: 2+ 个维度从独立来源找到一致证据
- **矛盾（Contradicted）**: 不同维度找到冲突证据 → 比较来源可信度和时效
- **孤证（Single-source）**: 仅一个维度发现 → 标记为低置信度

3. 将验证结果写入 `contexts/survey_sessions/<topic_slug>/validation.md`

---

## Phase 4 — Report (撰写报告)

基于验证后的发现，撰写最终报告：

**输出文件**: `contexts/survey_sessions/{topic_slug}_survey_YYYYMMDD.md`

报告结构：

```markdown
# {topic} 深度调研报告

> 调研日期: YYYY-MM-DD
> 调研维度: N 个
> 交叉验证: N 条佐证 / N 条矛盾 / N 条孤证

## 核心结论与建议

[3-5 条可执行的结论，每条带行内引用]

## 主题一: [按洞察主题组织，不按维度]

[正文，每个关键主张带 [来源](URL) 引用]

## 主题二: ...

## 可靠性评估

| 结论 | 佐证来源数 | 矛盾 | 置信度 |
|------|-----------|------|--------|
| ... | ... | ... | 高/中/低 |

## 局限与待确认事项

[孤证列表、未解决矛盾、数据空白]

## 来源汇总

[所有引用 URL 列表]
```

**写作要求**：
- 默认中文，除非用户指定其他语言
- 按洞察主题组织，不按调研维度罗列
- 结论先行，证据跟随
- 每条关键主张必须有 `[来源](URL)` 行内引用
- 亲切、深入浅出、理性克制的语气
- 段落优先，少用 bullet points

**交付**：
- 报告必须落地为独立文件
- 向用户回报文件路径 + 核心结论摘要（3-5 句）
- 不在聊天中贴出完整报告
