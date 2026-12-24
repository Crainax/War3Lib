---
name: war3-runtime-test
description: Warcraft III 游戏内单测、LanTest 私有桌面虚拟鼠标、拖拽、滚轮与键盘输入、后台 LAN 与 OOS 验证，以及 UI 外观任务的实机截图、看图调整和复验。普通业务走日志断言；仅编译任务无需启动游戏。
---

# Warcraft Runtime Tests

运行前先核对 `D:/War3LanTest/README.md` 与 `D:/War3LanTest/pool/README.md` 的最新参数与状态。

## 核心纪律

- 自动化报告、截图统一放 F:/War3Data/Reports/<项目名>/<主题>/。一级目录必须为项目名，禁止在 Reports 根目录平铺 <项目>-<特性> 目录，禁止存入超过 20 MB 的压缩包。 使用工作树时归入所属项目，特性名写入场景名。

- 保留无关修改，通过当前检出的工作流选择测试目标并编译/打包，保持编译锁与 worktree 隔离。
- **单机 vs 多人**：人工启动器默认单机；无人值守实机测试显式选择 LAN。单客户端只验证逻辑/UI，**同步与 OOS 覆盖至少 2 客户端**。
- **无人值守入口**：仅使用 YDWE 内部 `-auto`，禁止回退到桌面控制、SendKeys、pyautogui 或旧 Python/war3auto。确需真实窗口交互时，先按全局规则说明目标窗口、操作与范围并等待本次授权。
- **验收标准**：测试须有自动入口、非零断言与每个客户端日志中的唯一完成标记（确认 `BJDebugMsg`/`Trace` 落盘）。仅冒烟观察标 `SMOKE`，绝不标 `PASS`。出现宿主 `desync detected`、客户端退出、缺日志/标记、运行错误或局内超时一律判失败。

## 队列、A/B 池与归属清理

- 默认入口为 `D:/War3LanTest/Start-LanTest.ps1 -Automated -OwnerId <任务标识>`（默认取 `CODEX_THREAD_ID` 或 runner PID），显式传入打包地图、客户端数与完成正则。自动路由空闲 A/B 环境，`-PoolEnvironment A|B` 可指定环境；直接调用 `pool/Start-PoolTest.ps1` 共用同一队列（不传 `-Automated`）。
- 不同环境可并行，同一环境串行。直接提交到共享队列，禁止用 `Start-ParallelProbe.ps1` 绕队。A/B 私有桌面自动测试可与一个经队列确认的 `D:\Program Files (x86)\Warcraft III Frozen Throne\war3.exe` 共存。路径隐藏时由队列核对系统映像路径和进程创建时间，禁止仅凭进程名放行。共存只影响分配，不得向手动游戏发送输入、截图或执行清理。
- 池已满、多个手动游戏、其他路径或身份不明的游戏、池外房主或 YDWE 启动器、旧入口占用时等待。手动入房和可见桌面无共存例外。等待期间不重复启动，不要求用户关闭游戏。超时记 `DEFERRED`（默认 `-QueueTimeoutSeconds 3600`）。票据的 `lastWaitReason` 可查最近一次等待原因。
- `session.json` 的 `manualCoexistence` 表示分配时已确认手动游戏。共存场次和 `-MousePlan` 场次将日志保留在私有会话中，按 `result.json` 的 `logs` 取证。读取本地 INI 时如内容变化，保留现场，待存档稳定后再测。
- **参数要点**：
  - `ProjectPath`：地图需要项目 `CloudScripts` 或本地 INI 基线时传入，私有环境不回写人工环境；跨局存档测试须显式准备夹具。
  - `ClientLogDirectory`：默认按 `project.json` 的 `log_directory` / `script/init.lua` 的 `package.log_dir` / `War3Lib/日志` 解析并映射到私有环境；需要新鲜 `-P1.log`…`-P6.log`。
  - `-UseScriptSlots` 仅用于兼容的静态 JASS 槽位；`-LegacySizeCap` 仅适用于已安装旧钩子的环境。
- **清理与证据**：由本次拥有者在 `finally` 自动执行（池任务用 `pool/Stop-PoolTest.ps1`，旧入口用 `Stop-LanTest.ps1`，均经计划任务 `Codex-War3-StopTest` 按匹配 `OwnerId` + PID/创建时间只停本次房主）。人工与未知归属游戏严禁结束。`FINISHED` 队列状态不代表通过，必须核对 `result.json`、`cleanup.json` 与进程退出；失败保留 `LanTest故障/<session>` 与原始日志。

## 测试后清理

- 让正式入口完成本场清理。核对 `result.json`、`cleanup.json`、`map-cleanup.json` 和 `retention.json`。只有测试结果、断言、日志和归属清理都符合预期才报告成功。清理异常需单独说明，不手动清空目录或结束其他进程。
- 成功截图和 SMOKE 截图默认只保留报告 JPEG。提前判断是否需要无损像素，若要裁图或比对像素，调用 `Start-VisualTest.ps1` 时加 `-KeepRawFrame`。核对 `capture.json` 的成品路径。缺图、校验失败和失败测试保留现场。显式保留的原帧还在时，整场跳过到期回收。需要长存的原帧可移到自己的证据归档，剩余记录恢复正常保留期限。
- 共享队列每天最多自动回收一次历史记录。正常关闭的 PASS / SMOKE 会话及对应票据保留 7 天，失败会话保留 30 天。需要长期保留的证据请及时归档，或在自己的会话目录放置 `.keep`。未能确认清理成功、身份不一致、仍在运行或等待的记录不自动删除。
- 通过 `D:/War3LanTest/Clean-LanTest.ps1 -Analyze` 只读查看占用（`usage`）、可回收字节数（`totalBytes`）和保留原因。不要在每次测试后另跑全量清理。保持 `F:/War3Data/Reports` 下的正式截图、项目存档及手动魔兽独立。

