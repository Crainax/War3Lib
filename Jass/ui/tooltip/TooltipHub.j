#ifndef TooltipHubIncluded
#define TooltipHubIncluded
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/ui/tooltip/TooltipV2Theme.h"
//! zinc
// 仅本地复用三个提示槽，延迟测量后用双缓冲整组切换。
// 来源帧标识当前归属，旧来源的离开事件不会撤销新提示。
library TooltipHub requires TooltipV2, Hardware, FrameCoordinates {
    public struct tipUI [] {
        private static constant real BELOW_GAP = 0.005; // 下方提示与参照帧的垂直间距
        private static constant integer PANEL_ICON = 5; // 按面板所在半屏向内贴图标
        private static constant integer NATIVE_INSET = 6; // 原生提示替换，按逻辑宽度从屏幕右边距定位
        private static constant integer RIGHT_BOTTOM = 7; // 卡组左下对齐参照帧右下
        private static constant real ICON_GAP = 0.002; // 图标边缘与整组卡片的逻辑间距
        private static tooltipV2 pool[];              // 按需分配的三个复用槽
        private static tooltipV2 active[];            // 本次提交的有序卡片
        private static boolean selected[];            // 本轮已借出的槽位
        private static integer owner = 0;             // 当前提示来源帧，0 表示无归属
        private static integer size = 0;              // 已提交的卡片数
        private static integer allocated = 0;         // 已创建的复用槽数
        private static integer seenRevision = 0;      // 上次绘制时的测量版本
        private static boolean building = false;      // 正在组装下一组卡片
        private static boolean dirty = false;         // 等待测量或重新定位
        private static boolean leaving = false;       // 来源已离开，下一帧检查是否隐藏
        private static integer shownPlacement = -1;   // 前台定位模式，-1 表示未显示
        private static integer shownFrame = 0;        // 前台参照帧
        private static integer shownPanel = 0;        // 前台参照面板
        private static real shownX;                   // 前台固定锚点横坐标
        private static real shownY;                   // 前台固定锚点纵坐标
        private static boolean shownTop;              // 前台是否按顶边对齐
        private static boolean nativeHidden = false;  // 原生提示是否已移出屏幕
        private static boolean topAligned = false;    // 固定位置是否使用右上锚点
        private static real x = 0.786;                // 卡组右边缘横坐标，NATIVE_INSET 模式为逻辑右边距
        private static real y = 0.1675;               // 卡组对齐边纵坐标
        private static real gap = 0.012;              // 卡片与参照物的逻辑间距
        private static real totalWidth = 0;           // 最近一次布局的卡组总宽
        private static real totalHeight = 0;          // 最近一次布局的卡组总高
        private static integer placement = 0;         // 0 默认，1 近控件，2 按钮侧边居中，3 固定，4 正下方居中，5 面板图标内侧，6 原生右边距，7 右侧底对齐
        private static integer nearFrame = 0;         // 当前参照帧
        private static integer nearPanel = 0;         // 需要避让的面板
        private static boolean above = false;         // 近控件模式优先置于上方
        private static integer error = 0;             // 本次布局错误码，0 表示正常
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        private static integer activeDraws = 0;       // 单测统计实际布局次数
        static method getAllocatedCount() -> integer { return allocated; }
        // 仅读当前已提交会话，供业务集成回归检查；调用方不取得生命周期。
        static method testActiveSlot(integer index) -> tooltipV2 {
            if (index < 0 || index >= size) { return 0; }
            return active[index];
        }
        static method getWidth() -> real { return totalWidth; }
        static method getHeight() -> real { return totalHeight; }
        static method getActiveDraws() -> integer { return activeDraws; }
        static method isNativeHidden() -> boolean { return nativeHidden; }
        static method getError() -> integer { return error; }
#endif
        private static method nativeAvoid(boolean state) {
            integer frame;
            if (nativeHidden == state) { return; }
            frame = DzFrameGetTooltip();
            DzFrameClearAllPoints(frame);
            if (state) { DzFrameSetAbsolutePoint(frame,ANCHOR_BOTTOMRIGHT,0,0); }
            else { DzFrameSetAbsolutePoint(frame,ANCHOR_BOTTOMRIGHT,0.8,0.1625); }
            nativeHidden = state;
        }
        // 关闭全部自有显示；槽位及原生帧保留，取消尚未提交的排版。
        static method hideAll() {
            integer i;
            for (0 <= i < 3) {
                if (pool[i] != 0) { pool[i].show(false); pool[i].cancelPending(); }
                selected[i] = false; active[i] = 0;
            }
            owner = 0; size = 0; building = false; dirty = false; leaving = false; shownPlacement = -1;
            seenRevision = tooltipV2.managedRevision;
            nativeAvoid(false);
        }
        // 供仍悬停时的内容刷新使用；不会暴露或改变当前所有者。
        // 本地会话所有权，供入口撤销旧会话而保留前台接力。
        static method getOwner() -> integer { return owner; }
        static method owns(integer source) -> boolean { return source != 0 && source == owner; }
        // 立即撤销所有权，绘制前再隐藏；同帧 enter(B) 可接住前台，迟到 leave(A) 无效。
        static method hideByOwner(integer source) {
            if (source != 0 && source == owner) { owner = 0; building = false; leaving = true; }
        }
        // 每次从默认样式开始；同一 owner 重绘时保留已提交图像直至新内容就绪。
        static method begin(integer source) -> boolean {
            integer i;
            if (source == 0) { return false; }
            for (0 <= i < 3) { selected[i] = false; }
            owner = source; leaving = false; building = true; dirty = false; error = 0;
            placement = 0; nearFrame = 0; nearPanel = 0; above = false; topAligned = false;
            x = 0.786; y = 0.1675; gap = 0.012;
            return true;
        }
        // 仅在 begin/commit 之间借出；有效索引为 0..2，禁止调用方销毁。
        static method slot(integer index) -> tooltipV2 {
            if (!building || index < 0 || index >= 3) { return 0; }
            if (pool[index] == 0) {
                pool[index] = tooltipV2.create();
                if (pool[index] == 0) { error = 1; return 0; }
                pool[index].managed = true;
                frameCoordinates.calibrate(pool[index].getRoot());
                pool[index].setAbsPoint(ANCHOR_BOTTOMRIGHT,0.786,0.1675);
                allocated += 1;
            }
            if (!selected[index]) {
                selected[index] = true;
                pool[index].resetForReuse();
            }
            return pool[index];
        }
        // 固定位置采用右边锚点，top=false 时向上生长。
        static method setPosition(real right, real edge, boolean top) {
            x = right; y = edge; topAligned = top; placement = 3; dirty = true;
        }
        // 保留默认底边和原生避让。窗口缩放后按新的卡片比例重新计算右边缘。
        static method placeNativeInset(real inset) {
            x = inset; topAligned = false; placement = NATIVE_INSET; dirty = true;
        }
        // 等整组测量完成再对齐，不因左右半屏或卡片高度改变方向。
        static method placeRightOfFrameBottom(integer frame) {
            nearFrame = frame; topAligned = false; placement = RIGHT_BOTTOM; dirty = true;
        }
        private static method avoidsNative() -> boolean {
            return placement == 0 || placement == 4 || placement == PANEL_ICON || placement == NATIVE_INSET;
        }
        // 优先正上方居中；多卡或上方不足时改为左/右侧，并夹紧整个卡组。
        static method placeNearFrame(integer frame, boolean preferAbove) {
            nearFrame = frame; nearPanel = 0; above = preferAbove; placement = 1; dirty = true;
        }
        // Selector优先图标正上方；多卡或上方不足时以整个面板侧边定位。
        static method placeNearFrameInPanel(integer frame, integer panel) {
            placeNearFrame(frame,true); nearPanel = panel;
        }
        // 按按钮所在的半屏向外停靠，整组垂直居中，允许越过屏幕边缘。
        static method placeNearFrameSide(integer frame) {
            placeNearFrame(frame,false); placement = 2;
        }
        // 本地借用图标和面板帧。面板决定左右，图标决定锚点，允许整组越过屏幕边缘。
        static method placeBesidePanelIcon(integer frame, integer panel) {
            nearFrame = frame; nearPanel = panel; placement = PANEL_ICON; dirty = true;
        }
        // 提示顶边距参照帧底边 0.005，整组水平居中并夹紧在屏幕内，同时避让原生提示。
        static method placeBelowFrame(integer frame) {
            placeNearFrame(frame,false); placement = 4; topAligned = true;
        }
        // 一次提交整组；所有选中槽位测量完成后才一起切换。
        static method commit() {
            integer i;
            boolean sameRegion = placement == shownPlacement;
            if (placement == 1 || placement == 2 || placement == 4) { sameRegion = sameRegion && ((nearPanel != 0 && nearPanel == shownPanel) || nearFrame == shownFrame); }
            else if (placement == PANEL_ICON) { sameRegion = sameRegion && nearFrame == shownFrame && nearPanel == shownPanel; }
            else if (placement == RIGHT_BOTTOM) { sameRegion = sameRegion && nearFrame == shownFrame; }
            else if (placement == 3 || placement == NATIVE_INSET) { sameRegion = sameRegion && x == shownX && y == shownY && topAligned == shownTop; }
            if (!building) { return; }
            if (((placement == 4 || placement == RIGHT_BOTTOM) && nearFrame == 0) || (placement == PANEL_ICON && (nearFrame == 0 || nearPanel == 0))) { hideAll(); return; }
            size = 0;
            for (0 <= i < 3) {
                if (selected[i]) {
                    active[size] = pool[i]; size += 1;
                    if (!sameRegion) { pool[i].show(false); }
                    pool[i].prepare();
                }
                else if (pool[i] != 0) { pool[i].show(false); pool[i].cancelPending(); }
            }
            building = false;
            if (size == 0 || error != 0) { hideAll(); return; }
            nativeAvoid(avoidsNative()); dirty = true;
        }
        // 单卡便捷入口；返回的槽位可继续设置副标题、页脚等，提交会合并到下一帧。
        static method showTitle(integer source, string title) -> tooltipV2 {
            tooltipV2 tip;
            if (!begin(source)) { return 0; }
            tip = slot(0); if (tip != 0) { tip.layoutTitle(title); } commit(); return tip;
        }
        // 提交一张无图标的文字提示。
        static method showText(integer source, string title, string subtitle, string body) -> tooltipV2 {
            tooltipV2 tip;
            if (!begin(source)) { return 0; }
            tip = slot(0); if (tip != 0) { tip.layoutText(title,subtitle,body); } commit(); return tip;
        }
        // 提交一张带图标的卡片提示。
        static method showCard(integer source, string icon, string title, string subtitle, string body) -> tooltipV2 {
            tooltipV2 tip;
            if (!begin(source)) { return 0; }
            tip = slot(0); if (tip != 0) { tip.layoutCard(icon,title,subtitle,body); } commit(); return tip;
        }
        // 同步注册，本地执行；没有新布局时只检查标志，不读原生帧。
        static method onUpdate() -> boolean {
            integer i;
            integer point = ANCHOR_BOTTOMRIGHT;
            real sx;
            real gx;
            real w;
            real h;
            real right;
            real bottom;
            real cx;
            real cy;
            real fw;
            real fh;
            boolean ready = true;
            if (leaving) { hideAll(); }
            tooltipV2.advance();
            if (building || owner == 0 || size == 0 || (!dirty && seenRevision == tooltipV2.managedRevision)) { return true; }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            activeDraws += 1;
#endif
            dirty = true;
            for (0 <= i < size) {
                if (active[i].getError() != 0) { error = active[i].getError(); hideAll(); return true; }
                if (!active[i].isReady() && !active[i].isPrepared()) { ready = false; }
            }
            if (!ready) { return true; }
            sx = active[0].getScaleX(); gx = gap*sx;
            w = active[0].layoutWidth(); h = active[0].layoutHeight();
            if (size == 2) { w += gx+active[1].layoutWidth(); h = RMaxBJ(h,active[1].layoutHeight()); }
            else if (size == 3) {
                w += gx+RMaxBJ(active[1].layoutWidth(),active[2].layoutWidth());
                h = RMaxBJ(h,active[1].layoutHeight()+gap+active[2].layoutHeight());
            }
            if (placement != PANEL_ICON && (w > 0.78 || h > 0.58)) { error = 3; hideAll(); return true; }
            totalWidth = w; totalHeight = h;
            right = x; bottom = y;
            if (topAligned) { bottom = y-h; }
            if (placement == NATIVE_INSET) {
                right = 0.8-x*sx;
            } else if (placement == RIGHT_BOTTOM) {
                if (nearFrame == 0) { hideAll(); return true; }
                right = frameCoordinates.centerRealCoordinate(nearFrame,true)+DzFrameGetRealWidth(nearFrame)*0.5+ICON_GAP*sx+w;
                bottom = frameCoordinates.centerRealCoordinate(nearFrame,false)-DzFrameGetRealHeight(nearFrame)*0.5;
            } else if (placement == 4) {
                if (nearFrame == 0) { hideAll(); return true; }
                right = frameCoordinates.centerRealCoordinate(nearFrame,true) + w*0.5;
                bottom = frameCoordinates.centerRealCoordinate(nearFrame,false) - DzFrameGetRealHeight(nearFrame)*0.5 - BELOW_GAP - h;
            } else if (placement == 2 || placement == PANEL_ICON) {
                if (nearFrame != 0) {
                    cx = frameCoordinates.centerRealCoordinate(nearFrame,true);
                    cy = frameCoordinates.centerRealCoordinate(nearFrame,false);
                    fw = DzFrameGetRealWidth(nearFrame);
                } else {
                    cx = hardware.getMouseX(); cy = hardware.getMouseY(); fw = 0;
                }
                if (placement == PANEL_ICON) {
                    // 先完成卡组测量，向右展开时以整组左边缘贴住图标。
                    if (frameCoordinates.centerRealCoordinate(nearPanel,true) >= 0.4) { right = cx-fw*0.5-ICON_GAP*sx; }
                    else { right = cx+fw*0.5+ICON_GAP*sx+w; }
                } else if (cx < 0.4) { right = cx-fw*0.5-gx; }
                else { right = cx+fw*0.5+gx+w; }
                bottom = cy-h*0.5;
            } else if (placement == 1) {
                cx = hardware.getMouseX(); cy = hardware.getMouseY(); fw = 0; fh = 0;
                if (nearFrame != 0) {
                    cx = frameCoordinates.centerRealCoordinate(nearFrame,true);
                    cy = frameCoordinates.centerRealCoordinate(nearFrame,false);
                    fw = DzFrameGetRealWidth(nearFrame); fh = DzFrameGetRealHeight(nearFrame);
                }
                if (above && size == 1 && cy+fh*0.5+gap+h <= 0.59) {
                    right = cx+w*0.5; bottom = cy+fh*0.5+gap;
                } else {
                    if (nearPanel != 0) {
                        cx = frameCoordinates.centerRealCoordinate(nearPanel,true);
                        cy = frameCoordinates.centerRealCoordinate(nearPanel,false);
                        fw = DzFrameGetRealWidth(nearPanel); fh = DzFrameGetRealHeight(nearPanel);
                    }
                    right = cx-fw*0.5-gx;
                    if (right-w < 0.01) { right = cx+fw*0.5+gx+w; }
                    bottom = cy-fh*0.5;
                    if (topAligned) { bottom = cy+fh*0.5-h; }
                    // 标准宽双卡可能两侧都放不下；先退到图标上方，不能夹紧后盖住选择项。
                    if (nearPanel != 0 && cx-fw*0.5-gx-w < 0.01 && cx+fw*0.5+gx+w > 0.79) {
                        cy = frameCoordinates.centerRealCoordinate(nearFrame,false);
                        fh = DzFrameGetRealHeight(nearFrame);
                        if (cy+fh*0.5+gap+h <= 0.59) {
                            right = cx+w*0.5;
                            // 尽量贴面板顶端；空间不足时靠屏幕上沿，仍保证高于选择图标。
                            bottom = RMinBJ(0.59-h,frameCoordinates.centerRealCoordinate(nearPanel,false)+DzFrameGetRealHeight(nearPanel)*0.5+gap);
                        }
                    }
                }
            }
            if (placement != 2 && placement != PANEL_ICON) {
                // 右边距模式以主卡为准，窄屏的左列不能把主卡推回被避让的区域。
                if (placement != NATIVE_INSET) { right = RMaxBJ(0.01+w,RMinBJ(0.79,right)); }
                if (placement != RIGHT_BOTTOM) { bottom = RMaxBJ(0.01,RMinBJ(0.59-h,bottom)); }
            }
            for (0 <= i < size) { active[i].commitPrepared(); }
            if (topAligned) { point = ANCHOR_TOPRIGHT; bottom += h; }
            active[0].setAbsPoint(point,right,bottom);
            if (size > 1) {
                active[1].setAbsPoint(point,right-active[0].getWidth()-gx,bottom);
                if (size == 3) {
                    if (topAligned) { active[2].setAbsPoint(point,right-active[0].getWidth()-gx,bottom-active[1].getHeight()-gap); }
                    else {
                        active[2].setAbsPoint(point,right-active[0].getWidth()-gx,bottom);
                        active[1].setAbsPoint(point,right-active[0].getWidth()-gx,bottom+active[2].getHeight()+gap);
                    }
                }
            }
            for (0 <= i < size) { active[i].show(true); }
            nativeAvoid(avoidsNative());
            shownPlacement = placement; shownFrame = nearFrame; shownPanel = nearPanel;
            shownX = x; shownY = y; shownTop = topAligned;
            seenRevision = tooltipV2.managedRevision; dirty = false;
            return true;
        }
    }
    function onInit() { hardware.regUpdateEvent(function tipUI.onUpdate); }
}
//! endzinc
#endif
