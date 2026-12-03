# TooltipV2 瘦身与原生统一路由验收（2026-12-03）

本报告对应用户附件 `9eb16185-deee-4f37-a5bf-bfe426b1b50c/已粘贴的文本.txt`。在两个主仓的 feature/tooltip-v2 完成；没有提交、推送、合并 develop。此前迁移报告是历史快照，当前结论以本报告为准。

## 最终行为与容量

- TooltipV2 只负责单卡；TooltipHub 借出三个永久槽位并编排一至三卡。删除 group、相对锚点及原生左侧附卡接口。稳定根帧、前后 bank、三切片和 text/card 分隔线继续保留。
- Hub 同步 onInit 注册唯一 Tooltip 更新回调；先 `tooltipV2.advance()` 测量，再同回调提交各卡。Resize 仍同步注册，不从本地 hover 临时注册。
- `commit()` 当场 prepare，并在默认右下区域当场避让原生框；同区 owner 交接保留前台，同帧 leave/enter 不插入原生归位。真正 leave 立即撤销 owner，下一绘制回调隐藏并归位。跨锚点/区域隐藏旧位置。
- prepare 顺序为清空文字、清零尺寸、设定宽度、写新文字，消除复用 bank 时引擎沿用旧换行高度的问题。普通定宽卡首次有效测量即可提交；窄卡与长标题折行重新约束宽度后再测一次。
- `resetForReuse` 一次重置模型/defaults；layoutText/card 直接填 0..3，末尾一次标脏。placeBlock/Meta 使用 measure 缓存，没有再次读宽高。空闲帧只判断标志，不遍历卡片或网格。
- 生产最大需求是固定 4 段加少量追加块，因此块数 24→8，文字/图像两 bank 步长 48→16。每卡只有一个 gridModel 与 gridBlock；CombineOption 愿望单实际最多 **50 格**，所以网格容量从 32 调整为 50，不能盲目缩成 16/24。套装和愿望单使用同一网格块。
- 删除动态大实例 count>=169 / live>=127 守卫，保留真实块数、网格格数、分配失败与布局范围校验。
- W3A 解析不再 assert 中止初始化：异常版本/计数/截断/未知类型记录偏移并保留已完整解析对象；非数值字段跳过，尾随数据忽略，缺失覆盖回退 SLK。

单次函数 `applyPoint`、`prepareMeta`、`placeMeta` 已并入直接调用处；旧 `stepPending` 移入 `advance`。保留这个跨库边界是为了不把 TooltipV2 私有测量状态搬进 Hub；它不是第二个注册回调，不产生额外等待帧。

## Xlimon 路由与副标题

- `NativeTooltipRouter` 是唯一物品栏及命令栏 enter/leave 注册处；owner 一律为实际按钮帧。ItemBtns 改用携带 frame 的 spEnter/spLeave，避免事件上下文丢失。
- 物品优先级：CAMPAIGN 装备/Ctrl → 已鉴定 ICL0 技能书 → 超商天赋书 → 所有其余物品图文兜底。通用数据取实例名称、充能次数及物编 Art/Ubertip，不改物品状态。
- 命令优先级：ItemShop/SpellShop/KeyShop/PortalShop/SuperShop/AdvancedShop/Arena/Moshou/KongmingMirror/Xiaomai/DamageCompositionPet/Intelligent 专用提示 → 追踪英雄技能 → 宠物存档技能和九个右键技能 → 通用真实技能图文卡。
- 商店等保留内容与刷新逻辑，移除重复监听。enter 前统一清理旧业务悬停缓存；保留 Portal 特殊 leave 语义；DamageCompositionPet 装饰刷新只清理仍处于自身悬停状态的卡，防止同一帧换用途后误关新卡。
- 通用技能按选中单位实际等级读取说明；ID 0 和无有效名称/说明不生成空卡。仅已注册战斗技能显示非零蓝耗/冷却；工具内部去抖冷却和极大施法范围不展示。
- 装备普通/Ctrl 共用品质/类型、金色 `$` 与青色 `●` 副标题；footer 保留背景及升级消耗。任一货币达到十亿时，把结晶整组放到头部下一行，避免货币符号与数字分离。

