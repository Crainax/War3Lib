# 匿名函数与资源归属

以下片段位于 Zinc 函数体内，局部变量在各自函数开头声明。示例在全端同步路径运行。仅本地 UI 分支不能照搬创建经典句柄的代码。

## 同步枚举

```jass
group g = CreateGroup();
GroupEnumUnitsOfPlayer(g, Player(0), null);
ForGroup(g, function () {
    unit u = GetEnumUnit();
    // 处理当前单位。额外数据按 callback-params.md 选择上下文。
    u = null;
});
DestroyGroup(g);
g = null;
```

`ForGroup` 中读取 `GetEnumUnit()`，枚举筛选器中读取 `GetFilterUnit()`。示例组由本函数创建。传入的组、池中的组、包装函数接管的 Filter 各按所有权处理。确认封装是否已经释放 boolexpr，避免重复释放。

## 单次与周期计时器

```jass
timer t = CreateTimer();
TimerStart(t, 0.25, false, function () {
    timer expired = GetExpiredTimer();
    PauseTimer(expired);
    // 读取并解绑本任务的数据，按需保存到局部变量。
    DestroyTimer(expired);
    expired = null;
});
t = null;
```

周期计时器使用 `true`。继续运行的 tick 仅清理本次局部引用，终止或取消时再走上述解绑和释放。LH 的 `edit/game/Diffculty.j` 中 `UnlimitSlienceTianyan` 可用于对照两条路径。

## 触发器与就绪通知

```jass
trigger tr = CreateTrigger();
TriggerAddCondition(tr, Condition(function () -> boolean {
    // 同步执行本次操作
    return true;
}));
TriggerEvaluate(tr);
DestroyTrigger(tr);
tr = null;
```

- `TriggerEvaluate` 执行条件链。需要后续条件继续时返回 true。action 走对应事件或 action 调用，不能指望 evaluate 调用 action。
- 临时触发器由调用方回收。长期事件触发器保留到注销。不要在每次事件结束后销毁长期注册。
- 若 API 约定一次性就绪通知，尚未就绪时加入待通知列表。就绪后先切换状态并取出待通知列表，再分发，避免回调内新增订阅重复触发。已就绪时新订阅立即调用一次，不再入队。可参考 LH 的 `edit/platform/Mall11.j` 中 `mallItem.onReady`。
- 在允许立即调用的注册点，先初始化回调所需状态。测试提前注册、就绪后注册、通知中再次注册这三条路径。
