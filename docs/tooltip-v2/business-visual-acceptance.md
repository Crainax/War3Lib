# TooltipV2 业务视觉验收（当前约定已验收）

> 历史阶段记录（2026-12-03 瘦身重构之前）。当前接口、布局和实测结论以 [瘦身与统一路由验收](refactor-acceptance.md) 为准。

宽度：外宽0.2385；字体：标题0.012、正文0.010、副标题0.009。两仓feature/tooltip-v2，未提交/推送/合并。

以下为每个场景自身完成标记后的独立单客户端验收；不能代替完整业务双端OOS验收。

| 场景 | 会话 | 结果 | 看图记录 |
|---|---|---|---|
| [skill](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/skill.jpg) | 20261203-080125-A-2cd5fa | PASS / cleanup成功 | 头图、标题、100蓝耗/60秒冷却/600范围同行，正文完整。 |
| [equipment-set](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/equipment-set.jpg) | 20261203-080017-B-0ed0e4 | PASS / cleanup成功 | 两卡底对齐，品质、主属性、背景说明、价格/升级费用和灰态套装网格完整。 |
| [equipment-ctrl](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/equipment-ctrl.jpg) | 20261203-075759-A-ce44e1 | PASS / cleanup成功 | Lv.16→17合为一张卡；当前/下级属性、淡分隔线和唯一背景说明/费用完整。 |
| [museum-set](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/museum-set.jpg) | 20261203-075801-B-c6240d | PASS / cleanup成功 | 真实图鉴上层显示两卡，靠近目标图标，套装网格与装备卡未被面板遮挡。 |
| [museum-status](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/museum-status.jpg) | 20261203-075854-A-85c76b | PASS / cleanup成功 | 装备与未入库状态合为一张卡，靠近目标图标，页脚完整，未被图鉴面板遮挡。 |
| [selector-above](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/selector-above.jpg) | 20261203-075902-B-86ec50 | PASS / cleanup成功 | 单卡置于悬停图标上方，图标可见、正文与页脚完整；沿用半透明背板。 |
| [selector-side](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/selector-side.jpg) | 20261203-080632-A-160d8f | PASS / cleanup成功 | 两侧放不下标准宽双卡时回退面板上方；三个选择图标、面板标题与关闭按钮可见，双卡底对齐且未裁切。 |
| [spellshop](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/spellshop.jpg) | 20261203-080101-B-17eb41 | PASS / cleanup成功 | 当前等级在左、Lv.5→6在右，金币图标/花费进入下级卡，无中间费用卡。 |

## 普通技能双新卡与补充场景

- 用户最新要求替代先前B方案。完整业务双端80/3项通过；天赋与镜像分流保留，无附加属性时普通技能显示单新主卡。
- [普通技能真实悬停](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/TooltipV2-Ordinary-DoubleNew-RealHover-20261203-122159-A-81a97a.jpg)：9项通过，实际enter日志，右主卡与左窄卡底对齐，范围+15%/最终伤害+20%完整，原生主卡避让。
- [宠物右键](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/TooltipV2-Pet-DoubleNew-20261203-121856-B-fe223e.jpg)：两卡正文、分隔线、端帽正常；9技能全量双端覆盖。
- [竞技场开放下一层](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/TooltipV2-Arena-DoubleNew-R2-20261203-122636-B-17df07.jpg)：高难度121层分支，两卡底对齐，无文字重叠或裁切；130层上限另由双端断言覆盖。
- 最新工具技能双端20261203-122634-A-f38e02共114/2项通过。所有上述会话result/cleanup/map-cleanup通过。
- 普通技能是真实人工鼠标，其余新增截图调用实际注册业务回调，不宣称已逐一人工悬停。

原始日志、旧失败轮次与源码指纹见[仓外归档](ARCHIVE.md)。本页保留最终截图和实测边界。