## 静态审计与生命周期

两仓生产源码中旧 group/相对锚定/原生左附卡符号为 0；物品与命令的 enter/leave 各 1 处，onEnterAbility/onLeaveAbility 为 0。Tooltip 生产 update 注册恰好 1 处。删除清单和逐文件行数见仓外 [static-audit.json](D:/War3/Reports/War3Lib/tooltip-v2-refactor-20261203/static-audit.json)。

已按 codex_code_review_prompt 与 Zinc/UI 分层规则检查本轮 diff：注册在同步初始化；UI 测量、owner、grid、显示缓存只影响本地渲染，没有新增本地玩法写入、随机、存档或同步句柄创建。Hub 持有三个永久 UI 槽位，业务不得 destroy；自有测试实例释放 root/bank/skin/grid/label/image/meta，pending 计数和 live swap-remove 有回归断言。没有新增仅转发一次的匿名回调。未发现待处理的 P0/P1 问题。

删除的静态声明：`fixedHeight[]`、`generation[]`、`gridModel[]`、group 的 `member[]`。gridModel 改为成员字段后，vJASS 仍会为成员生成数组；本报告不把删除源声明夸大成固定 8192×字节数的真实引擎内存节省。可确认的是 group 状态消失、模型步长/清理范围减少和每卡唯一网格。实测空闲帧 core/Hub 活动遍历计数均不增加。

删除/合并的方法（名称按源码方法集合比较，包含旧 group 内方法；Hub 的 setPosition 仍保留）：

- `Jass/ui/tooltip/TooltipV2.j`：`add`、`addSpacer`、`alignToFrame`、`alignToTooltip`、`applyPoint`、`clearMeta`、`failLayout`、`getEpoch`、`layoutFlexible`、`layoutTitleDesc`、`markDirty`、`onUpdate`、`placeMeta`、`prepareMeta`、`setBlockColor`、`setBlockFont`、`setPosition`、`step`、`stepPending`、`visibilityChanged`。
- `Jass/ui/tooltip/TooltipHub.j`：`placeLeftOfNative`、`setGap`。

历史 TooltipMetrics_Test、analyze_metrics.py、analyze_real_metrics.py 已按 SHA256 核验归档至 [history](D:/War3/Reports/War3Lib/tooltip-v2-refactor-20261203/history/manifest.json)。仍有用途的 scan_calls.py 与 install_assets.py 保留。

## 编译、双端与清理

War3Lib 三入口均 VERSION_UNITTEST/vjassc 通过；Xlimon VERSION_ALPHA/vjassc 与 NativeTooltipRouter、TooltipBusiness、TooltipCommandPairs 的 VERSION_UNITTEST 编译通过。临时模式和入口均恢复。宿主 Lua5.3 的 tooltip_numbers 23 项及畸形输入容错通过。

| 最终验证 | 会话 | 双端断言通过数 | 结果 |
|---|---|---:|---|
| 核心 | 20261203-165232-B-29b21d | 196 / 190 | PASS，无观察到失败/OOS；双端同步探针一致 |
| Hub 编排 | 20261203-165351-A-75d34c | 229 / 15 | PASS，无观察到失败/OOS；双端同步探针一致 |
| 延迟与五基础命令 | 20261203-165947-A-cf6483 | 180 / 174 | PASS，无观察到失败/OOS；双端同步探针一致 |
| 原生命令、物品及真实宠物 | 20261203-164030-B-974ac8 | 122 / 10 | PASS，无观察到失败/OOS；双端同步探针一致 |
| 专用业务、装备及天赋书 | 20261203-162357-A-233bc8 | 99 / 4 | PASS，无观察到失败/OOS；双端同步探针一致 |
| 宠物双卡及竞技场 | 20261203-155440-A-2108a7 | 136 / 2 | PASS，无观察到失败/OOS；双端同步探针一致 |

Hub 第一端内部 summary 为229，Trace中独立 PASS 行178；部分组件聚合检查计数不同，以 summary 为准，不混淆为缺失失败。其他本地专用业务只有首端执行 UI 检查，第二端验证同步终点；并非两端都执行了所有 UI 操作。

