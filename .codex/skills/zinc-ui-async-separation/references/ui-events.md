# 开发或修改 UI 的显隐、回调、生命周期及同步边界

## 同步边界

- 保持 `UI 展示层` 与 `数据/游戏状态层` 分离。
- 把 `GetLocalPlayer()` 分支内的逻辑视为异步本地逻辑；禁止在其中修改同步状态（单位、计时器、全局对局数据等）。
- `show/hide/refresh` 等 UI 生命周期方法禁止做业务数据写入；尤其禁止在 UI 操作链路内执行 `DzAPI_Map_Store*`和其他会导致数据变动的操作。
- 在 UI 回调里只做三类事情：
1. 本地 UI 更新（show/hide/text/texture/位置）
2. 事件参数写入（`currentPosAsync` / `args*` / `eventdata.bind*`）
3. 触发异步到同步桥接（如 `syncBus.DzSyncDataEx`）

## 本地 UI 路径的经典 JASS 句柄对等（OOS 硬规则）

- 本地 UI 更新不等于允许本地创建经典 JASS handle/agent。`GetLocalPlayer()`、`on*/sp*`、`unitSelect.onAsync*` 及其专属 helper 内，禁止不同客户端不等量执行 `Create*`、`AddSpecialEffect*`、`Location/Rect`、`Condition/Filter`、`TriggerAddAction`、`TriggerRegister*`、`DialogAddButton`、`MultiboardGetItem/ReleaseItem` 等句柄分配、注册、获取或释放操作。
- “获取后立即释放”仍会使句柄分配序列不同，不能视为安全。本地双开可能直接报句柄不对等；线上未报错也不能反推安全。
- 需要每玩家显示不同的 multiboard 内容时，所有客户端必须以相同顺序执行 `MultiboardGetItem` 和 `MultiboardReleaseItem`，只把 `MultiboardSetItemValue` 放在 `p == GetLocalPlayer()` 分支内。调用方也不得在进入该函数前按本地玩家提前返回。
- DzFrame/UI 的整数 frame ID 与经典 JASS handle 分开分类；本地创建 DzFrame 仍按本 skill 的 UI 生命周期和同步边界规则审查，但不因 frame ID 本身自动判为经典句柄 OOS。
- 审查本地回调时必须继续追踪 helper；helper 内隐藏句柄创建与在回调正文直接创建具有同等风险。

## Simple UI 显隐注意事项

- 对 `uiImage.createSimple` / `uiText.createSimple` / `uiBtn.createSimple` 创建的控件，禁止直接调用 `.show(true/false)` 作为显隐手段。
- 原因：`show()` 底层走 `DzFrameShow`，在部分 simple 原生链路会触发本地函数报错。
- 推荐做法：显隐改为 `clearPoint + setPoint`，显示时放回目标锚点，隐藏时移到屏幕外（例如 `DzGetGameUI()` 左下角外）。
- 对 `uiBtn.createSimple` / `SIMPLEBUTTON` 要更严格：不要用两个相对锚点依赖 image/text 去撑开点击区域，显示时优先 `setSize(固定宽高) + setAbsPoint(绝对坐标)`。
- 隐藏 `uiBtn.createSimple` 时不要只 `clearPoint + setAbsPoint`，旧 hit rect 可能残留并截断原生单位面板 hover/click；先 `setSize(0.001, 0.001)` 再移出屏幕。
- 若出现“贴图/文字已经消失，但鼠标仍有点击声或挡住 UnitPanel/Attr 图标”的现象，优先检查 simpleButton 点击矩形是否没有被固定尺寸/缩小尺寸刷新。
- 初始化后必须做句柄保护：若 `obj == 0` 或 `obj.ui == 0`，立刻 `return`，禁止继续 `setTexture/onClick/show` 链式调用。
- 若报错栈含 `DzFrameShow -> s__uimage_show / s__uitext_show / s__uibtn_show`，优先按“simple 调用了 show”定位。

## 开局/难度阶段 DzFrame 绑定时机

- 不要在 `onInit()`、地图开局短 timer、`AfterChooseDiff()` 的同步主链路中批量创建 `DzFrameBindWidget` 到世界单位的 UI，尤其不要在 HeroSelector 创建前创建绑定到商店/NPC/马甲单位的框。
- 休闲模式会在选难度后隐藏全图单位；如果此前已把 frame 绑定到这些单位，再叠加每帧 `DzGetUnitUnderMouse()` / `DzFrameShow()` 刷新，容易导致客户端卡死或未响应。
- 把“数据初始化”和“本地 UI 绑定创建”拆开：同步数据可用短 timer 分帧初始化；`DzFrameBindWidget`、商店头顶文字、世界单位跟随 UI 应在首次真正需要刷新/显示时懒创建。
- 每帧 UI 刷新函数必须先做轻量 guard：没有任何已创建 frame root 时直接 `return`，不要提前调用 `DzGetUnitUnderMouse()` 或遍历显隐。
- 若必须在难度确认后预热数据，每 tick 只处理少量在线玩家/对象；不要把多玩家随机表、frame 创建、单位显隐挤在同一帧。
- 排查“只在休闲模式卡死，普通难度正常”时，优先检查休闲模式隐藏单位与 `DzFrameBindWidget`、世界单位绑定 UI、每帧鼠标检测之间的交互，而不是只看难度数值逻辑。

## 事件绑定选择

