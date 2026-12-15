# 涉及结构体、间接调用、日志、迁移或哈希键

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
- timer/trigger 的一次性逻辑优先改成匿名回调。转换时按 [迁移对照与核对清单](jass-to-zinc.md) 检查边界、宏和对外入口。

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

## 同步确定性与 HandleID

- 禁止把 `GetHandleId` 的数值当成跨客户端稳定 ID，参与单位/物品的排序、`min/max`、平局裁决、目标选择、移动坐标、奖励归属或其他同步游戏状态决策。不同客户端可因本地 UI、特效、计时器等句柄创建/释放时序不同而获得不同的 HandleID。
- 典型 OOS 反例：Group 中多个怪物生命值相同，再以 `GetHandleId(target) < resultId` 决定技能目标；某端可能选择不同单位，继而使位移、碰撞、伤害次数和原生随机序列分叉。
- 允许把 `GetHandleId(handle)` 仅作为本地 Hashtable parent/child key，在同一客户端围绕同一 handle 成对 `Save/Load/Remove`；也允许写入诊断日志。此类用法不得反向影响跨客户端对象顺序或业务分支。
- 需要确定性裁决时，优先使用同步创建序号、业务槽位，或由同步状态组成的完整排序键，例如生命值、单位类型、owner、X/Y 坐标。若剩余候选在所有会影响结果的字段上完全相同，必须保证任选一个也产生完全相同的可观察结果，禁止最后退回 HandleID 或 Group 枚举顺序决定不同坐标/对象状态。
- Review `GetHandleId` 时逐个区分“仅作本地键”和“参与同步决策”；可重点搜索其与 `<`、`>`、排序、候选选择及世界状态写入的组合，不要机械删除安全的 Hashtable 键用法。

## 其他参考

- 结构体定义与析构示例见 [方法速查](method-syntax.md)。
- 区分 vjassc 与 jasshelper 的跨位置调用时，见 [函数顺序与间接调用](function-order-and-indirect-call.md)。
