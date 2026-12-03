# TooltipV2 全线迁移验收总报告

> 历史阶段记录（2026-12-03 瘦身重构之前）。当前接口、布局和实测结论以 [瘦身与统一路由验收](refactor-acceptance.md) 为准。

**开发与约定的验收 Gate 已完成。** 最新用户指令将普通技能“左新右原生”改为双新 Tooltip，覆盖原附件对应要求。War3Lib 与 Xlimon 均在主工作树 `feature/tooltip-v2`；提交、推送与合并按用户后续授权分别处理。

## 最终显示规则

- 普通英雄技能：右侧图文主卡，左侧可选“技能额外属性”窄卡；没有额外属性时仅新主卡。覆盖 ISpellMR、ISpell、额外天赋的登记技能，虚拟等级缺省时回退实际单位等级。
- 镜像与Intelligent专用天赋：保留专用新主卡、footer及自动施法附卡。
- 宠物9个右键提示技能 A044/A06f/A01t/A06g/A01s/A06h/A061/A06u/A055：右侧新图文主卡，左侧右键说明窄卡。
- 竞技场A06x在120层起的附加说明：右侧新主卡，左侧挑战下一层/达到上限说明。生产中 `placeLeftOfNative` 调用已为0。
- 原生移动/攻击等系统命令、未接管消耗品及竞技场低层无附卡提示保持原交互；本次全部迁移的是原有“左窄自定义＋右原生”组合，不宣称引擎所有提示均已替换。底层原生附着API仍供其他调用方使用。

两卡直接由稳定根帧按宽高、缩放后间距和底边联排，不再以原生框宽度决定位置。宽度仍为内容0.2225/外宽0.2385，标题/正文/副标题字号0.012/0.010/0.009，与前次批准版本一致。

## 当前有效验证

以下证据路径均相对于仓外ZIP中的 `tooltip-v2/evidence/`；打开方式与校验值见[归档说明](ARCHIVE.md)。

| 验证 | 权威证据 | 结果 |
|---|---|---|
| War3Lib UNITTEST/vjassc及最终核心双端 | business-scenes-20261203/final-core-compile.log；20261203-080442-A-f57bf5 | 334/328项，零失败，无观察到的OOS |
| 真实组件回调/50格网格 | 20261203-073144-A-ab57e4；20261203-073151-B-6158e2 | 210/15项，清洁截图已查看 |
| Xlimon生产ALPHA/vjassc | double-new-20261203/double-new-alpha.log | PASS |
| 完整TooltipBusiness双端 | 20261203-121623-A-80aaf2 | 80/3项；同步单位ID均1051698；无观察到的OOS |
| 宠物9技能及竞技场开放/封顶分支双端 | 20261203-122634-A-f38e02 | 114/2项；原始日志含精确分支断言和同步单位ID；无观察到的OOS |
| 普通技能真实鼠标悬停 | 20261203-122159-A-81a97a | 9项；真实enter记录；双新卡截图已查看 |
| 宠物/竞技场单客户端视觉 | 20261203-121856-B-fe223e；20261203-122636-B-17df07 | PASS，逐图查看，两卡底对齐、无明显遮挡/裁切 |
| 高层面板完整双端 | 20261203-082753-B-2ec9ca | 74/2项，同步单位ID均1052660，无观察到的OOS |
| 数值宿主回归 | final-audit-20261203/tooltip-numbers-host.log | 14项及缺失/截断/版本保护通过 |
| 旧符号及保护区 | completion-audit-20261203/scan；protected-regions.json | 旧类型/调用/stack/原始成员/工厂为0；保护区符合约束 |

当前所有列名实机局 result=PASS、cleanup.success=true，地图副本清理成功。双端P1/P2断言不同是本地UI与同步对照分工；未声称全业务排列或所有物品都逐一实测。测试入口与编译模式已恢复。失败和被替代轮次仍保留原始结果。

## 逐图验收入口