## 私有桌面输入与截图

在用户要求的测试范围内，A/B 队列启动的本次自有客户端可直接使用 `-MousePlan` 和游戏后缓冲截图，无需申请 Computer Use。不枚举用户桌面，不操作系统鼠标。只要需要操作手动游戏、用户桌面、其他应用或真实输入设备，仍按全局规则申请当次授权。免申请范围包括下列正式接口的左键拖拽、上下滚轮、单个字母或数字键和可打印 ASCII 文本。使用真实键盘、组合键、输入法或其他未封装的原生输入仍须当次同意。失败时保留证据，禁止回退到真实窗口。

1. 按现有用例的界面就绪日志创建 UTF-8 JSON 文件。下例演示 War3 UI 坐标。换成实际标记和目标位置，停在最后一点可检查 Tooltip。
```json
{
  "units": "war3",
  "readyPattern": "\\[UI_READY\\]",
  "steps": [
    {"slot": 1, "action": "left", "x": 0.32, "y": 0.33},
    {"slot": 1, "action": "right", "x": 0.48, "y": 0.33},
    {"slot": 1, "action": "move", "x": 0.32, "y": 0.33, "waitMs": 800}
  ]
}
```
2. `war3` 以左下为原点，范围 0..0.8、0..0.6。`pixel` 是截图左上起算的客户区整数像素，`ratio` 是左上起算的 0..1 比例。鼠标动作先移到指定点，`waitMs` 为动作后等待，默认 250 ms。多端按计划顺序执行，`slot` 对应启动编号 LanP1..6，入房顺序可能不同，不能假定对应日志 P1..6。
3. 在 `Start-LanTest.ps1 -Automated` 或 `pool/Start-PoolTest.ps1` 追加 `-MousePlan <JSON路径>`。等待所有客户端的新日志满足计划的 `readyPattern`。没有就绪标记时可改为 `"loadDelayMs": 5000`，从房主开始加载计时，需按地图调整，不能据此认定界面就绪。无断言或完成标记时用 `-SmokeSeconds`，只记 SMOKE。
4. 需要截图时在下方单端视觉入口追加 `-MousePlan`。计划先执行，随后按 `-ReadyPattern` 抓取一张图。它可以是操作后出现的标记，勿让计划本身等待点击后才有的日志。确保地图在动作及截图结束前持续运行。
5. 核对会话内 `mouse-plan.json`、`mouse.log`、`mouse-cleanup.log`，另查 `result.json` 中的客户端日志路径与 `cleanup.json`。消息投递成功不等于界面命中，按原生 Enter/Leave、点击回调、游戏状态或截图核验。

没有界面日志的地图也可用 `scripts/Start-VisualTest.ps1 -ProjectPath <项目> -MapPath <地图> -Scene <场景> -MousePlan <使用 loadDelayMs 的计划> -SmokeSeconds 3`。省略两个日志正则，使用原包，计划结束即抓帧。只作视觉观察，结果为 SMOKE。需要证明功能时使用带断言的入口。

### 扩展输入

完整示例见 `D:/War3LanTest/pool/Mouse/input-example.json`。按目标用例修改就绪标记和坐标。一次动作只作用于指定的启动槽位。

| 动作 | 参数与验证 |
| --- | --- |
| `drag` | 从 `x,y` 左键拖到 `toX,toY`。默认 `segments=8`、`durationMs=800`，每段至少预留 20 ms。检查拖动轨迹，松手后再移开验证终点。 |
| `wheel` | 先移到 `x,y`，`ticks` 正数向上、负数向下，每次 1–20 格，默认 `intervalMs=150`。核对事件次数、方向及控件值。 |
| `key` | `key` 为单个英文字母或数字，不区分大小写，默认 `holdMs=100`。验证一次按下和抬起，不模拟组合键或连发。 |
| `text` | 先用 `left` 点目标输入框，再发 `text` 字段中的 1–128 个可打印 ASCII 字符，默认 `intervalMs=70`。不自动回车。核对输入框内容或截图。 |

`key` 和 `text` 不带坐标。私有窗口有焦点不代表游戏内输入框已选中。只用虚构测试数据，保存的计划副本会遮掉按键和文本，源文件、截图和地图日志仍可能显示内容。

## UI 实机视觉验收

涉及玩家可见布局、贴图、文字、遮挡或状态外观时主动执行；纯数据/同步/回调改动走日志断言。

1. 给测试图配置可重复自动入口，固定数据、尺寸与动画阶段；界面稳定后向 P1 日志写入场景就绪标记。
2. 编译地图后用 PowerShell 7 运行本技能目录下 `scripts/Start-VisualTest.ps1`，传 `-ProjectPath`、`-MapPath`、`-Scene`、`-ReadyPattern`（若有后续断言再传 `-CompletionPattern`，按需传 `-UseScriptSlots`、`-LegacySizeCap`、`-ClientLogDirectory`）。入口共用 A/B 队列与归属清理，在单客户端 OpenGL 交换帧前抓取后缓冲区，并自动将 JASS 单测屏显转至原日志以避免文字遮挡。
3. 打开输出 JPEG 核对目标状态与视觉细节；发现问题则调整并同场景复验。若已指定 `-KeepRawFrame`，可裁切同会话 `render.ppm` 检查像素。空白、错页、遮挡或缺图时先修场景再取图。
4. 默认输出目录为 `F:/War3Data/Reports/<项目名>/UI截图/<场景名>/`（唯一会话 ID 命名，自动压至 500 KiB 内）。回复附截图链接、看图结论（有修改附前后对比）以及 `result.json` / `cleanup.json` 核对结果。