所有上表及最终截图会话的 result.json、cleanup.json、map-cleanup.json 均已核对成功；按本任务 OwnerId/PID/创建时间清理，没有清理人工或未知归属游戏。证据和各日志 SHA256 见 [integration-evidence.json](D:/War3/Reports/War3Lib/tooltip-v2-refactor-20261203/integration-evidence.json) 与同目录 session-evidence。OOS 结论仅适用于这些实际用例和时长。

正式地图测试使用任务临时包装器关闭库单测物编探针注入，保留 Xlimon 正式对象。否则库探针的重复 A000 会覆盖切换背包。这是测试装配隔离，没有修改生产启动器或业务物编。当前全业务 ALPHA 结果见 [final-xlimon-alpha.log](D:/War3/Reports/War3Lib/tooltip-v2-refactor-20261203/final-xlimon-alpha.log)。

## 响应延迟与基本命令

基线会话 20261203-145059-A-b1d6dc；最终会话 20261203-165947-A-cf6483。相同短文/长文/多行、窄卡和超长标题场景，在真实绘制回调计数；不是估算毫秒。

| 场景 | 改造前实测 | 改造后实测 |
|---|---:|---:|
| 普通定宽短文、长文、多行 | 3 帧 | 1 帧 |
| autoNarrow | 5 帧 | 2 帧 |
| compact 超长标题折行 | 4 帧 | 2 帧 |
| 一组连续切换总空白帧 | 63 | 1（仅初次没有前台） |
| 默认卡避让原生 | 旧提交阶段 | commit 同期，0 帧 |

附件中的“4~6帧”是此前体验描述；本轮受控基线测得3/5/4，使用真实数值比较。每格停留两帧时1~2帧内切换；每格仅一帧时允许被后项合并取消，持续保留前台，最终停驻内容必须正确。没有承诺所有仅停一帧的中间项都可见。

最终同时覆盖绘制回调内和定时器事件的换文时序；首次读数与后续稳定读数一致，root 包含实际头部与正文，重复相同配置无旧尺寸。测试新增阶段完成断言，防止较低 FPS 时外部事件阶段提前覆盖一帧快速切换阶段。

War3Lib 空地图五基础命令实测：move=851986、stop=851972、holdposition=851993、attack=851983、patrol=851990，GetCurrentXYAbility 全部为0；空槽也是0；defend 为非零 Adef。Xlimon HUD 调整过原生命令位置，因此额外在空地图核对全部五项，统一路由对 ID0 不查物编、不接管。专用页面按按钮条件先匹配，不受通用空槽判断误伤。

## 逐图视觉验收

以下12张均使用 OpenGL 后台缓冲截图并逐张打开核查。未调用 Windows 桌面自动化或模拟鼠标。截图确认最终外观；“0帧压原生、连续切换无空白”由对应真实事件回调/帧断言补证，单张静态图不能证明整段动画从未出现闪现。真实物理鼠标扫过、拖动窗口不在本轮自动验收范围。

