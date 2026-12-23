---
name: agent-sop
description: Initialize or onboard a repository to the Agent SOP — single check entry (typecheck/lint/test), <=50-line ARCHITECTURE.md, ERRORS.md rule ledger, pre-commit hook, task-card/handoff session flow. Use when starting a new project, onboarding an existing repo, installing the SOP, or when `.sop/state.json` is missing in a project directory. Triggers include "初始化项目", "新项目", "接入已有仓库", "SOP 初始化", "agent-sop".
---

# agent-sop: 项目初始化

目标：把一个仓库接入 Agent SOP，让 Agent 在约束内工作，而不是靠对话里肉眼调试。

所有脚本都在本 skill 目录下，用绝对路径调用：`$SKILL_DIR/scripts/<name>.sh`
（`$SKILL_DIR` = 本 SKILL.md 所在目录；被安装后通常是 `~/.pi/agent/skills/agent-sop`、`~/.claude/skills/agent-sop` 或 `~/.codex/skills/agent-sop`）。

## 流程（严格按序，先问后写）

### 1. 探测（只读）
```bash
bash "$SKILL_DIR/scripts/detect.sh" "$PWD"
```
输出是 `key: value` 事实清单：技术栈、已有 lint/测试配置、hook、CI、文档、目录结构、规则候选计数。不要自己再满仓库翻文件。

### 2. 读已有文档，预填草稿
读 `README.md`、`ARCHITECTURE.md`（若存在）、`AGENTS.md`、`CLAUDE.md`、lint 配置。
据此在脑内预填下列内容，**能推断的不问用户**：
- 定位（从 README 提一句）
- 目录地图与依赖方向（从结构 + import 推断）
- 不变量（从类型定义、校验代码里提 2–3 条候选）
- 禁区（从 CI 配置、迁移目录、生成文件里提候选）
- 首批 3 条规则（从候选计数：any / @ts-ignore / eslint-disable / 跨层 import）

### 3. 与用户确认（最多 5 个问题，每题必须有默认值）
把预填结果一次性展示给用户，只问推断不出的缺口，例如：

```
探测到：<stack>，已有 <lint/test>，CI <有/无 verify>，pre-commit <有/无>。
拟写 ARCHITECTURE.md（<n> 行）：
  定位：<一句>
  不变量：<候选>（请确认/删改）
  禁区：<候选>（请补 1–2 条）
待你决定：① 是否安装 pre-commit hook ② 是否加 CI 的 verify job ③ 首批规则选哪几条
```

新项目：从空模板问起（技术栈、定位、不变量、首批规则、是否装 hook）。
已有仓库：只问缺口；**已存在的 ARCHITECTURE.md/AGENTS.md/CLAUDE.md/ERRORS.md 必须合并而不是覆盖**（先给 diff，等用户同意）。

### 4. 写入（先 dry-run）
```bash
bash "$SKILL_DIR/scripts/apply.sh" --dry-run
# 用户确认后：
bash "$SKILL_DIR/scripts/apply.sh"            # 安装 hook 时加 --hook
```
随后用编辑工具把用户确认的内容填进 `ARCHITECTURE.md`（**≤50 行**，超了删到 50 以内）、`AGENTS.md` 的禁区/反例清单、`ERRORS.md` 的规则表。
把探测到的技术栈与用户选择更新进 `.sop/state.json`（保留 `sop_version`/`created`）。

### 5. 验证
```bash
bash .sop/verify.sh        # 全绿才算完成
bash .sop/check-sop.sh     # SOP 合规自检
```
`verify.sh` 失败时：把失败输出交给用户，并说明是"仓库原有问题"还是"接入引入的问题"；不要为了让检查通过而放宽规则、跳过 hook 或删测试。
若用户同意加 CI：写 `.github/workflows/agent-sop.yml`，至少包含 `bash .sop/check-sop.sh` 与 `bash .sop/verify.sh` 两步（CI 才是执法，本地 hook 只是快反馈）。

### 6. 汇报
列出：创建/合并了哪些文件、`verify` 结果、用户还需要手工补的项（如 CI secrets、husky/lefthook 集成）。

## 铁律
- **先探测、再提问、后写入**；不允许在用户确认前写任何文件。
- 问题 ≤5 个，每问带默认值。能从仓库推断的不问。
- `ARCHITECTURE.md` 严格 ≤50 行。
- 规则只从真实错误生长：`ERRORS.md` 每条规则要有来源；不能机器判定的写进 `AGENTS.md` 反例清单并标注「无法自动检查」。
- 不覆盖用户已有文件；合并前展示 diff。
- 不新增全局依赖，不修改系统配置；只写项目内文件与（经用户同意的）`.git/hooks/pre-commit`。

## 后续会话（非初始化）
日常不加载本 skill。项目内 `AGENTS.md` + `ARCHITECTURE.md` 已足够；重复犯错时按「升级规则」更新 `ERRORS.md` 与 lint/test。
