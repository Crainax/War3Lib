# 卡牌选择器

## 五色卡牌 v2

- 品质：1绿、2淡蓝、3紫、4橙、5红。`sd.reflectCardQuality(code)` 用 `CallbackSelectContent(I2S(品质))` 返回品质；缺省和非法值回退绿色。
- 顶部装配栏：`sd.reflectCardTitle(code)` 返回任意标题文字；不注册时留空。与其他 reflect 一样在全端同步注册，回调只读取展示数据；上下文仍是 `GetSelectDataAsync/GetSelectPosAsync`。
- 动态修改展示数据后调用 `sd.refreshCards()`。新映射 trigger 在 selectData 销毁时释放；换色不重建卡牌、不重置动画。
- 卡面宽 0.14、高 0.2634，中心 Y 为 0.375。卡位横向等距，卡面宽度随窗口比例调整。顶部铭牌宽 0.105、高 0.029，空铭牌使用无凸起外光。
- 卡身顶段和底段分别为 0.128 和 0.052，外光对应为 0.146 和 0.058。共享异步时钟驱动悬停放大与按压缩放，按下 0.07 秒缩到 0.92，松开或移出后 0.15 秒回弹。
- 44 张 BLP 通过 CardSelector.j 导入，位于 D:/War3Asset/Import/resource/ui/cardselector_v2。每色包含三段卡身、三段外光、无铭牌外光顶段和铭牌，底部按钮与轨道、滑块共用。
- 公共滚动条还依赖同目录下的 `track.blp` 和 `thumb.blp`，随五色贴图一起同步。

新增演示命令：

- `-mixed`：五色同屏。
- `-footer`：五张卡依次展示两种套装进度、蓝色魔耗、绿色等级和空底文。第二张滚到“【正文末行】”可对照底文，点“换一批看看”可交换第一、五张的有字／空白状态；“收起／显示”可检查底文是否跟随卡面。
- `-quality 1`～`-quality 5`：五张同品质；`-quality 6`：非法品质回退绿色并断言。
- `-cycle`：当前组原位轮换品质，检查贴图、标题和外光共同更新。
- `-blank`：切换基础演示的空白卡面/图标文字，检查边框与外光。
- 原有 `-card 1`～`-card 5`、`s1`～`s6`、`-buttons 0`～`-buttons 4` 保留，可结合品质命令验证数量、重选、离场和按钮。


## 创建与回调

在全端同步事件中创建 `selectData.create(p, count)`，注册映射和回调后调用 `sd.showCards()`。支持 1～5 项，牌位仍为 1-based。`showCards` 仅在 owner 本地创建 UI，其 boolean 返回值不得用于同步业务分支。

- `reflectIcon`：图标，沿用 `CallbackSelectContent`。
- `reflectName`：标题。
- `reflectDescription`：新增正文映射。
- `reflectCardFooter(code)`：在全端注册，在本地通过 `CallbackSelectContent` 返回当前槽位的一行底文，支持文字颜色。空值或空串隐藏底文。随 `refreshCards()` 重新取值。
- 选择器文本使用 YaHeiBold.ttf。铭牌、卡名、正文和底文字号依次为 0.010、0.013、0.009、0.010。正文视口宽 0.114、高 0.1234，顶部留白 0.004；悬停和按压保持阅读位置与宽高。
- 正文不拦截鼠标输入，点击正文、图标、标题或卡牌边缘均通过整张卡按钮发送标准Select包；鼠标在正文上仍保持卡牌悬停高亮。
- `reflectShadow/reflectGrow`：沿用图标阴影与 growdata。
- 映射通过 `GetSelectDataAsync()/GetSelectPosAsync()` 读取上下文。卡牌仅保留本地悬停高亮和音效，不调用 `registerEnter/registerLeave`；底部按钮不注册悬停tooltip。
- `registerClick` 在 `Select` 通道延迟收包并通过 owner/token/位置校验后执行，使用 `GetSelectData()/GetSelectPos()` 读取上下文。
- 点击回调执行 `sd.destroy()` 表示完成选择；本地 UI 解绑数据后继续离场，动画结束不再执行任何业务回调。
- 回调保留本轮数据表示拒绝或需要继续选择，刷新展示并解锁。不要在本地动画回调中发放奖励。
- 标题数据仍保留，但卡牌选择器的标题控件始终隐藏。
- 底部按注册情况显示 `btn1Text/btn2Text/btn3Text` 与“取消选择”，从左到右顺序为btn1、btn2、btn3、取消；缺失项不占位置。`registerClose`决定取消按钮，`registerBtn1/2/3`决定相应功能按钮。文字绘制在共用的无字按钮贴图内。
- `registerClose/registerBtn1/registerFail` 保持原有 `C/F/Z` 收包协议；新增btn2/btn3分别使用 `G/H,id,token`，沿用Select延迟派发、owner、生命周期token和规范编码校验，并要求对应回调已注册。回调内用 `GetSelectData()` 读取数据；保留数据则刷新并解锁，销毁数据则结束会话。
- 所有注册及 `destroyBtn1/2/3` 必须全端同步调用。移除按钮后，两种选择器都会在本地重新居中。普通 Selector 底栏按面板、btn1、btn2、btn3 排列，右上角保留关闭按钮。
- 超过 5 项或未注册点击回调会发送原有 `Z` 创建失败消息；调用方应注册 `registerFail` 清理数据。

不要把 `uiCards` 当成 `uiSelector` 使用。旧代码直接访问 `sd.uiSelector` 的显示操作需要改用 `sd.refreshCards()` 等卡牌接口。数据、`HASH_SELECT` 和业务回调不需要更换。展示期间不应改变 `count`；更换数量请销毁旧数据后新建。