| 场景与证据 | 逐图结论 |
|---|---|
| [装备主卡与套装副卡](D:/War3/Reports/Xlimon/UI截图/TooltipV2-equipment-subtitle/20261203-162150-B-35c2b7.jpg) | 品质、类型和两种货币在头部；双卡底对齐，正文与背景分隔完整。 |
| [装备 Ctrl 升级预览](D:/War3/Reports/Xlimon/UI截图/TooltipV2-equipment-ctrl-subtitle/20261203-162359-B-edda0d.jpg) | 当前和下级属性在正文，背景与升级消耗在 footer，价格不重复。 |
| [超大金额压力样本](D:/War3/Reports/Xlimon/UI截图/TooltipV2-equipment-billion/20261203-164428-A-db5ffb.jpg) | 金钱 1791287552、结晶 1759218944000；结晶整组换到副标题第二行，无孤立符号或越框。此图注入 level45 价格测试 level16 卡布局，并非该装备实际卖价。 |
| [切换背包 A000](D:/War3/Reports/Xlimon/UI截图/TooltipV2-native-backpack/20261203-164027-A-fab8bd.jpg) | 实际正式物编图标、标题与正文，主卡完整。 |
| [天赋树魔法书 ATF0](D:/War3/Reports/Xlimon/UI截图/TooltipV2-native-talent-book/20261203-163018-A-9a6930.jpg) | 图文单卡和标题正文分隔完整。 |
| [真实宠物拾取 A01r](D:/War3/Reports/Xlimon/UI截图/TooltipV2-real-pet-pickup/20261203-164443-B-d894e6.jpg) | 选择 CreatePet 创建的实际宠物；图文单卡，不显示内部 0.1 秒冷却。 |
| [未鉴定技能 ICL1](D:/War3/Reports/Xlimon/UI截图/TooltipV2-item-ICL1/20261203-160116-B-1c1598.jpg) | 图标、标题、使用次数与正文完整。 |
| [定向罗盘 I70b](D:/War3/Reports/Xlimon/UI截图/TooltipV2-item-I70b-fixed/20261203-161457-A-e090c7.jpg) | 长正文、灰色尾段均包含在外框内；修复缓存高度后复验。 |
| [圣晶石 IVI1](D:/War3/Reports/Xlimon/UI截图/TooltipV2-native-crystal/20261203-165230-A-e43eb9.jpg) | 多段彩色长正文折行完整，无裁切。 |
| [圣晶石锻造锤 I701](D:/War3/Reports/Xlimon/UI截图/TooltipV2-native-consumable/20261203-165412-B-cdf713.jpg) | 三条使用说明、图标与次数完整。 |
| [50 格愿望单](D:/War3/Reports/War3Lib/UI截图/TooltipV2-refactor-fifty-grid/20261203-151201-A-3b403f.jpg) | 单网格容纳 50 格，灰态与文字完整。 |
| [三卡顶对齐](D:/War3/Reports/War3Lib/UI截图/TooltipV2-refactor-top-triple/20261203-151247-B-6cfcac.jpg) | 右主卡和左侧上下两卡，三切片边界及分隔线完整。 |

初次 I70b 图曾出现正文越过外框：[失败视觉证据](D:/War3/Reports/Xlimon/UI截图/TooltipV2-item-I70b/20261203-160114-A-a5037e.jpg)。当时基础 ready 断言不足以发现该问题，现已修复清缓存顺序并增加真实高度包含断言。大金额 NBSP 分组实验未生效，已撤回，最终采用明确换行。所有失败/中间轮次保留在仓外，不作为最终通过结果。

## 改动量与交付边界

| 仓库/范围 | 新增行 | 删除行 | 净变化 |
|---|---:|---:|---:|
| War3Lib / 全工作区 | +735 | -1093 | -358 |
| War3Lib / 生产源码 | +295 | -468 | -173 |
| War3Lib / 测试 | +286 | -495 | -209 |
| Xlimon / 全工作区 | +1037 | -801 | +236 |
| Xlimon / 生产源码 | +805 | -780 | +25 |
| Xlimon / 测试 | +212 | -10 | +202 |

统计基于开始时两仓 HEAD 到当前工作区，包括新增未跟踪源码、测试、文档以及安全归档的删除；不含忽略的编译产物。生产代码、测试、说明分开列出，避免把新测试造成的行数增加误认为核心膨胀。逐文件完整值在 static-audit.json。

War3Lib 基线 564849101fb5d0a683222b18de0ad68299ff97e1；Xlimon 基线 8aca4efc4806c066d2ba7259850c1f70e17c971e。HEAD 和分支保持不变，git diff --check 通过；没有暂存、提交、推送或合并。未改无关业务、字体/皮肤素材或素材存放安排。

BLP 继续位于 `D:/War3Asset/Import/resource/ui/tooltip-v2/`，源素材位于 `D:/War3Asset/Source/tooltip-v2-20261203-133416/`，通过 `//# dependency:resource/ui/tooltip-v2/...` 导入。图片、JSON、日志全部在仓外 Reports；仓内新增业务源码、用例代码和长期 Markdown 结论。任务冻结地图在所有消费者结束后清理，保留现有标准 Output 成品。
