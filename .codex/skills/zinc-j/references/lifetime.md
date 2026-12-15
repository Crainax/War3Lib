# 处理回调、重入、句柄与本地分支

## 匿名函数与上下文

- 匿名函数不能捕获外层局部变量。同步且不会重入时可用临时 static 并在返回后清理。嵌套回调保存并恢复外层上下文，复杂场景使用参数栈。延时、多实例任务按实例或计时器独立绑定。
- 涉及反伤、递归枚举、延时或取消时，查 [参数栈和任务隔离](callback-params.md)。入栈失败立即退出，禁止弹出外层数据。
- 编写 `ForGroup`、计时器、触发器或就绪通知时，查 [匿名回调与生命周期](anonymous-functions.md)。临时条件链用 `TriggerEvaluate`，长期事件保留到注销。

## 句柄生命周期（资源释放）

- 逐条核对正常、提前返回、取消路径。自有临时句柄按对应 API 释放一次，池化对象归还原池，借入句柄只解除局部引用。长期资源由所有者在注销时回收。句柄局部变量用完置 `null`。
- 可分配结构体（通过 `allocate()` / `create()` 取得实例）析构只写 `method onDestroy()`；外部必须调用实例的 `.destroy()`，使子句柄清理与结构体回收一起执行。
- 不要把 `destroy1()` 当作可分配结构体的析构函数：它只是普通方法，既不会自动触发 `onDestroy()`，也不会回收结构体实例。`destroy1()` 仅可用于 `struct X []` 这类静态管理器的内部 UI 清理流程。
- 不要自定义 `destroy()`。

## 本地/异步分支的经典 JASS 句柄对等（OOS 硬规则）

- `GetLocalPlayer()` 分支、本地 UI 回调（`onClick/spClick/onEnter/spEnter/onLeave/spLeave`）、`unitSelect.onAsync*` 及仅由这些路径调用的 helper 内，禁止让不同客户端以不同次数创建、获取、注册、销毁或释放经典 JASS handle/agent。
- 即使同一分支内马上 `Destroy*` / `Remove*` / `Release*` 也不安全；句柄分配序列已经发生分叉。本地双开可直接报句柄不对等，线上也可能被后续 HandleID、单位组枚举、目标选择或世界对象创建放大成 OOS。
- 重点审查 `Create*`、`AddSpecialEffect*`、`Location/Rect`、`Condition/Filter`、`TriggerAddAction`、`TriggerRegister*`、`DialogAddButton`、`QuestCreateItem`、`MultiboardGetItem/MultiboardReleaseItem`，以及内部隐藏这些调用的 helper。普通 `GetTriggerUnit/GetOwningPlayer/GetLocalPlayer` 等只返回既有句柄的 getter 不按“新分配”机械误报。
- 获取/释放 agent handle 时，必须在所有客户端以相同顺序和次数执行；只把不产生新经典句柄的展示 setter 放进本地分支。例如：

```c
multiboarditem mbi;

mbi = MultiboardGetItem(board, row, 0); // 全端等量获取
if (p == GetLocalPlayer()) {
    MultiboardSetItemValue(mbi, text);  // 仅展示内容本地化
}
MultiboardReleaseItem(mbi);             // 全端等量释放
mbi = null;
```

- 禁止把 `MultiboardGetItem` 和 `MultiboardReleaseItem` 一起包在 `p == GetLocalPlayer()` 内；同理禁止仅本地创建/销毁 timer、trigger、group、effect、location、dialog/button、boolexpr、event、triggeraction 等经典句柄。
- DzFrame/UI API 使用的整数 frame ID 不等同于经典 JASS handle；按 UI 异步规范审查，不要仅凭“本地创建 frame”套用本节。但若 helper 同时创建经典句柄，经典句柄部分仍必须全端对等。
- 审查必须跨 helper 追踪完整调用链，不能只搜索 `GetLocalPlayer()` 同一函数。`MemoryLeak` 的存活数量只能作为辅助证据；立即释放的瞬时不对等可能只反映在双端 `handlemax` 差异，不能代替静态审查和双人复测。
