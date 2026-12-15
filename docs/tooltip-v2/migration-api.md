# TooltipV2 迁移中的业务接口

本次迁移在两仓主工作树 `feature/tooltip-v2` 完成。旧 `Create*Tooltip` 工厂及旧 Tooltip/Stack 已在源码零引用检查后删除；业务使用下面的借用式填充入口。

## 所有权与提交

```jass
if (tipUI.begin(owner)) {
    FillEquitTooltip(tipUI.slot(0),it,0,0,"",true,true,"",footer);
    tipUI.commit();
}
```

slot 和 Fill 返回值都是借用，不能保存为模块 static tooltip，不能 destroy。离开用当前事件对应的 owner 调用 `tipUI.hideByOwner(owner)`；关闭或翻页遍历自己控件的 owner，不能 hideAll 误关其他面板。

## 技能公式与范围

技能卡的范围图标读取 `SPELL_BASE_DAMAGE_RANGE_KEY`。同步初始化写入技能的初始伤害范围；查不到范围时省略该图标。公式读取 `SPELL_FORMULA_TYPE_KEY` 与当前等级的系数表，用 `setFormula(text)` 放在正文和 `setFooter(text)` 之间。公式和页脚各自按需显示淡分隔线。

## 新工厂

- `FillAbilityTooltip(tooltipV2 tip, integer abilityID, integer abilityLevel, integer limitLevel, string subtitle, string extraDesc, integer hotkeyID) -> tooltipV2`：图标/等级标题/描述，按物编等级读取蓝耗、冷却、施法距离或影响区域，最多三组 MetaRow。突破与额外说明进入 footer；原 subtitle 有条件说明时在 MetaRow 出现后转 footer，避免丢失。
- `FillAbilityResearchTooltip(tooltipV2 tip, integer abilityID, string extraDesc) -> tooltipV2`：复用上述图文/元数据，替换成 Researchtip 和不带等级的标题。
- `FillEquitTooltip(tooltipV2 tip, item it, integer itemTypeId, integer inputLevel, string title, boolean showPrice, boolean showDescription, string priceLine, string footerLine) -> tooltipV2`：品质/类型及卖价/结晶副标题、主属性正文，背景、附加说明和短套装效果按需分段。真实物品传 it，图鉴预览传 null + typeId。
- `FillSetTooltip(tooltipV2 tip, player p, integer setId, boolean usePlayerState, boolean showUnlockThreshold) -> tooltipV2`：套装图标/标题/总等级/效果，GridBlock 展示散件。虚拟替代散件保留冥渊啼血图标与名称，未拥有散件由 V2 自己管理灰态。
- `FillLockedChoiceTooltip(tooltipV2 tip, integer slot, string description) -> tooltipV2`：锁定选项文本卡。

## 顶部资源栏

在地图的同步 `onInit` 中调用 `resUI.hideNativeBar()` 可整体移走原生资源栏。只移走维修费用文字时调用 `resUI.hideNativeUpkeep()`。两种方式都支持 `resUI.setText(p,4,text)`，第四格只显示文字。地图仍可通过 `RES_UI_HIDE_1` 至 `RES_UI_HIDE_3` 禁用对应自定义槽。

前三格在 0 秒创建按钮。可提前同步注册 `resUI.onEnter(pos,func)` 和 `resUI.onLeave(pos,func)`。进入回调中取 `resUI.getButtonFrame(pos)` 作为 owner，在 `tipUI.begin(owner)` 填好内容后、`commit()` 前调用 `tipUI.placeBelowFrame(owner)`。整组按实测宽度居中，顶边距按钮底边 0.005，自动夹紧并避让原生提示。离开时调用 `tipUI.hideByOwner(owner)`。

## Selector

`GetSelectIconFrameAsync()` 只在 enter/leave/销毁补发 leave 的回调域提供图标 owner。`PlaceSelectTooltipAsync()` 优先图标上方；双卡或上方空间不足时基于整个 Selector 主框左右翻侧、底对齐，再执行屏幕夹紧。两侧均无法容纳标准宽双卡时，若图标上方有空间则回退上方，避免夹紧后盖住选择图标。