| 场景 | 图片/报告 |
|---|---|
| 普通技能真实悬停双新卡 | [最终实机图](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/TooltipV2-Ordinary-DoubleNew-RealHover-20261203-122159-A-81a97a.jpg) |
| 宠物右键双新卡 | [实机图](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/TooltipV2-Pet-DoubleNew-20261203-121856-B-fe223e.jpg) |
| 竞技场开放下一层双新卡 | [实机图](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/TooltipV2-Arena-DoubleNew-R2-20261203-122636-B-17df07.jpg) |
| MetaRow/窄卡/右1左2/网格 | [核心Gate图](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/stage1-grid-meta-narrow.jpg) |
| 50格愿望单形态 | [清洁网格图](D:/War3/Reports/War3Lib/UI截图/TooltipV2-final-20261203-133416/20261203-073151-B-6158e2.jpg) |
| 技能、装备/Ctrl、图鉴、Selector、技能商店 | [八场业务逐图记录](business-visual-acceptance.md) |
| SettingFrame/Shop/HeroSelector/CardSelector | [大面板逐图记录](panel-visual-acceptance.md) |

原生B方案真实悬停图确有左新右原生，整局因原生左坐标getter返回0导致1项断言失败，保留在仓外归档的double-new证据目录20261203-120553-A-9297c7。此失败不改写成PASS；最新方案通过两个新根帧的实际宽度与锚点验证。竞技场首轮默认难度下两例均走封顶分支，后续设置难度8并增加精确标题断言，开放121层和封顶130层分别通过。

## 工作区、清单与删减

War3Lib HEAD=2aade2dd7d01851995cdc848066f3189f576e373，包含a7f2bac/2aade2d字体兼容提交；Xlimon HEAD=de1ce4020aaf598d29842aef0ccb391f4c339806。旧worktree仅作detached备份。Xlimon本地develop与origin/develop的594d89b9版本提交分叉，未擅自整合远端版本；不声称远端同步。

| 范围 | 文件数 | 已跟踪增/删 | 未跟踪新增文本行 |
|---|---:|---:|---:|
| War3Lib | 66 | +334/-859 | 2775 |
| Xlimon | 93 | +1867/-3512 | 536 |

[完整文件清单](changed-files.md)保留迁移时的路径、状态和代码行数快照。逐文件SHA256、全部编译/实机索引、原始日志、JSON与失败轮次均已移至[仓外归档](ARCHIVE.md)，不纳入本次源码提交。下表和各场景说明保留原验收会话编号，最终截图已移出项目，位置见[资源与截图](resources.md)。

统计相对HEAD，含任务前已有未提交修改，不能全部归因本次迁移。可精确确认退场的旧Tooltip.j/cfg、TooltipStack.j/cfg、Tooltip_Test.j共五文件630行。保留范围外修改、pelican-ride.html、用户构建配置及独立非Tooltip边框。

## 原理与性能结论

- 稳定根帧、双缓冲内容、延迟真实尺寸测量、连续两次稳定后原子提交；首次等待1帧，最多90轮，不保证一帧完成布局。
- 全局最多3个永久懒创建根帧，100次owner切换仍为3根；乱序leave/关闭按owner保护。
- 核心pendingCount/dirtyGroups/groupsChanged与Hub dirty/revision守卫在空闲直接返回；实机验证空闲不遍历布局，不宣称FPS百分比提升。
- 三切片缓存模式与贴图，字号缓存，按实际创建块数prepare/destroy；MetaRow最多3组、GridBlock灰态/名称/复用均已覆盖。
- 三卡右1左2叠放；近控件翻侧夹紧；Selector双侧不足回退上方以避开按钮。独立实例仍保留生命周期/版本保护的align。
- 10张安装BLP与源资产逐字节相同；冷却/范围为32×32透明徽章，已打包回读。核心/Hub源哈希仍对应此前有效实机证据；本轮修改范围由double-new/source-hashes.json绑定。

本次真实鼠标只验普通英雄技能；其他场景是实际组件注册回调与游戏画面验收。真实窗口拖动及全部业务鼠标操作没有扩大为已验收承诺。
