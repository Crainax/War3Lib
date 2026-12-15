# 审查或回归 UI 改动，按实际风险选取检查项

## 审查清单

在提交 UI 代码前，逐条检查。任意 `FAIL` 均禁止合并。

1. `GetLocalPlayer()` 分支内不修改同步状态
PASS: 仅做 UI 显示、本地参数写入、发送同步消息。
FAIL: 创建/销毁单位、改全局业务数据、改计时器/组等对局同步状态。

2. 本地 UI 回调不直改业务数据
PASS: `onClick/spClick` 只编码 payload 或写 `current*Async/args*`。
FAIL: 在 UI 点击回调里直接执行奖励发放、状态切换、背包改动等。

3. 正确选择 `on*` vs `sp*`
PASS: 无绑定数据用 `onClick/onEnter/onLeave`；有 frame 数据解包需求用 `spClick/spEnter/spLeave`。
FAIL: 需要 `eventdata` 却使用 `on*`，或无数据需求滥用 `sp*`。
PASS: `sp*` 直接传具名 `uiEvent`，`on*` 直接传具名 `code`。
FAIL: 回调主体只是 `Foo.bar(frame);` 或 `Foo.clearTooltip();`，仍为每个控件创建匿名 lambda 包装。

4. `sp*` 回调前完成 eventdata 绑定
PASS: 对应按钮存在 `uiHashTable(btn.ui).eventdata.bind*`。
FAIL: 回调中读取 `eventdata` 但未绑定或绑定不完整（缺少 bind2/bind3）。

5. 本地事件统一走“发送 -> 接收 -> 处理”链路
PASS: `DzSyncDataEx(channel, payload)` 发出后，在 `onDataSync(channel, ...)` 解码并处理。
FAIL: 本地事件绕过总线直接触发同步业务逻辑。

6. `onDataSync` 完成安全校验
PASS: 校验对象存在性、`owner/player` 一致性、索引范围合法性后再触发业务触发器。
FAIL: 未校验即执行 `trClick/trClose/...`。

7. payload 结构可逆且稳定
PASS: payload 至少含 `事件类型 + 对象标识 + 位置信息`，解码规则与编码规则一一对应。
FAIL: 拼接格式歧义、长度位错误、解码位置错位。

8. 异步参数槽完整可读
PASS: 提供 `Get*Async/Get*Pos` 读取接口，并在触发前写入对应参数。
FAIL: 回调依赖外层局部变量或隐式状态，导致异步读取不稳定。

9. UI 销毁流程完整
PASS: 清理流程平衡必要 leave 且防止回调重入重复回收，按子到父销毁并置零，避免悬空句柄。
FAIL: 直接销毁主框导致子组件泄漏，或 leave 状态丢失。

10. 外部回调职责清晰
PASS: UI 层只发事件与展示；数据层在外部触发器/总线接收端处理。
FAIL: UI 文件内混入业务数据写入分支。

11. `createSimple` 控件显隐方式正确
PASS: `uiImage/uiText` 使用“改锚点/移出屏幕”的 simple-safe 显隐方案；`uiBtn.createSimple` 显示时固定尺寸定位，隐藏时缩到 `0.001` 后移出屏幕；都有 `ui!=0` 保护。
FAIL: 对 `createSimple` 组件直接 `.show()`；或 `uiBtn.createSimple` 只改锚点、依赖相对锚点撑点击区、无句柄保护就调用 UI 原生函数。

12. 配置型 UI 不在交互热路径重复解析存档字符串
PASS: 加载时解码一次、交互时使用数组和增量汇总、保存时编码一次；刷新只处理当前页并复用公共状态。
FAIL: `refreshCard()` 逐卡调用会完整 `NormalizeConfig()` 的 getter，或每次点击反复拆解、重建同一存档字符串。

13. `onDataSync` 不立即改写会被独立事件消费的同步状态
PASS: 接收端只校验并捕获 player/payload/快照，显式延迟 `0.10s` 后重新校验对象与请求 token，再设置明确的最终值。
FAIL: 收包后立即翻转或改写状态，而 timer、伤害、结算、施法、单位/物品创建等独立流程会读取该状态并改变控制流、坐标、奖励或世界对象。

14. 本地路径不产生经典 JASS 句柄不对等
PASS: `Create/Get/Register/Release/Destroy` 经典句柄操作全端等量执行，仅 handle-free 的文字、贴图、位置、显隐 setter 本地化；multiboarditem 按“全端 Get/Release，本地 SetValue”处理。
FAIL: 在 `GetLocalPlayer()`、`on*/sp*`、`onAsync*` 或其 helper 内仅本地执行 `MultiboardGetItem/ReleaseItem`、`CreateTimer/Trigger/Group`、`Condition/Filter`、`TriggerRegister*`、`AddSpecialEffect*` 等；即使立即释放也仍为 FAIL。

## 快速判定

- 全部 14 项 `PASS`：允许合并。
- 任意 1 项 `FAIL`：先修复再提审。
- 若无法判定：默认按 `FAIL` 处理并补充注释说明边界。

## 参考实现（按需阅读）

- [`war3lib-ui-examples.md`](war3lib-ui-examples.md)
