# 本地测试项目隔离

War3Lib、Xlimon、LH 和 PhantomOrbit 通过 `Lua/compile/Launcher.lua` 启动人工单机。
全量、增量、老地图及 TaskStartMap 都在包检查通过后调用 `script/LocalTestProfile.ps1`。
LuaLib 从 `tools/start_single.ps1` 调用同一入口。仅编译、仅打包或取消选择不会切换存档。
在外部双击地图或直接运行 YDWEConfig 会绕过本入口。

## A1 人工双开

使用 PowerShell 7。调用方始终传主游戏目录和原始成品路径。
`D:/War3LanTest/manual/Session.ps1` 为同项目和跨项目启动统一分配槽位。
首次准备副槽及会话字段说明见 `D:/War3LanTest/manual/README.md`。

| 当前人工游戏 | 下次启动 | 存档处理 |
| --- | --- | --- |
| 无 | 主槽 `ManualPrimary` | 在主游戏目录切换项目，正常保存 |
| 仅主槽 | 副槽 `ManualSecondary` | 启动时读取目标项目快照，局内可写，退出不回写主存档 |
| 仅副槽 | 主槽 `ManualPrimary` | 副槽保持原身份，主槽按正常流程切换项目 |
| 两局 | 拒绝启动 | 保留两局及其存档 |

A/B 自动池只允许与一局身份核实的主槽游戏共存。A/B 运行时不分配副槽，
副槽占用期间新的自动任务排队。未知身份、重复占用、未决启动或存档事务都会阻止新启动。

两槽各使用独立的 SinglePool WE。副槽使用 `D:/War3LanTest/runtime/ManualSecondary/Game`
和私有注册表。每局先将成品物理复制到 `D:/War3LanTest/sessions/<id>/single.w3x`，
校验 SHA-256 后释放原成品，保留上一局时仍可重编和增量打包。
KKWE 可能中转到本槽游戏目录的 `Maps/Test/WorldEditTestMap.w3x`，交接前也会核对实际载图摘要。

Xlimon 的 World 和 Classic 内测地图还会从各自的地形工作目录加载本地 Lua。
通过矩阵的“启动已有地图”入口时，启动器会向实际工作目录同步并校验
`War3Lib/script/depends`。同一地形的两局仍共享本地 Lua 路径，修改脚本可能影响后续动态加载。

## 云脚本

两槽均从当前项目的 `CloudScripts` 复制并复核文件清单和摘要。
独立 WE 的 `bin/EverConfig.cfg` 在 `[MapTest]` 中启用 `EnableMlScript = 1`，
`MlScriptFolder` 指向本局 `sessions/<id>/CloudScripts` 的绝对路径。
缺少 `main.lua` 时只在会话副本中生成空入口，不修改项目源目录。

| 项目 | 根入口加载 |
| --- | --- |
| War3Lib | MlsProbe/main.lua |
| Xlimon 当前 develop | 空入口 |
| Xlimon 圣晶石联调检出 | Shengjingshi/main.lua |
| LH | 空入口 |

KKWE 的 scriptrunner 提供 require，但没有全局 package 表。入口不得修改 package.path。
根入口使用 require("MlsProbe.main") 等完整模块名，子模块由接收的模块名推导目录前缀。
直接以原子目录 main.lua 作为入口时前缀为空，保留旧加载方式。

## 两份 INI

主槽的项目存档保存在主游戏目录，以项目文件夹名作为标识。

- `dz_w3_plugin_<项目>.ini`
- `kkapi_local_plugin_<项目>.ini`

插件仍使用原名文件。主目录 `local_test_profile.json` 分别记录两份原名文件的归属和
上次装入时的 SHA-256。主槽局内写入原名 INI，下次主槽启动时先回存游戏产生的修改，
再装入目标项目。原名文件未修改时保留项目副本的手工修改。两份都修改且内容不同时，
按最后写入时间选较新的一整份，时间相同则用游戏目录的原名文件。
每种 INI 单独判断，冲突时启动日志会打印选中的路径。

副槽按每份 INI 的归属分别取快照。目标项目是当前归属时读取主目录原名 INI，
否则读取目标项目专属 INI。缺少活动文件会拒绝启动，缺少非活动项目文件仅在副槽初始化。
快照期间归属记录或任一来源文件发生变化会中止启动。副槽写入只留在副槽，
下一次副槽启动时重新取快照，不向主目录合并。

