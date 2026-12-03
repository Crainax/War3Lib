# TooltipV2 使用示例

```jass
// enter：owner取真实图标帧，回调结束前完成定位。
if (tipUI.begin(owner)) {
    tipUI.slot(0).layoutCard(art,title,subtitle,body).setFooter(status);
    tipUI.slot(1).layoutText("附加信息","",details);
    tipUI.placeNearFrame(owner,false);
    tipUI.commit();
}
// leave：不能hideAll误关另一面板。
tipUI.hideByOwner(owner);
```

Selector：在实际enter/leave回调内用 `GetSelectIconFrameAsync()`；begin之后、commit之前调用 `PlaceSelectTooltipAsync()`。对话框同步点击后的本地刷新从 `uidialog.getItemFrame(pos)` 重新取当前页帧。HeroSelector回调借用 `heroData.argsFrame`，结束即清零。

原生技能由 NativeTooltipRouter 以当前命令按钮帧为 owner；slot0 是图文主卡，额外属性/右键提示借 slot1 窄卡。专用模块返回是否接管，通用兜底不得覆盖。

悬停数据刷新：先确认owns，更新原会话；同owner保留旧前缓冲直到新内容就绪。目标翻页/销毁则清理自己的owner。不要在同步玩法流程创建、销毁或测量本地UI。

War3Lib回归：TooltipV2_Test 覆盖单卡核心、网格与 MetaRow；TooltipHub_Test 覆盖一至三卡、翻页、关闭、乱序 leave 与层级；TooltipLatency_Test 测当帧避让、1~2 帧切换和尺寸稳定性。历史尺寸探针已移入仓外归档。Xlimon业务视觉仍须单独实机验收，编译不等于截图通过。
