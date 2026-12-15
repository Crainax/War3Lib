---
name: zinc-j
description: 编写、迁移或审查 Warcraft III 的 JASS/Zinc .j 模块，处理回调重入、计时器上下文、玩家索引、句柄生命周期、哈希键与同步风险。
---

# Zinc（本项目）语法与约定

共享约定适用于 War3Lib、LH 和 Xlimon。项目专属的编译产物、日志名和哈希表路径按当前仓库判断。

## 必须遵守

- 用 `//! zinc` / `//! endzinc` 包裹 Zinc 代码块。
- 禁用 `++/--`；用 `+= 1` / `-= 1`。
- 禁用 `break/continue`；用 `if` 分支或布尔开关改写。
- 普通一维数组沿用 `type name[];`。结构体字段和多维数组按项目已有声明与目标编译器核对维度。
- Zinc 的数组维度里不要写表达式（例如 `arr[HERO_COUNT + 1][5]`）；需要先把值算成常量再使用，或直接用固定上界。
- 二维数组核对展开后的步长、上下界和总容量，尤其检查相邻两行的末项与首项是否重叠。
- 返回类型用 `-> type` 写在参数列表后；无返回可省略。
- 局部变量统一在函数/匿名函数开头声明：先基础类型，后句柄类型。
- 分支外读取的局部变量在所有路径上先赋值，空分支也要有明确初值。
- 函数定义顺序不再作为日常写法的硬性约束：`vjassc` 会处理上方函数直接调用下方函数的场景。
- 仍需兼容 `jasshelper` 时，如果它只因函数顺序报错而 `vjassc` 能过，优先在该调用点改成 `xxxx.evaluate(...)`，少做大范围函数重排。
- 本地场景（例如 UI 本地执行）禁止 `execute`，只能用 `evaluate`，否则有 OOS 风险。
- 仅在本文件内引用的固定长文案/标签，不要另起一个只 `return "..."` 的函数；优先按 `CenterUp.j` 的 `GetResumeLabel()` 风格用函数式 `#define`，并在文件末尾配套 `#undef`。

## 玩家编号与表达式

- `GetPlayerId(p)` 和 `Player(slot)` 从 0 开始。`GetConvertedPlayerId(p)` 和 `ConvertedPlayer(pid)` 从 1 开始。先查数组的写入端和 API 约定，再在边界转换一次。测试首末玩家、空槽和无效索引，保留已有存档编号。
- `'R015'` 等四字符原始 ID 是整数，`"R015"` 是字符串。静态标量显式初始化，复用的实例字段在每次分配时重置。
- 避免 `cond ? a : b` 和布尔值乘数字。若已引入 `ConversionUtils`，纯值可用 `I3/R3/S3`。函数实参都会求值，涉及随机数、创建资源、可能除零或无效索引时用显式 `if/else`。

## 匿名函数与上下文

- 匿名函数不能捕获外层局部变量。同步且不会重入时可用临时 static 并在返回后清理。嵌套回调保存并恢复外层上下文，复杂场景使用参数栈。延时、多实例任务按实例或计时器独立绑定。
- 涉及反伤、递归枚举、延时或取消时，查 [参数栈和任务隔离](references/callback-params.md)。入栈失败立即退出，禁止弹出外层数据。
- 编写 `ForGroup`、计时器、触发器或就绪通知时，查 [匿名回调与生命周期](references/anonymous-functions.md)。临时条件链用 `TriggerEvaluate`，长期事件保留到注销。

## 句柄生命周期（资源释放）

- 本地 UI 分支及其调用链保持经典 JASS 句柄分配与回收全端对等，即建即销仍可能造成分叉。`GetHandleId` 可作本机查表键，不能用于跨端排序、平局裁决或目标选择。

- 逐条核对正常、提前返回、取消路径。自有临时句柄按对应 API 释放一次，池化对象归还原池，借入句柄只解除局部引用。长期资源由所有者在注销时回收。句柄局部变量用完置 `null`。
- 可分配结构体（通过 `allocate()` / `create()` 取得实例）析构只写 `method onDestroy()`；外部必须调用实例的 `.destroy()`，使子句柄清理与结构体回收一起执行。
- 不要把 `destroy1()` 当作可分配结构体的析构函数：它只是普通方法，既不会自动触发 `onDestroy()`，也不会回收结构体实例。`destroy1()` 仅可用于 `struct X []` 这类静态管理器的内部 UI 清理流程。
- 不要自定义 `destroy()`。

## 结构体/方法写法

- 静态方法：`static method foo(...) -> type { ... }`
- 实例方法：`method foo(...) -> type { ... }`
- 纯静态“管理器”可用 `struct X [] { ... }`（避免 `create/destroy`）。

## 跨位置调用与性能约束

