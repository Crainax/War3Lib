# 原始要求逐项验收矩阵

> 历史阶段记录（2026-12-03 瘦身重构之前）。当前接口、布局和实测结论以 [瘦身与统一路由验收](refactor-acceptance.md) 为准。

依据仓外归档中的 `full-migration-request.md`，不以阶段进度中的勾选替代源码、日志和截图证据。当前整体结论：**完成当前开发/验证目标**。2026-12-03最新用户指令以双新卡替代原附件的左新右原生方案；完整证据见full-migration-acceptance.md。PASS只限本行写明的范围；程序化回调不证明系统鼠标命中。

原始JSON、日志、源码哈希和阶段索引均位于[仓外归档](ARCHIVE.md)，以下文件名是归档内的证据定位，不是当前docs中的文件。提交目录保留最终结论与[改动清单](changed-files.md)。

| 原始条目 | 当前证据 | 结论与边界 |
|---|---|---|
| 主工作树整合、两仓 feature/tooltip-v2 | 当前 Git 分支/HEAD，file-inventory.json；旧 worktree 为 detached | PASS：实际开发在主仓。旧目录保留为备份，没有继续开发 |
| 保留字体兼容 a7f2bac、2aade2d | 两次 merge-base --is-ancestor 返回0，War3Lib HEAD=2aade2d | PASS |
| develop 起点、禁止自动提交/推送/合入 | War3Lib 本地 develop=2aade2d；Xlimon 本地 develop=de1ce402；HEAD未改变 | 已保持本地起点与未提交状态。Xlimon origin/develop=594d89b9 与本地分叉，未自动整合远端版本提交；不声称已同步远端 |
| 先读审查/技能约束 | 执行记录、现有编译/游戏队列/owner清理证据 | 已执行；不使用原生桌面自动化 |
| 本地渲染与同步分离 | TooltipV2/Hub只操作UI；双端334/328、组件210/15、面板74/2及同步单位ID | PASS于已覆盖路径；不推导所有业务排列均已运行 |
| regUpdate/regResize仅onInit注册 | TooltipV2.j末尾具名回调；TooltipHub.j onInit | PASS |
| ToastHint、Arena、TalentTab非Tooltip控件保护 | protected-regions.json与当前源码比对 | PASS：ToastHint整文件、Arena指定函数一致；Talent已学网格仅替换原生避让适配 |
| 普通英雄技能/消耗品原生交互 | 最新用户要求双新卡；普通技能真实悬停9项/截图；其余原生命令保留 | PASS：最新要求覆盖原附件对应条款 |
| 1.1.1 默认内容宽0.2225、外宽0.2385 | TooltipV2Theme.h；LuaLib theme.width=.18*1.325；当前核心实机宽度断言 | PASS |
| 1.1.1 像素换算常量化 | TIPV2_PX=.18/312；Skin/V2统一引用 | PASS。测试保留独立期望值用于校验 |
| 1.1.1 middle正值保护、allocate判空 | TooltipV2Skin.create/layout；窄卡中片实机断言 | PASS |
| 1.1.2 getVersion/back/canShow/转发包装清理 | 当前源码扫描；back仅局部参数/变量 | PASS |
| 1.1.2 测试只读API与专用字段生产隔离 | #if CURRENT_BUILD_VERSION == VERSION_UNITTEST；ALPHA编译 | PASS。没有使用始终为真的#ifdef VERSION_UNITTEST |
| 1.1.2 swap-remove守卫与slot清零 | TooltipV2/tooltipV2Group.onDestroy | PASS |
| 1.1.2 自由/分段布局图文单行居中 | placeBlock和MetaRow按实测高度差定位；图文截图 | PASS |
| 1.1.2 公开入口短注释 | V2/Hub的借用、提交、定位和销毁说明；migration-api.md | PASS |
| 1.1.3 pendingCount/脏状态/空闲O(0) | core onUpdate首个guard；Hub dirty/revision guard；实机两条idle断言 | PASS：空闲无实例遍历/布局；不是FPS或耗时百分比基准 |
| 1.1.3 显隐事件驱动 | show/commit/align/destroy触发visibilityChanged；空闲守卫 | PASS |
| 1.1.3 皮肤纹理与字号缓存 | lastCompact/textured、cachedFont与used银行上限 | PASS：源码契约；未声称测得GPU调用耗时 |
| 1.1.3 实际槽位循环 | prepare使用used/blocks，destroy使用used/metaUsed/gridLimit | PASS |
| 1.1.3 缩短测量等待 | TIPV2_MEASURE_DELAY=1，连续有效稳定读数后提交，失败有界90次；双端核心通过 | PASS：不是修改文字后立即读，也不保证一帧提交 |
| 1.2 全局三永久懒单例、极简门面 | TooltipHub pool[0..2]；100次owner切换、三根帧计数断言 | PASS；底层V2仍保留独立测试构造能力，业务经Hub借用 |
| 1.2 owner防乱序误杀 | hideByOwner/owns；真实组件迟到leave、关闭及外部owner测试 | PASS |
| 1.2 原生避让与归位 | nativeAvoid状态机，默认角(0,0)/归位(.8,.1625)；原生锚点断言 | PASS；普通技能双新卡的避让/离开归位由完整业务与真实悬停回归覆盖 |
| 1.2 顶/底对齐与缩放gap | 核心双/三卡、topAligned、gap缩放断言 | PASS |
| 1.2 右1左2、两列限制 | Hub.size==3分支，三卡占两列/侧卡上下定位断言，stage1图 | PASS |
| 1.2 近控件上方/侧边翻转/防出屏 | FrameCoordinates+Hub placeNearFrame(InPanel)；实际Selector修复前后图 | PASS。标准宽双卡两侧均不足时回退上方，避免夹紧覆盖图标 |
| 1.2 原生提示左锚 | placeLeftOfNative与底边.1625断言 | 组件PASS；真鼠标显示及普通技能业务入口未通过 |
| 1.2 左对齐，短标题居中 | V2 label对齐设置；标题/正文/图文实际截图 | PASS |
| 1.2 窄卡.13~.2225 | setNarrowWidth、实测重排、端帽/中片断言、stage1窄卡图 | PASS于基座；未代替原生技能业务图 |
| 1.2 GridBlock所有权与双缓冲 | 1~8列/32格每块，多块50格；灰态/标签/复用/销毁断言和图 | PASS |
| 1.2 1~3组MetaRow与纯文本副标题 | 三组->一组->零组断言；实际技能100/60秒/600三组图 | PASS |
| 1.2 五类大面板层级 | business-visual-acceptance.md Museum；panel-visual-acceptance.md其余四类 | PASS于实际重叠场景；CardSelector使用外部owner，不声称真实hover |
| 1.3 imagegen透明无框徽章 | 仓外素材来源目录的metadata/provenance.json与源PNG（见resources.md） | PASS，保留生成提示词与源文件 |
| 1.3 32×32 BLP、alpha/mipmap | provenance、当前BLP头尺寸、字节哈希；最终业务图 | PASS |
| 1.3 安装与打包依赖 | 10张BLP安装目录逐字节一致，Skin/V2依赖声明；badges-readback.log | PASS |
| 1.3 蓝耗/金币/木材复用原生图标 | TooltipV2Theme.h与工厂调用 | PASS |
| 1.4 War3Lib Gate | 当前源哈希核对；最终核心334/328双端、UNITTEST编译、stage1图 | PASS。Hub后续变更由08:04最终核心及Selector复验覆盖 |
| 2 三组件七调用迁移 | Selector/Museum/SevenDaySign源码及组件清单 | PASS |
| 2 悬停帧借用与关闭/翻页清理 | GetSelectIconFrameAsync、Selector/CardSelector生命周期；组件实机 | PASS |
| 2 编译与组件验证 | components-compile、components-runtime、selector-panel、retirement证据 | PASS于对应断言；不替代真实鼠标 |
| 3A 六共享工厂及八消费文件 | stage3a sources、当前88源码清单、ALPHA日志 | PASS |
| 3A 按等级数据与零项隐藏 | SpellUtils/tooltip_numbers，14项宿主测试、真实物编100/60/600断言 | PASS：只读展示查询，旧玩法一级查询未改 |
| 3A 装备图文/品质/说明与套装网格 | EquitTool/SetTool、装备与图鉴图 | PASS |
| 3A Selector贴图标/面板定位 | FiveChoice、Selector工厂、实际单卡/双卡图 | PASS |
| 3B 44单卡迁移与ALPHA | stage3b文件清单与对应编译日志；当前旧API扫描 | PASS于迁移/编译；没有宣称44个业务面板全部单独截图 |
| 3C 24多卡/特化迁移与ALPHA | 分批清单、当前ALPHA、旧调用零；完整业务双端80/3 | PASS |
| 3C 图鉴三联精简、贴图标 | ItemMuseum/WishMuseum/MythChances正文/footer；museum-set/status图 | PASS |
| 3C 装备Ctrl升级合一 | Equitment实际回调；Lv16->17单卡图、两条分隔线断言 | PASS |
| 3C 技能商店精简两联 | SpellShop实际5->6升级；当前/下级+金币/footer图 | PASS |
| 3C 镜像/Intelligent额外属性入footer | 专用分流保持，完整业务镜像与天赋回调均通过 | PASS |
| 3C 原生技能窄副卡（最新改为双V2） | 普通技能80/3业务回归、9项真实悬停；宠物/竞技场114/2 | PASS：有附加内容双卡，无内容主卡 |
| 3C 其余列名文件与CombineOption网格 | 当前清单逐文件列出；旧成员扫描零；ALPHA | PASS于迁移/编译，具体人工玩法未逐一验收 |
| 4.1 旧符号及原始成员零引用 | 最新scan_calls与.j/.h/.cfg精确扫描；final-audit-scan | PASS：生产/测试源码。历史报告和生成缓存不当作调用点 |
| 4.1 测试更新、删除旧五文件 | AbilityTool/EditTest/YDDMuseum/LootReveal/TooltipMetrics；六入口编译日志 | PASS；YDDMuseum人工F2用例不冒充自动断言PASS |
| 4.1 Tooltip/Stack退场与两技能文档更新 | 五文件不存在，HEAD可恢复；两套skill与四reference | PASS，明确删除旧文件630行 |
| 4.2 War3Lib核心双端与生产ALPHA | 最终334/328、panels-alpha.log | PASS |
| 4.2 六核心业务视觉：技能 | skill图：40px框、15px元数据、正文 | PASS |
| 4.2 六核心业务视觉：装备/Ctrl/套装 | equipment-set、equipment-ctrl | PASS |
| 4.2 六核心业务视觉：图鉴 | museum-set、museum-status | PASS |
| 4.2 六核心业务视觉：Selector | selector-above、selector-side及before图 | PASS |
| 4.2 六核心业务视觉：技能商店 | spellshop图 | PASS |
| 4.2 六核心业务视觉：英雄命令栏技能 | 20261203-122159-A-81a97a真实enter、9项与双新卡截图 | PASS，已逐图检查 |
| 4.3 分支/清单/减码量/性能/证据报告 | full-migration-acceptance.md；completion-audit-20261203 | PASS；未提交、推送、合入 |

## 完成与边界

最新用户指令已取代普通技能原生主卡要求；完整业务双端、普通技能真实悬停、宠物/竞技场补充回归均完成。所有当前验收局清理成功，旧失败证据保留。生产保护区、源哈希、旧API扫描与文件清单见completion-audit-20261203。

真实窗口拖动、全部物品与业务鼠标排列未逐一实测；不将自动回调等同于系统鼠标命中。不提交、不推送、不自动合入develop。