新项目使用最小 `[DzAPI]` 配置，KK INI 另含 `MLS-MsGetEnvType=-1`，
不复制其他项目的数据。编译器直接读取项目专属 dz INI。编译时间仅在生成的
mock 中更新，不改写 INI。未初始化项目的编译使用默认配置。

2026-11-09 初始化：原 dz INI 完整归入 Xlimon；War3Lib/LH 的 dz INI 为最小配置。
KK INI 沿用已分离的圣晶石、War3Lib 探针数据；LH 为空。初始化没有切换原名文件。
已有的 `kkapi_local_plugin.pre-project-split.bak` 是一次性迁移原件，不会追加备份。

## 会话日志与回收

终端显示本局槽位和实际日志目录。会话目录下的 `session.json` 记录 `sessionId`、
`slot`、`gamePath`、`logDir`、`pid`、`creationUtcTicks` 和 `sessionPath`。
`MANUAL` 表示启动交接完成，是否进图仍需核对本局日志及游戏内断言。

`Launcher.lua` 通过 `Show-SessionLog.ps1` 复核本局进程身份，默认等待 60 秒，
仅追踪本槽日志目录中启动前不存在且能唯一确认的非空 `.log` 文件。
旧日志继续写入不会触发选择。出现多个候选、身份变化或超时会明确提示。
等待日志和终端回执期间会检查本局 PID、创建时间及槽位归属。游戏提前退出或本槽
`Errors` 出现本次启动后的崩溃报告时停止等待，保留 `.keep`。终端会显示异常摘要和路径。
若提示本机已知的 `MSCTF.dll` 偶发崩溃，关闭本局报错提示后可以重试，无需修改渲染配置。
`log.json` 记录选中的文件，`log-reader.json` 记录日志终端实际打开的文件。
LuaLib 另按本次构建号在本局 `logDir` 内匹配日志。

启动交接成功后，`Remove-ClosedSingleRuntime.ps1 -Background` 后台回收已确认退出的会话地图和云脚本副本。
保留会话清单和日志，跳过失败局、归属或摘要不符的会话。需长期保留现场时，在会话目录放置 `.keep`。
可在 `D:/War3LanTest` 运行 `./Remove-ClosedSingleRuntime.ps1 -Analyze -Json` 只读查看计划。
`script/CleanupWar3Output.ps1` 同时保护主、副槽仍在引用的成品、所在目录及会话相关文件。

## 保护与恢复

`manual-startup.lock` 串行化槽位分配和启动登记，默认最多等待 45 秒取得该锁。
交接期间同时持有主目录 `local_test_profile.lock`，交接完成后释放启动锁。
启动前写入主目录 `local_test_profile.launching.json`。启动器默认等待 30 秒核实本次子进程、
模块来源和载图摘要，成功登记并交接后删除标记。YDWEConfig 提前退出不会解除保护。
若启动超时、异常或中断后仍有标记，先核对对应会话、启动器和游戏进程，
确认没有延迟启动风险后再处理标记。不要删除标记绕过身份检查。

主槽 INI、状态和事务记录均通过同目录临时文件原子替换，避免直接截断存档。
切换前复核所有读入文件，提交时复核写入目标，发现并发修改即停止。
切换事务使用唯一的 `local_test_profile.transaction.json`，成功即删除。
恢复前先检查全部记录，只自动恢复内容等于事务写入结果的文件，已经恢复的文件跳过。
若任何文件包含事务之外的新内容，则不进行任何恢复写入，保留文件和事务记录供人工核对。
旧格式事务缺少写后校验值时，也不会擅自覆盖未知内容。

事务冲突时不要直接删除事务记录。记录保存了切换前的完整数据，需先核对并保留各项目
最新存档，再统一状态归属。没有按时间生成的备份文件。不要在游戏运行时手动修改
原名 INI 或 KKWE 云脚本路径。绕过本启动器的外部程序不受启动锁约束。

迁移到其他魔兽目录时，不应猜测已有原名 INI 的归属。须先保存对应项目文件并建立
version=1 的 ownership 状态（owners 和 hashes 均以两个无扩展名 INI 名为键）。
缺少状态时启动器会报错，不覆盖未知存档。当前机器已完成此初始化。

## 离线验证

