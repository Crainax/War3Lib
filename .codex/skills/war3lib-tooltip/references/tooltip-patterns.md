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

原生技能短副卡：begin模块owner，slot0.layoutText后setNarrowWidth，placeLeftOfNative，再commit。保留当前悬停原生帧，仅对应leave关闭。自定义技能主卡的额外属性直接并入footer。

悬停数据刷新：先确认owns，更新原会话；同owner保留旧前缓冲直到新内容就绪。目标翻页/销毁则清理自己的owner。不要在同步玩法流程创建、销毁或测量本地UI。

War3Lib回归：TooltipV2_Test覆盖布局/所有权/池/性能/网格/MetaRow，TooltipHub_Test通过真实组件注册回调覆盖翻页、关闭、乱序leave与层级；TooltipMetrics_Test是实机getter探针。Xlimon业务视觉仍须单独实机验收，编译不等于截图通过。