纯单卡入口可直接使用 `ShowSelectorAbilityTooltip(abilityID,level,limitLevel,subtitle,footer)` 或 `ShowSelectorEquitTooltip(it)`。其他组合在 begin/commit 之间使用 Fill，并调用 `PlaceSelectTooltipAsync()`。

核心底层为 `tipUI.placeNearFrameInPanel(frame,panel)`；普通图鉴仍用 `tipUI.placeNearFrame(iconFrame,false)` 贴图标侧边。库存回调包含程序化刷新，因此用 `DzFrameGetItemBarButton(itemBtns.getCallbackPos()-1)` 作为 owner，不依赖 Dz 事件上下文。

## 按等级物编查询

`GetAbilityManaCostAtLevel`、`GetAbilityCooldownAtLevel`、`GetAbilityRangeAtLevel` 将请求等级限制到物编 levels，保留有效的零值。正式SLK只有1~4级列，高等级以第4级为默认并合并war3map.w3a的精确等级覆盖；Lua启动时解析一次，查询不分配句柄。距离优先Rng，缺省零时取Area。旧 GetAbilityCool/GetAbilityManaCost 的一级行为保持不变，避免连带改变玩法冷却。

三级物编探针覆盖 Cost={50,0,125}、Cool={8,4,0}、Rng={600,0,900}、Area={0,350,700}；双端实机通过。真实技能、装备/Ctrl、图鉴、Selector与技能商店已有独立视觉证据，见 [业务验收](business-visual-acceptance.md)。普通技能现按用户2026-12-03最新要求使用双新卡（无附加属性时单卡），当前验证与截图见full-migration-acceptance.md。


## 独立控件与对话框

- `uidialog.getItemFrame(pos)`：仅本地借用当前页对应按钮，位置不在当前页/实例失效时返回0。同步点击后的本地显示使用这个入口，不能读取旧GetUIDialogFrameAsync上下文。关闭/翻页/刷新先补发带真实按钮帧的leave。
- `GetMopupIconFrameAsync()`：扫荡图标enter/leave回调内借用；无效数据返回0。


## 复杂业务迁移补充

- 分段卡的 setSection(index, text) 支持从上到下三个独立淡线段（0..2），空段自动省略。setFormula 对应段 0，setFooter 对应段 1。
- `GetAbilityExtraTooltipText(unit, abilityID)`：仅返回当前额外属性、不可删除与借用剩余时间快照，不创建帧或注册计时器。镜像/专用天赋把它放入FillAbilityTooltip的extraDesc；普通英雄技能放入slot1窄卡，与slot0新主卡联排。
- `heroData.argsFrame`：HeroSelector右侧图标及BP区enter/leave回调内借用，结束即归零。刷新右侧数据与关闭会释放相关帧owner。
- MetaRow会取代纯文本副标题；装备品质/类型和金钱/结晶统一使用纯文本副标题，不调用MetaRow替换品质。技能三项MetaRow已满时也用图标行显示升级价格。

## 普通技能双新卡（2026-12-03最新约定）

覆盖AbilityTool已登记英雄技能（ISpellMR、ISpell、额外天赋、绑定技能）；普通技能slot0为带图标/等级/MetaRow的主卡，slot1为可选技能额外属性窄卡。等级优先虚拟等级，否则读取实际单位技能等级。镜像与Intelligent专用天赋仍沿用主卡footer和自动施法卡。

`FillCommandAbilityTooltip(tip,abilityID)` 保留物编Tip标题并读取选中单位实际等级的Ubertip正文，仅已注册战斗技能显示非零蓝耗与冷却；工具技能不暴露内部去抖冷却，不把内部极大施法距离或无意义等级暴露给玩家。宠物9个右键提示与竞技场120层起的挑战说明由slot0主卡+slot1附卡组成，两个根帧统一由Hub布局，无需读取原生框宽度。低层竞技场、英雄工具技能和无右键提示的宠物技能由统一命令路由使用图文单卡兜底；原生物品也全部进入统一物品路由。基础命令及空槽的 ID 0 不接管。

物品栏的主卡在中键按下和松开时切换装备等级；升级资源窄卡与可选的完整套装卡共用左列右边缘。价格用 FormatNumber 在副标题同行显示。
