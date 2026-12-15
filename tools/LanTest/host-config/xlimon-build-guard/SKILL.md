---
name: xlimon-build-guard
description: Enforce post-edit compile discipline for Xlimon and War3Lib work. Use when editing JASS/Zinc/config in D:/War3/Maps/Xlimon or D:/War3/Library/War3Lib; default Xlimon validation is VERSION_ALPHA vjassc, Xlimon VERSION_UNITTEST runs only on explicit request or _Test.j edits, and War3Lib validation remains VERSION_UNITTEST because War3Lib is validated through unit tests.
---

# Xlimon / War3Lib Build Guard

## 触发和完成标准

修改影响构建的 JASS、Zinc、头文件或编译配置后，验证最终改动。纯阅读、文档或提示词整理不触发编译。使用当前检出的编译入口，每个受影响的目标至少有一次对应最终版本的结果。保留用户指定的验证范围。

- Xlimon 默认 ALPHA。改动 `_Test.j` 时另验相关 UNITTEST 目标。用户指定模式或矩阵时按要求执行。BETA 和 RELEASE 不自动加入。
- War3Lib 用 UNITTEST。两仓都改时分仓验证，切换单测目标后重新编译。检查测试入口是否已正确指向目标，只在需要时临时切换，结束后恢复本次临时修改。
- 命令、锁、并行隔离、返回码及标记见下节。失败时修复任务范围内的原因并复验。仍受外部条件阻塞时报告阻塞和未验证范围，不能把失败或未运行记为通过。
- 编译通过仅说明构建结果。实机测试按 `war3-runtime-test` 的运行与清理规则进行。

## Compile Command

Resolve the active checkout with `git rev-parse --show-toplevel`. Paths below are relative to that checkout, not necessarily the main checkout at `D:/War3/Maps/Xlimon`.

From an Xlimon checkout:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ./script/agent_compile.ps1
```

This defaults to ALPHA + vjassc. Add `-RequireWorktree` for parallel tasks; it rejects the main checkout. Use `-Mode UNITTEST`, `BETA`, or `RELEASE` only when the task requires that mode. The wrapper restores `config/rewave.h` byte-for-byte after normal success/failure and holds an exclusive per-checkout compilation lock. Do not manually switch the mode before calling it. Select and restore the intended UnitTest.h include separately when needed.

Success requires exit code 0, `[vjassc]编译成功`, and `[最终输出]成功`. A forced process termination may prevent finally cleanup; inspect the route before retrying. Do not run manual compile tasks concurrently in the same checkout: they do not participate in the wrapper lock.

For War3Lib validation, invoke the same Xlimon wrapper by its resolved absolute path with `-ProjectPath <active-War3Lib-checkout> -Mode UNITTEST`. Shared-library work must run separately from parallel Xlimon builds unless its dependencies and tools are isolated. The current compiler resolves War3Lib from `War3RootPath/Library/War3Lib`; changing a VS Code path alone does not isolate that dependency.

`--agent-validation` is passed to TaskCompile by the wrapper. It preserves Mock generation but skips shared game INI and WorldEdit registry writes, forces the vjassc validation backend, and keeps incremental caches local. Manual compilation/launch behavior remains unchanged when that flag is absent.

Parallel agents use separate linked worktrees, each with its own config, Output, generated headers, and dependency mirror. They must keep shared War3Lib/tool installations read-only. Run multiple build modes sequentially per worktree. Packaging and game launch remain outside default compile-only validation. When the user requests runtime tests, use the war3-runtime-test skill for LAN execution, evidence and cleanup; do not hand off routine process termination to the user.

## 模式与测试入口

- Xlimon 的 `config/rewave.h` 经 `edit/AllJass.h` 路由到 `edit/config/Main.h` 或 `edit/config/UnitTest.h`。只改路由文件仍默认 ALPHA，除非同时触发其他模式。
- Xlimon 按用户指定或受影响的 `_Test.j` 核对 include。War3Lib 入口为 `Jass/config/UnitTest.h`。多模式在同一检出内串行运行，报告实际检出、目标与恢复结果。
- 涉及编译器行为时核对当前 `Lua/compile/Compiler.lua` 和 `Lua/tasks/TaskCompile.lua`。日常验证以 vjassc 为准。

## Reporting Template

- `Build mode: VERSION_ALPHA|VERSION_UNITTEST|...`
- `Compile: PASS|FAIL|BLOCKED|NOT RUN`
- `Compiler backend: vjassc`
- `If FAIL: first error file/line + fix status`
- `If matrix run: ALPHA PASS/FAIL, UNITTEST PASS/FAIL, RESTORE: done (no recompile)`
