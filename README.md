# agent-sop

把 Agent 开发规范做成一个可安装、可自检、跨工具的 SOP：
**一个检查入口 + 50 行项目地图 + 错误→规则账本 + pre-commit 门禁 + 短会话任务卡/交接**。

支持 **Claude Code · Codex · pi**（同一份 `SKILL.md` + 脚本）。

## 安装（一次性，用户级）

```bash
git clone https://github.com/baikx/agent-sop.git
cd agent-sop
./scripts/install.sh
```

`install.sh` 做两件事：

| 工具 | 技能目录 | 全局指令文件 |
|---|---|---|
| pi | `~/.pi/agent/skills/agent-sop`（同时链接 `~/.agents/skills/agent-sop`） | `~/.pi/agent/AGENTS.md` |
| Claude Code | `~/.claude/skills/agent-sop` | `~/.claude/CLAUDE.md` |
| Codex | `~/.codex/skills/agent-sop` | `~/.codex/AGENTS.md` |

- 三个技能目录都是指向本仓库的符号链接（`git pull` 即升级）。
- 三个全局指令文件各追加一段 `agent-sop gate`：进入没有 `.sop/state.json` 的项目时，自动加载 skill 并走初始化流程。

卸载：`./scripts/uninstall.sh`

## 使用

新项目 / 已有仓库，在项目目录里直接对 Agent 说 **"初始化项目"**（或显式调用）：

| 工具 | 显式触发 |
|---|---|
| pi | `/skill:agent-sop` |
| Claude Code | `/agent-sop` |
| Codex | `$agent-sop` 或 @ 提及 agent-sop |

Agent 会：`detect.sh` 探测 → 读已有文档预填 → **最多问 5 个带默认值的问题** → `apply.sh --dry-run` 出 diff → 你确认后写入 → 跑 `verify.sh` / `check-sop.sh` → 汇报。

初始化后项目里会多出：

```
.sop/state.json              初始化状态（存在即视为已接入）
.sop/verify.sh               唯一检查入口：typecheck → lint → test
.sop/check-sop.sh            SOP 合规自检（CI 可跑）
.sop/hooks/pre-commit        门禁模板
ARCHITECTURE.md              ≤50 行项目地图
AGENTS.md                    Agent 指南 + 禁止清单
ERRORS.md                    错误 → 规则账本
docs/task-card.md            需求卡模板（验收标准 = 可运行检查）
docs/handoff.md              三行交接模板
CLAUDE.md                    仅当不存在时创建（@AGENTS.md）
```

## 方法论（9 条 → 产物）

| 原则 | 落地物 |
|---|---|
| Agent 犯过的错从源头避免 | `ERRORS.md` 账本 → lint 规则 / 类型 / 测试 |
| 确定性检查自动执行 | `.sop/verify.sh` + CI |
| 强类型与 lint 约束 | preset 规则（禁 `any`/断言/跨层 import） |
| 严格控制注释 | 文档只写 why 与契约，可机检的都交给 lint |
| 约束融入目录与命名 | `ARCHITECTURE.md` 目录地图 + import 边界规则 |
| pre-commit 拦截 | `.git/hooks/pre-commit` → `.sop/verify.sh` |
| 固定项目地图 ≤50 行 | `ARCHITECTURE.md` + `check-sop.sh` 行数断言 |
| 拆解上下文 | `docs/task-card.md` / `docs/handoff.md`，一需求一短会话 |
| 规范优先于模型 | verify 先于文档，文档防漂移 |

## 脚本

```bash
scripts/install.sh     # 用户级安装（三工具符号链接 + 全局 gate，幂等）
scripts/uninstall.sh   # 卸载
scripts/detect.sh      # 只读探测仓库，输出 key: value 事实
scripts/apply.sh       # 写入项目文件（--dry-run / --force / --hook）
scripts/verify.sh      # 检查入口（node/python/go/rust），可用 .sop/verify.local 覆盖
scripts/check-sop.sh   # SOP 合规自检
scripts/pre-commit     # 门禁 hook
```

## 约定

- 检查入口失败即红灯，不允许通过放宽规则、删测试或跳过 hook 变绿。
- 项目自定义检查优先级：`.sop/verify.local` > `package.json` scripts > 工具默认探测。
- `ARCHITECTURE.md` 超过 50 行即视为失败（`check-sop.sh` 会拦）。

## License

MIT
