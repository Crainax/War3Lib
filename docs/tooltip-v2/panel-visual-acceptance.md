# TooltipV2 大面板层级与生命周期验收

> 历史阶段记录（2026-12-03 瘦身重构之前）。当前接口、布局和实测结论以 [瘦身与统一路由验收](refactor-acceptance.md) 为准。

本轮仅增加独立 TooltipPanels_Test 与 VERSION_UNITTEST 下的赛季商品只读帧入口。保持正式数据、生产焦点轮询及 Tooltip 皮肤/字号/宽度。

双端 `20261203-082753-B-2ec9ca`：P1/P2 74/2 项断言零失败，后续同步单位 handleID 均为 1052660，未观察到 OOS，归属清理成功。

P1执行本地界面断言，P2作为同步对照，不表示P2重复全部UI操作。UNITTEST/vjassc 与生产 ALPHA/vjassc 均通过；测试入口和原编译模式已恢复。

| 场景 | 会话 | 看图结论 |
|---|---|---|
| [setting-overlay](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/setting-overlay.jpg) | 20261203-082818-A-38da5a | 实际设置说明覆盖设置面板中部，标题/正文/分隔线/三切片完整；已修正第一张未真正重叠的夹具坐标。 |
| [shop-overlay](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/shop-overlay.jpg) | 20261203-082248-B-490d35 | 实际赛季商品装备卡覆盖商城内容区，等级/品质、正文、金币价格和说明页脚完整；未触发购买。 |
| [hero-overlay](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/hero-overlay.jpg) | 20261203-082350-A-8a17df | 实际英雄选择器推荐技能卡覆盖英雄网格，图标、元数据、正文及端帽完整。 |
| [card-overlay](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/card-overlay.jpg) | 20261203-082905-A-fee155 | 外部技能提示覆盖真实三卡选择面板，标题、图标、元数据和正文位于卡牌上层；不是系统鼠标悬停验收。 |

四场独立视觉局均 PASS、cleanup.success=true。截图中 Tooltip 刻意覆盖面板以检查层级；正式近控件定位在同一用例的 near 阶段以日志断言覆盖。保留现有半透明背板，因此部分下层内容可透出，不是下层遮住 Tooltip。

## 覆盖和边界

- SettingFrame 使用实际 settingItemView 注册的 enter 回调，验证真实描述、切 tab 清理和关闭时保留外部 owner。
- SeasonShopUI 使用正式 S3 商品和真实 enter/leave，验证迟到 leave 不误关新商品、关闭清理和外部会话保留；不购买、不写存档。
- HeroSelectorBridge 使用实际左侧选择与推荐技能/BP回调，验证切 owner、迟到 leave、关闭/重开。首次 Bridge trigger 注册全端执行。
- CardSelector 的正式 tick 按真实鼠标焦点清理 hover。自动化层级图使用外部 owner，另在同一回调中断言卡片 owner 随收起清理、销毁不误关外部提示；不声称真实鼠标命中已验收。

## 失败证据与修正

- 首张 setting-overlay 日志 PASS，但位置落在面板旁，不能证明遮挡关系。保留原图，修正夹具坐标后重拍并逐张检查。
- 首轮双端在 card-near/card-overlay 失败；原因是夹具人工 enter 随后被真实焦点轮询正常 leave。旧卡牌截图局因此没有 Ready，最终超时。两次失败及清理记录均保留在仓外归档原 evidence/panel-scenes-20261203/failed/ 中。修正的是夹具测试域，不改变生产逻辑或弱化正式 hover 规则。

## 全线迁移状态

Museum由正式业务图覆盖，本轮补齐Shop/HeroSelector/CardSelector/SettingFrame层级。后续普通技能双新卡及真实悬停已完成，见[最终验收报告](full-migration-acceptance.md)。历史失败、原始日志和源码哈希已移至[仓外归档](ARCHIVE.md)。
