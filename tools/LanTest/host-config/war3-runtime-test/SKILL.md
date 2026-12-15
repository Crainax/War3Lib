---
name: war3-runtime-test
description: Warcraft III 游戏内单测、后台 LAN 与 OOS 验证，以及 UI 外观任务的实机截图、看图调整和复验。普通业务走日志断言；仅编译任务无需启动游戏。
---

# Warcraft Runtime Tests

运行前先核对 `D:/War3/tools/LanTest/README.md` 与 `D:/War3/tools/LanTest/pool/README.md` 的最新参数与状态。

## 核心纪律

- 保留无关修改，通过当前检出的工作流选择测试目标并编译/打包，保持编译锁与 worktree 隔离。
- **单机 vs 多人**：人工启动器默认单机；无人值守实机测试显式选择 LAN。单客户端只验证逻辑/UI，**同步与 OOS 覆盖至少 2 客户端**。
- **无人值守入口**：仅使用 YDWE 内部 `-auto`，禁止回退到桌面控制、SendKeys、pyautogui 或旧 Python/war3auto。确需真实窗口交互时，先按全局规则说明目标窗口、操作与范围并等待本次授权。
- **验收标准**：测试须有自动入口、非零断言与每个客户端日志中的唯一完成标记（确认 `BJDebugMsg`/`Trace` 落盘）。仅冒烟观察标 `SMOKE`，绝不标 `PASS`。出现宿主 `desync detected`、客户端退出、缺日志/标记、运行错误或局内超时一律判失败。

## 队列、A/B 池与归属清理

- 默认入口：`Start-LanTest.ps1 -Automated -OwnerId <任务标识>`（默认取 `CODEX_THREAD_ID` 或 runner PID），显式传入打包地图、客户端数与完成正则。自动路由空闲 A/B 环境，`-PoolEnvironment A|B` 可指定环境；直接调用 `pool/Start-PoolTest.ps1` 共用同一队列（不传 `-Automated`）。
- 不同环境允许并行，同一环境串行。均忙或存在人工/未知归属/旧入口游戏时自动排队等待（默认 `-QueueTimeoutSeconds 3600`），不绕过队列（禁止用 `Start-ParallelProbe.ps1` 绕队），也不要求用户关闭游戏。排队超时记 `DEFERRED`（非 PASS 非业务 FAIL）。等待期间不重复启动同一测试。
- **参数要点**：
  - `ProjectPath`：地图需要项目 `CloudScripts` 或本地 INI 基线时传入，私有环境不回写人工环境；跨局存档测试须显式准备夹具。
  - `ClientLogDirectory`：默认按 `project.json` 的 `log_directory` / `script/init.lua` 的 `package.log_dir` / `War3Lib/日志` 解析并映射到私有环境；需要新鲜 `-P1.log`…`-P6.log`。
  - `-UseScriptSlots` 仅用于兼容的静态 JASS 槽位；`-LegacySizeCap` 仅适用于已安装旧钩子的环境。
- **清理与证据**：由本次拥有者在 `finally` 自动执行（池任务用 `pool/Stop-PoolTest.ps1`，旧入口用 `Stop-LanTest.ps1`，均经计划任务 `Codex-War3-StopTest` 按匹配 `OwnerId` + PID/创建时间只停本次房主）。人工与未知归属游戏严禁结束。`FINISHED` 队列状态不代表通过，必须核对 `result.json`、`cleanup.json` 与进程退出；失败保留 `LanTest故障/<session>` 与原始日志。

## UI 实机视觉验收

涉及玩家可见布局、贴图、文字、遮挡或状态外观时主动执行；纯数据/同步/回调改动走日志断言。

1. 给测试图配置可重复自动入口，固定数据、尺寸与动画阶段；界面稳定后向 P1 日志写入场景就绪标记。
2. 编译地图后用 PowerShell 7 运行本技能目录下 `scripts/Start-VisualTest.ps1`，传 `-ProjectPath`、`-MapPath`、`-Scene`、`-ReadyPattern`（若有后续断言再传 `-CompletionPattern`，按需传 `-UseScriptSlots`、`-LegacySizeCap`、`-ClientLogDirectory`）。入口共用 A/B 队列与归属清理，在单客户端 OpenGL 交换帧前抓取后缓冲区，并自动将 JASS 单测屏显转至原日志以避免文字遮挡。
3. 打开输出 JPEG 核对目标状态与视觉细节；发现问题则调整并同场景复验。细节像素问题可裁切同会话原帧 `render.ppm` 查看。空白、错页、遮挡或缺图时先修场景再取图。
4. 默认输出目录为 `D:/War3/Reports/<项目目录名>/UI截图/<场景名>/`（唯一会话 ID 命名，自动压至 500 KiB 内）。回复附截图链接、看图结论（有修改附前后对比）以及 `result.json` / `cleanup.json` 核对结果。
