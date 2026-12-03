---
name: war3lib-tooltip
description: War3Lib TooltipV2/TooltipHub本地托管提示、稳定根帧、延迟布局、分隔线、三切片与多卡生命周期。
---

# TooltipV2 托管提示

业务统一使用 `TooltipHub` 的 `tipUI`。最多三个根帧懒创建并永久复用，slot 是借用，禁止业务 destroy 或持有旧内容帧。全部调用仅限本地展示域，不能用测量结果影响玩法、同步计时器、随机数或存档。

## 显示与生命周期

```jass
tipUI.showText(owner,"标题","可选副标题","说明");
// 离开或关闭，仅关闭本控件的会话。
tipUI.hideByOwner(owner);
```

多卡在 `begin(owner)` / `commit()` 之间填充 `slot(0..2)`：slot0 右侧主卡，slot1 左侧，三卡为右1左2上下叠放。未使用的槽不借出。默认右下角底对齐向上生长；位置和间距由 Hub 管理，不锚到内部文字。

owner 通常为当前图标或按钮帧。Xlimon 原生物品/命令栏由 NativeTooltipRouter 各一组监听统一分派，owner 固定为当前按钮帧；专用模块只填内容并维护必要的刷新缓存。迟到的 leave(A) 不能清掉 B；翻页、关闭和销毁清理本控件全部 owner。异步回调借用的帧在回调结束后无效，刷新须重新取有效控件帧，并确认 `tipUI.owns(owner)`，避免旧悬停状态重开已替换会话。

## 布局和参数

- `layoutTitle(text)`：短单行标题，居中。
- `layoutText(title,subtitle,body)`：无图标头部和正文，自动一条分隔线。
- `layoutCard(icon,title,subtitle,body)`：图标头部和正文，自动一条分隔线。
- `setFooter(text)`：次级分段及淡分隔线。其他文字统一左对齐。
- `addMeta(path,text)`：最多三组15px图标/数值，取代纯文本副标题。装备价格与结晶跟随品质/类型进入纯文本副标题，保留金色 `$` 和青色 `●`。
- 默认内容宽 `0.2225`，左右各 `0.008`，外宽 `0.2385`，与 LuaLib `0.18*1.325` 对齐。标题字号 `0.012`、正文/页脚 `0.010`、副标题 `0.009`。像素换算 `0.18/312.0`，统一读主题常量。
- `setNarrowWidth(0.13,0.2225)` 按实际文字宽收缩；根帧稳定，文字延迟测量后提交双缓冲并重排三切片，不可把刚修改文本后的尺寸当最终结果。

## 放置

- `placeNearFrame(frame,preferAbove)`：优先图标上方或侧边，自动翻侧和整组夹紧。
- `placeNearFrameInPanel(frame,panel)`：Selector图标上方优先，多卡或上方不足时以面板左右侧底对齐。
- `setPosition(right,edge,top)`：显式根帧位置；默认间距 0.012，横向按画布比例缩放。
- 原生避让/归位由 Hub 管理。保留旧外观的独立控件可 `reserveNative(owner)`，不创建V2卡，关闭仍用 `hideByOwner`。

完整参数见 `references/tooltip-api.md`，实例见 `references/tooltip-patterns.md`。新增能力的只读测试接口须用 `#if CURRENT_BUILD_VERSION == VERSION_UNITTEST`，不得依赖 `#ifdef VERSION_UNITTEST`。硬件update/resize只在库onInit同步注册。

## 延迟提交与容量

Hub 是唯一 update 注册入口，同帧先推进核心测量再提交布局。commit 当帧写入后备 bank 并立即避让默认位置的原生框；普通定宽卡实测下一绘制帧提交，窄卡/超宽折行二帧。hideByOwner 当场撤销所有权，下一绘制帧真正隐藏；同帧新 enter 可保留原前台。跨定位区域切换则隐藏旧位置。

每卡 8 个块，固定段 0..3，追加段 4..7；每卡仅一个网格，最多 50 格（愿望单实际容量），不得拆成多个网格块。低层自有实例测试也须加载 Hub 以驱动唯一更新。所有宽高与显隐结果仅限本地 UI。

通用技能兜底仅对已注册战斗技能显示非零蓝耗/冷却；工具技能的内部去抖值不展示。装备任一货币达到十亿时，结晶整组在副标题换行，footer 只保留背景/升级说明。