在 War3Lib 根目录运行以下命令。两项测试均使用临时数据，不切换真实游戏配置或启动游戏。

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File script/LocalTestProfile.Tests.ps1
pwsh -NoProfile -ExecutionPolicy Bypass -File script/CleanupWar3Output.Tests.ps1
```

覆盖主槽切换和回滚、双槽分配、并发修改、跨项目快照、地图物理复制、日志归属和清理保护。

> 下文为 2026-11-10 旧版单机链路的历史记录。其中的云脚本路径和最终存档状态仅适用于当时的测试环境，
> 不能据此判断当前 A1 的槽位、存档或实机验收结果。

## 2026-11-10 根入口兼容性修复

旧入口访问 package.path，在本机 scriptrunner.dll 的 Lua 初始化方式下复现
`main.lua:2: attempt to index a nil value (global 'package')`，导致事件未注册。
普通 Lua CLI 默认公开 package，因此此前测试没有覆盖这一限制。

`lua script/TestCloudRoot.lua D:/War3/Library/War3Lib/CloudScripts MlsProbe`
在隐藏 package/io/debug 的环境中验证模块加载、事件注册、Ping 和只读回包。
本机 DLL 独立加载验证也已通过；平台接口使用模拟实现，不代表游戏内传输或持久化通过。

## 2026-11-10 KKWE 单机实测结果

使用公共 Launcher / LocalTestProfile 启动，游戏内操作由测试者完成。War3Lib 使用
`Output/MlsProbe.w3x`；Xlimon 使用圣晶石分支的隔离目录
`D:/War3/Worktrees/profile-live-test/Xlimon` 和已核验协议为 2 的圣晶石测试地图。
没有切换或修改 `D:/War3/Maps/Xlimon` 当前开发分支。

每次切换均核对两份生效 INI、归属状态、项目专属文件哈希及 KKWE 配置。
War3Lib 云脚本目录为 `D:/War3/Library/War3Lib/CloudScripts`；Xlimon 为上述隔离目录下的
`CloudScripts`。存档仍使用魔兽目录中相同的 `_War3Lib.ini` / `_Xlimon.ini` 项目文件。

日志根目录为 `D:/Program Files (x86)/Warcraft III Frozen Throne/`，时间均为北京时间。

| 阶段 | 日志（相对日志根目录） | 关键结果 |
| --- | --- | --- |
| 根入口修复后首次 War3Lib | `War3Lib/日志/log-2026-11-10-01-39-42-P1.log` | 01:39:46 Ping 往返 PASS，读到 count=2、score=10 |
| 首次切到 Xlimon | `异度幻世篇/日志/log-2026-11-10-01-42-51-P1.log` | 读到 seq=13、balance=189、count=2、activeId=2；s3 确认 pending=13 |
| 返回 War3Lib 并新增写入 | `War3Lib/日志/log-2026-11-10-01-43-50-P1.log` | 先读到 2/10；01:45:53 s2 保存确认，01:45:54 读到 count=3、score=20 |
| 写入后再切到 Xlimon | `异度幻世篇/日志/log-2026-11-10-01-46-44-P1.log` | 01:47:07 仍读到 seq=13、balance=189、count=2、activeId=2 |
| 再次返回 War3Lib，新进程读档 | `War3Lib/日志/log-2026-11-10-01-47-54-P1.log` | 01:47:58 Ping 往返 PASS；Player JSON={"score":20,"count":3} |

文件核对结果：

- 写入前 War3Lib KK INI SHA256：
  `165da0fd9b8b893abc1c73508095278862e1f70691277cc74576dd2cde5090d5`。
- s2 后生效 KK INI SHA256：
  `5dae2f5b25710b360e26d9da6aae3482811052b29f36cabbeb779d65f193bb1a`。
  下一次切到 Xlimon 时，该文件逐字节回存到 `kkapi_local_plugin_War3Lib.ini`；
  返回 War3Lib 后生效文件与该项目文件完全一致。
- 除计数从 2 到 3、积分从 10 到 20 外，War3Lib 脚本存档其他字段保持不变。
- Xlimon 两份专属 INI 全程与初始基线逐字节一致；KK INI SHA256 始终为
  `bbce6fe916e73b896c2a43919d4e4b8e1a183480e5af05160a3065c03867b424`。
  189 矿、两颗石头、已装备 ID 2 和待确认洗炼 ID 13 均保留。
- 每次切换完成后，两份生效 INI 均与目标项目文件一致；未遗留待恢复事务或启动标记。

已验证本地单机的“War3Lib 新增写入 → Xlimon → War3Lib 新局读回”，以及切换期间
Xlimon 既有存档不被覆盖。没有测试 Xlimon 新增业务写入、旧 dz INI 的游戏内新增写入、
线上平台或多人同步，不将以上结果扩展为这些场景的保证。最后环境停留在 War3Lib。

原始日志、真实 INI 和临时 DLL 诊断工具保留在本机，不纳入源码提交。
