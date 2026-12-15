# 涉及配置缓存、英雄创建、开局读档或随机数

## Museum/配置型 UI 的存档字符串性能

- 禁止在点击、hover、翻页、`refresh()`、`refreshCard()` 等交互热路径中反复调用会执行完整字符串标准化/解析的 getter。
- 存档字符串只允许在两个边界转换：打开或收到同步结果时解码一次；点击保存时编码一次。收包端仍保留完整格式、点数与业务合法性校验。
- 交互阶段使用按字段拆分的本地草稿缓存，例如 `localLevel[]`、`localDisabled[]`、`serverLevel[]`、`serverDisabled[]`。不同语义优先用独立类型数组，不为形式统一强塞二维整数数组。
- 初始化草稿时一次性计算 `localSpent`、`localPoolCount` 等汇总值；加减等级和开关状态时按差值增量维护，禁止每张卡重新扫描整份配置。
- `refresh()` 开头只计算一次公共状态（如总点数、是否可编辑、dirty 状态），再作为参数传给当前页卡片刷新；禁止每张卡重复获取或计算。
- 分页 UI 只刷新当前页卡片。换页时隐藏上一页、显示并刷新下一页，禁止每次操作遍历所有卡片后再由卡片自行判断是否属于当前页。
- 洗点直接清空草稿数组并重置汇总缓存，保存时再构造默认配置；不要为了 UI 预览反复拼接完整字符串。
- 发现 getter 内部调用 `NormalizeConfig()`，且外层循环又逐卡调用该 getter 时，按嵌套全量解析处理：先解码为数组缓存，再优化 UI 原生调用数量。

推荐流程：

```text
load/sync -> normalize once -> decode arrays -> calculate aggregates once
click     -> mutate one array slot -> update aggregate deltas -> refresh current page
save      -> encode arrays once -> local precheck -> sync payload -> receiver full validation
```

## 创建期 OOS 防线（换肤/外观类）

- 在“英雄创建”这类同步流程里，禁止根据 `BLoaded` / 本地缓存是否已读档来走不同同步分支。
- 创建期若需要应用外观：
1. 先在全端应用同一份确定参数（通常是默认皮肤/默认外观）。
2. 再由本地玩家发送同步 payload。
3. 最终只在 `onDataSync` 中按 payload 统一应用真实外观。
- `onDataSync` 若依赖对象存在（如 `H[idx]`），必须容忍“消息先到、对象后到”的时序；必要时补一次下一拍重试或在创建后再次触发同步。
- 避免在创建单位的同一帧立即发同步；可延迟一拍（如 `0.03s`）降低竞态概率。
- 本项目 KK 服务器开局快照 `DzAPI_Map_GetStored*` 按 `dzapi-server-save-load` 的契约，由各端在相同时机按固定玩家顺序读入同步缓存。不要包在 `GetLocalPlayer()` 内或由客户端重发存档值。真正的本地输入只有经过同步协议与校验后才可影响玩法。换平台或接口时重新核实契约。

## Dz 同步与随机数

- `DzSyncData` / `DzSyncDataImmediately` 的接收回调里不要直接消耗 `GetRandom*`，也不要立刻串起会消耗随机数的业务链路；需要时先落同步状态，再用短计时器延后到稳定帧处理。
- 即使接收回调本身不调用随机数，只要它立即改写的同步状态可能被独立发生的 timer、伤害、结算、施法、单位/物品创建等流程读取，并影响控制流、坐标、奖励或世界对象，也属于 OOS 风险。此类业务应把 player、payload 和必要快照带出收包栈，使用显式 `0.10s` 延迟后再应用，并重新校验对象、owner、索引及版本/请求 token；不要只保存一个随后会被覆盖的共享临时槽，也不要依赖“翻转当前值”来表达最终状态。
- 普通伤害事件、周期战斗事件等原生同步事件里的 `GetRandom*` 不属于 Dz 收包风险；不要为了 OOS 排查把这些热路径全局队列化。
- `SyncBus` 的 OOS 探针如果会定时调用 `GetRandom*`，必须有条件编译模式：关闭模式不注册探针且不消耗随机数，低频模式用于常规验证，高频模式只用于短时间定位。
- 排查 OOS 时优先比较双端 Trace / 日志样本；确认不是探针自身放大随机序列差异后，再扩大探测频率。

## 确定性伪随机

- 需要替代 `GetRandom*` 时，优先使用纯整数确定性种子 + 16807 LCG（Schrage 法）+ Fisher-Yates 洗牌；这样概率分布接近原洗牌，同时不消耗魔兽原生随机序列。
- 不要在热路径构造动态长字符串后 `StringHash("A|" + I2S(x) + "|" + name)`；War3 字符串拼接有额外开销，也更难审查输入稳定性。
- 可接受的输入方式：对已有稳定字符串单独 `StringHash`，例如 `GetVersion()`、`GetPlayerName(p)`、难度文本；再把开局时间、玩家序号、刷新次数等整数通过整数混合函数并入种子。
- 种子混合要保留原本参与随机的稳定信息，例如开局时间、版本、玩家名 hash、玩家序号、难度；只改变混合方式，不随意删掉影响分布/区分度的输入。
- 对候选池选择多个结果时，用确定性 Fisher-Yates 后取前 N 个，避免连续 `ModuloInteger(seed, count)` 造成明显线性相关。
