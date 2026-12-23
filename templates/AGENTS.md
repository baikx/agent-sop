# Agent 指南

先读 `ARCHITECTURE.md`（≤50 行），再动手。

## 会话规则
- 一个需求 = 一个分支 = 一个短会话。从 `docs/task-card.md` 复制任务卡，验收标准写成可运行的检查。
- 改完跑 `.sop/verify.sh`，全绿再结束。不要肉眼 debug：把报错原文交给脚本 / Agent。
- 结束前写 `docs/handoff.md`：改了什么 / 没做什么 / 下一步。
- 新会话从 handoff 开始，不要复用旧的长对话。

## 禁止
- 禁止绕过门禁：不得修改、删除或跳过 `.sop/verify.sh`、pre-commit hook 或 CI 检查来让失败消失。
- 不得用 `any`、类型断言、`@ts-ignore` 掩盖类型错误（除非在 `ERRORS.md` 有记录）。
- 不得为了通过检查而弱化断言或删除测试。
- 遇到重复出现的错误：写进 `ERRORS.md`，并把它变成 lint 规则或测试。

## 升级规则（错误账本）
`ERRORS.md` 每条规则必须有 rule id 与来源。能机器判定 → lint / test；不能 → 写在本文件的反例清单并标注「无法自动检查」。