- `execute`：不带返回值（底层是 `TriggerExecute` 触发 action）。
- `evaluate`：可用于需要返回值或不需要返回值的调用场景。
- `jasshelper` 会把 `evaluate` 降成 trigger/condition 包装，存在额外资源开销；`vjassc` 通常能把这类调用智能降成直接调用。
- 不要为了旧的函数顺序习惯重排大段代码；只有在需要通过 `jasshelper` 或解决循环调用链时才引入 `evaluate` / `execute`。

## 玩家工具与日志名

- 判断地图有效玩家或在线用户时，直接调用 War3Lib `PlayerUtils.cfg` 注入的 `IsValidPlayer(player)` / `IsOnlineUser(player)`；不要在地图模块内重复定义，也不要重复手写 `GetPlayerSlotState(...) == PLAYER_SLOT_STATE_PLAYING && GetPlayerController(...) == MAP_CONTROL_USER`。
- Xlimon 中通过 `DzWriteLog`、`CrainaxLogTrace/Debug/Info/Warn/Error` 或项目日志包装函数记录玩家名时，统一写 `PlayerName[GetConvertedPlayerId(p)]`（已有 `pid/index` 时优先直接用对应数组下标）；禁止用 `GetPlayerName(p)`，避免日志出现平台前缀（如 `[初雪境#0]`）。该约束只针对日志，不要机械改动 UI 文案、权限判断、随机种子等非日志语境。

## JASS -> Zinc 迁移要点

- JASS 默认 `public`；Zinc 默认 `private`：需要对外可见的函数/全局变量要显式 `public`。
- `loop/exitwhen/endloop` 优先改写为 Zinc 的范围 `for (a <= i <= b)` 或常规 for。
- timer/trigger 的一次性逻辑优先改成匿名回调。转换时按 [迁移对照与核对清单](references/jass-to-zinc.md) 检查边界、宏和对外入口。

## Hash 表键位

- 没有必须隔离生命周期或键空间的理由时，不要在 Xlimon 本地新建 `InitHashtable()`；优先复用 War3Lib 的共享表（如 `HASH_ITEM`/`HASH_UNIT`/`HASH_BIGINT`），并把新增子键跨仓定义到对应的 `D:/War3/Library/War3Lib/Jass/core/table/Hash_*Define.j` 文件，避免以后生成代码又在本地创建重复小表。
- 只有确实无法通过共享表完成的任务，才新建独立 hashtable；例如需要独立 flush 整个 child 且不能逐键清理，或键空间/生命周期必须与共享表隔离。
- 新增或迁移 `HASH_UNIT`/`HASH_ITEM`/`HASH_BIGINT` 子键时，先检查对应 `D:/War3/Library/War3Lib/Jass/core/table/Hash_*Define.j` 内是否已有相同数值；同一个 hashtable 内数值冲突会导致完全不同系统互相覆盖。
- `Hash_UnitDefine.j`、`Hash_ItemDefine.j`、`Hash_BIDefine.j` 是不同 hashtable 的键名空间；跨表数值相同通常不是问题，但同文件内数值和宏名都必须唯一。
- 修改共享键位前，先搜索旧宏名的全部 `Save*`/`Load*`/`RemoveSaved*` 调用，确认应该移动新键还是保留既有系统键位。
- 可用以下命令快速检查三张表内重复数值和重复宏名：

```powershell
$files = 'D:\War3\Library\War3Lib\Jass\core\table\Hash_UnitDefine.j','D:\War3\Library\War3Lib\Jass\core\table\Hash_ItemDefine.j','D:\War3\Library\War3Lib\Jass\core\table\Hash_BIDefine.j'; foreach ($file in $files) { Write-Host "FILE $file"; $defs = Select-String -Path $file -Pattern '^\s*#define\s+(\S+)\s+(-?\d+)\b' | ForEach-Object { [pscustomobject]@{ Line=$_.LineNumber; Name=$_.Matches[0].Groups[1].Value; Value=[int64]$_.Matches[0].Groups[2].Value; Text=$_.Line.Trim() } }; $defs | Group-Object Value | Where-Object Count -gt 1 | ForEach-Object { Write-Host "  DUP VALUE $($_.Name)"; $_.Group | ForEach-Object { Write-Host ("    L{0}: {1}" -f $_.Line, $_.Text) } }; $defs | Group-Object Name | Where-Object Count -gt 1 | ForEach-Object { Write-Host "  DUP NAME $($_.Name)"; $_.Group | ForEach-Object { Write-Host ("    L{0}: {1}" -f $_.Line, $_.Text) } } }
```

## 其他参考

- 结构体定义与析构示例见 [方法速查](references/method-syntax.md)。
- 区分 vjassc 与 jasshelper 的跨位置调用时，见 [函数顺序与间接调用](references/function-order-and-indirect-call.md)。