## 本地面板、折叠与轮候

- `sd.cardPanelText` 设置面板按钮文字，`sd.cardPanel` 接受一个 `cardPanelEvent(boolean visible)`。显隐回调仅在 owner 客户端执行。面板内部的玩法操作由业务原有同步事件处理。
- 需要跨轮保留面板时，可设置 `sd.claimCardPanel`。它仅在新 Selector 或 CardSelector 创建成功时在 owner 本地调用。返回 true 表示该视图已接管展开的面板，折叠和面板按钮会沿用此状态。
- 普通 Selector 的面板按钮自动追加 `<<` 或 `>>`。显隐和接管回调中可通过 `GetSelectPanelFrameAsync()` 借用触发按钮，回调外通过两种视图的 `getPanelButtonFrame()` 查询。跨轮保留的面板必须在旧按钮销毁前解绑。
- `sd.cardCanFold` 启用“收起／显示”。收起时保留本按钮原位，隐藏卡面、点击区域、其他按钮和已打开的附属面板。恢复时继续原选择。`sd.cardCloseText` 指定关闭文字，按钮依然要求注册 `registerClose`。完整顺序为面板、折叠、btn1～3、关闭。
- `sd.queueCards()` 在本地按请求先后展示。等待期间可销毁数据。分配卡牌失败时使用同一数据打开普通 Selector。`sd.hasLocalView()` 包含已排队的会话，只能用于本地显示判断。
- 两种窗口均创建失败时，收到有效的 `Z` 消息后，owner 先移出无窗口的队首并展示下一项，各端再执行已注册的失败回调。保留的会话可以用原候选重新排队。
- 同步按钮回调需要等待生成新数据时，可在 owner 的 `uiCards` 上调用 `waitForRefresh(true)`，完成刷新后调用 `waitForRefresh(false)`。等待期间禁止提交牌位。
- `CardSelector_Test.j` 的 `-queue` 检查重复打开、移除中间会话和队首销毁后的接续。
- `-queuefail` 模拟队首没有窗口，检查失败收包后下一项接续、原候选重新入队，以及注册失败回调时的执行次数。

## 动画与资源

卡面宽 0.14、高 0.2634，1～4 张等距排列，5 张以 0.018 的设计间距排列。卡身和外光纵向三切分，悬停和按压共用 0.02 秒的 UI 时钟。正文视口独立于卡面的缩放，滚轮每格改变 0.023 的目标偏移，临界阻尼响应时间为 0.11 秒。

文字使用 `fonts\YaHeiBold.ttf`，正文 0.009，底文 0.010。底部按钮使用同目录的 `button.blp` 和 `button-glow.blp`，尺寸为 0.10 × 0.038，间距 0.01。按钮命中区固定，移入播放一次 `MUSIC_INDEX_CARD_FLIP_HOVER`，按压缩放与悬停放大相乘。

## 测试

`CardSelector_Test.j`：

- `s1`：5 张卡牌。
- `-card X`：创建 1～5 张，重复执行可替换当前组。
- `s2`：3 张，首次选择被业务拒绝，第二次正常完成。
- `s3`：非法数量 6，验证创建失败回调。
- `s4`：旧 token、越界、非规范编码、重复包测试；正常仅结算一次。
- `s5`：三张短文、长文、超长文卡牌，检查左上对齐、自动换行、窗口缩放与正文点击选牌；长正文支持视口内滚动阅读。
- `-buttons 0`至`-buttons 4`：0无按钮；1仅取消；2为btn1+取消；3为btn1+btn2+取消；4全部按钮。btn1/btn2点击后更新文字，btn3点击后移除自身并重新居中。检查整组标题始终隐藏、卡牌hover不触发测试中的失败断言，按钮无tooltip；按钮移入平滑放大并发出金色外光，移出恢复，边缘不抖动，点击/移除/关闭后无残留光效。缩放窗口后检查外光和文字仍居中。
- `s7` 或 `-scroll`：按本地实测行高构造满屏、多一行、长正文，检查滚轮能读到末行，点击轨道位置可以选卡。
- `s6`：新按钮协议测试，覆盖旧token、非owner、非规范编码、额外字段、未注册回调和合法G/H包；btn3销毁后重复H包不得再次执行。

每位玩家各自创建与点击以检查本地展示和全端回调次数。编译通过不代表已经完成实机视觉、多人或 OOS 验证。

## 历史窄长卡牌素材（2026-10-11，已停止 dependency 导入）

卡牌比例350:948，宽度宏0.14，高度由宽度推导；整组中心Y偏移0.075，以红框示意的纵向区域为参照。边框中段为细直线，正文左右内边距0.013；顶部图标、标题与正文跟随新高度重新定位。

旧版通过dependency导入`ui/cardselector_tall_v2/face_top.blp`、`face_bottom.blp`、`hover_top.blp`、`hover_bottom.blp`，每张均为256×512。两个uiImage拼成卡面，另外两个uiImage拼成纯金黄色悬停外光；各上下半张共用中央接缝锚点，显示比例仍为350:948。卡面从原始大图重新裁切，BLP质量95，保留透明通道。拆分后的总像素数仍为256×1024，不代表总分辨率提升。

源图、裁切PNG、BLP及解码拼接预览位于`D:/War3Asset/Asset/Xlimon/Icon/20261011/cardselector_tall_v2`；原导入副本已归档至`D:/War3/Achives`。v1保留备份，不再由CardSelector导入。