- 无数据绑定的事件用 `onClick/onEnter/onLeave`。
- 需要携带绑定数据（frame -> eventdata -> 业务参数）时用 `spClick/spEnter/spLeave`。
- 使用 `sp*` 时，先绑定 `uiHashTable(frame).eventdata`，再在回调中解包；禁止直接依赖外层局部变量闭包。
- 不需要 `frame` / `eventdata` 的回调必须优先复用具名 `code`：例如 `.onLeave(function Foo.clearTooltip)`，避免每个控件生成一层只转发的 lambda。
- 需要 `frame` 的 `sp*` 回调也优先传具名 `uiEvent`：例如 `.spEnter(uiEvent.FooOnEnter)`；不要写 `.spEnter(function(integer frame) { Foo.onEnter(frame); })` 这类每个控件一份的纯转发包装。
- 若目标逻辑在 struct method 中，为兼容 vjassc/jasshelper，抽一个库级 `public function FooOnEnter(integer frame)` 再以 `uiEvent.FooOnEnter` 传入；多个控件共享这个适配函数。
- 只有在确实需要适配参数、临时组合多步逻辑、或写入一次性参数槽时，才使用匿名 lambda；重复出现时抽成具名静态方法。

## 异步转同步（本地事件出网）

- 本地点击/交互不直接执行业务数据修改；先编码 payload 并发送（示例：`syncBus.DzSyncDataEx(channel, payload)`）。
- 在 `onDataSync(channel, ...)` 中解码并做权限校验（owner/player/对象存在性），通过后才触发 `trClick/trClose/trBtn1` 等同步逻辑。
- payload 至少包含三段信息：
1. 事件类型（如 `D/C/F/L/R`）
2. 对象标识（如 `sd`、英雄索引）
3. 位置信息（如 `pos`）

## 回调参数传递

- 为匿名回调准备静态参数槽（如 `currentSDAsync/currentPosAsync/argsHeroIndex`）。
- 触发器前写入参数，触发后按需清理或覆盖，避免跨回调污染。
- 提供统一读取函数（`Get*Async` / `Get*Pos`）给外部逻辑层。

## 生命周期与清理

- 销毁 UI 时，补发必要的离开事件（若存在“进入未离开”状态）。
- 销毁顺序保持“子组件 -> 主组件”，并把句柄置零。
- 本地 UI 关闭仅处理本地资源；同步状态变更交给同步事件处理器。

## MouseMenu 层级与回调回归经验

适用于普通 Frame 菜单、共享悬停底图及类似 UI 的 review/重构。参考 `Jass/ui/composite/menu/MouseMenu.j`、`MouseMenu_Test.j`（修复提交 `049c38b`）。

### 悬停底图遮挡文字

- MouseMenu 曾在 review 中给 `BACKDROP`、`TEXT`、`BUTTON` 添加 `DzFrameSetPriority`，随后出现“仅悬停行文字被整块底图盖住”。保留优先级、只把文字改挂按钮下面未解决；撤掉菜单内全部手动优先级，恢复原同父级结构和创建顺序后，用户实测恢复正常。
- 对已经正常显示的这类菜单，不要仅为“显式层级更可靠”添加优先级。不同 Frame 类型的优先级数值不能直接当成已验证的统一 z-index；也不能只凭文字是按钮子控件就断言一定在底图上方。这是该菜单的回归证据，不是禁止其他 UI 使用优先级。
- 收到“初版正常、review 后遮挡”的反馈时，先对照父级、创建顺序、优先级与 show/hide 的具体 diff，优先撤回引入回归的层级变更，不要叠加未经验证的父级调整。
- 编译成功、`DzFrameIsVisible` 为真、父级断言通过，都不能证明文字未被遮挡。层级变更需在游戏内检查普通/悬停状态、首中末行、单项和多项菜单；未实测时明确保留视觉验收项。

### 销毁重入与成对悬停回调

- `onDestroy()` 内的 `disposing` guard 只能阻止析构体重复执行；本项目生成的 `destroy()` 在析构返回后仍回收实例。不要将它描述成整个销毁操作已幂等，否则外部回调重入可能重复入池。
- MouseMenu 的约定是：清理/销毁期间 `isExist()` 返回 false，外部回调销毁持有引用前必须检查它。此约定不保护无条件重复调用原始 `destroy()`；不要为修复单个 UI 改动共享分配器或自定义 `destroy()`。检查回调期的实际可用性，并用销毁后连续分配得到不同实例 ID 的断言覆盖回收链表。
- 共享高亮遇到 `enter(1) -> enter(2) -> leave(1)` 时，仅丢弃旧行 leave 会漏掉旧项业务清理。应在进入新项前平衡旧项 leave，随后迟到 leave 只忽略已经完成的通知；重复 enter/leave 不重复获取或释放展示状态。
- 外部 leave 回调可能隐藏后重开、clear 后重建、销毁后复用同一结构体 ID，或重入另一行 enter。回调后不能只检查 `isExist()`；需检查本次事件是否仍有效，例如使用在这些状态变化及实例复用时更新的 revision，避免旧事件继续覆盖新高亮。
- 隐藏/清空前解除共享高亮对行的锚点，并清理本菜单拥有的鼠标输入状态；必要 leave 只补发一次。测试应同时验证通知顺序、重复通知、回调重入、Frame/Esc 回收，不能仅断言最终高亮索引。MouseMenu 的 `s13` 可单独运行这些回归，`s1` 包含完整回归；编译通过不代表游戏内断言已经运行。
