---
name: zinc-unittest
description: War3Lib 的 Zinc 单元测试流程规范。用于创建或重构 War3Lib 的 Jass/Zinc 单测：`.j + .cfg + _Test.j`、TaskCreateUT.lua、`[chain]` 依赖、UnitTestFramwork.assert 与可检索日志。
---

# Zinc Unit Test Workflow (War3Lib)

运行前先用 `git rev-parse --show-toplevel` 核实当前位于 War3Lib 检出；不跨仓库混用生成脚本（Xlimon 使用本仓 `.codex/skills/zinc-unittest`，LH 按其 `AGENTS.md` 处理）。

## 1. 建立三件套文件

1. 以目标模块 `Xxx.j` 为中心，确认同目录存在 `Xxx.cfg` 与 `Xxx_Test.j`。
2. `Xxx.cfg` 不存在时创建，补齐公开 API 关键词与 `[chain]` 底层依赖（用于递归注入）。
3. 需要物编辅助测试时，按需创建同名扩展文件：`Xxx.w3a`（技能）、`Xxx.w3u`（单位）、`Xxx.w3i`（物品）。

## 2. 生成或刷新 `_Test.j`

1. 运行 `bash .codex/skills/zinc-unittest/scripts/create_ut.sh <Xxx.j>`（调用 `Lua/tasks/TaskCreateUT.lua` 与 `Jass/template/UTTemplate.j`）。
2. 已存在 `_Test.j` 时默认不覆盖，仅更新 `Jass/config/UnitTest.h` 的 include。脚本不可用时再按模板手动补齐占位符。

## 3. 编写测试与隔离恢复

1. 在 `library UTXxx requires Xxx,...` 中拆分 `Test_*` 私有函数，用 `UnitTestAutoTimer` 安排自动测试。
2. 聊天命令入口走 `s1..s10` 或 `-参数`，复用模板函数 `TTestUTXxx*` / `TTestActUTXxx1`。
3. 断言优先 `UnitTestFramwork.assert`（`Boolean/Integer/Real/String`），日志输出优先 `Trace(...)`。
4. 覆盖正常、边界、异常与权限分支；模拟时间/权益/存档或临时切换 `UnitTest.h` 入口时，按 [case-isolation.md](references/case-isolation.md) 保存并恢复本次改动，保留已有工作区修改。

## 4. 宏保护、命名与验收

- 业务库内的测试专用代码必须包裹 `#if (CURRENT_BUILD_VERSION != VERSION_RELEASE)`；不使用 `_` 开头标识符；测试名带模块前缀。
- 验收：`Xxx.cfg` 覆盖公开能力与 `[chain]`；`_Test.j` 独立触发核心断言且日志可定位；可选 `.w3a/.w3u/.w3i` 与步骤匹配。
- 无人值守游戏内测试走 `war3-runtime-test` 技能（自动触发、每端断言与唯一完成标记，OOS 判失败，结束后清理本次房主）。

## References（按需加载）

- `references/ut-file-layout.md`
- `references/assert-trace-pattern.md`
- `references/case-isolation.md`
- `references/examples.md`
