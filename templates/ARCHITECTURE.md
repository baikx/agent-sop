# Architecture

<!-- 上限 50 行。只写 Agent 猜不到的东西：目录地图、依赖方向、不变量、命令、禁区。 -->

## 定位
一句话：…

## 目录地图
- `src/domain/` — 纯逻辑，禁止依赖外部 SDK
- `src/api/` — 只能 import domain
- `src/infra/` — 数据库与第三方 SDK，禁止被 domain import

## 数据流
route → service → repo

## 不变量
- （待填）金额一律用整数分
- （待填）ID 使用 branded type

## 命令
- `.sop/verify.sh` — 唯一检查入口（typecheck + lint + test）
- `…` — 启动开发

## 禁区
- （待填）不要修改 migrations 历史文件
- （待填）不得为通过检查而放宽规则或跳过 hook
