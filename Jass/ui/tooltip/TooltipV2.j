#ifndef TooltipV2Included
#define TooltipV2Included
#include "Crainax/config/SharedMethod.h"
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/ui/tooltip/TooltipV2Theme.h"
#define TIPV2_BLOCKS 24
//! zinc
//# dependency:map/fonts/YaHeiBold.ttf
//# dependency:resource/ui/tooltip-v2/divider.blp
//# dependency:resource/ui/tooltip-v2/icon-frame.blp
//# dependency:resource/ui/tooltip-v2/icon-cooldown.blp
//# dependency:resource/ui/tooltip-v2/icon-range.blp
library TooltipV2 requires TooltipV2Skin, TooltipV2Grid, Hardware, UIUtils {
    private integer pendingCount = 0;
    private integer dirtyGroups = 0;
    private boolean groupsChanged = false;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
    private integer activeDraws = 0;
#endif
    // 仅限本地 UI。共享绘制回调同步初始化，不按悬停创建计时器或触发器。
    public struct tooltipV2 {
        private static thistype live[];
        private static integer count = 0;
        private static integer serial = 0;
        // 托管槽位内容或窗口变化时唤醒 Hub；不创建额外回调。
        static integer managedRevision = 0;
        private static integer frame = 0;
        private integer slot;
        private integer epoch;
        private integer root;
        private static integer bank[];
        private static tooltipV2Skin skin[];
        private static integer label[];
        private static integer image[];
        // 每个银行独立拥有主线、次线、头图和图标框，等待期间不改前台。
        private static integer decoration[];
        private boolean sectioned;
        private integer metaCount;
        private static tooltipV2Grid gridModel[];
        private integer gridLimit;
        private static string metaValue[];
        private static string metaPath[];
        private static integer metaLabel[];
        private static integer metaImage[];
        private static integer metaUsed[];
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        private integer frontMetaCount;
#endif
        private string headerIcon;
        private real headerHeight;
        private integer frontRules;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        private boolean frontIcon;
        private boolean frontSubtitleIcon;
#endif
        private static string value[];
        private static string texture[];
        private static real font[];
        private static integer tint[];
        private static real fixedHeight[];
        private static real iconSize[];
        private static real measuredWidth[];
        private static real measuredHeight[];
        private integer blocks;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        private integer frontBlocks;
#endif
        private real defaultFont;
        private real contentWidth;
        private boolean autoNarrow;
        private real narrowMinimum;
        private real layoutContentWidth;
        private real scaleOverride;
        private real scale;
        private boolean compact;
        private boolean clamped;
        private integer front;
        private boolean queued;
        private static integer used[];
        private static real cachedFont[];
        private integer phase;
        private integer revision;
        private integer preparedVersion;
        private integer committedVersion;
        private integer waitUntil;
        private integer attempts;
        private real nextWidth;
        private real nextHeight;
        private real width;
        private real height;
        private boolean wanted;
        private boolean visible;
        private integer error;
        private thistype target;
        private integer targetEpoch;
        private integer anchor;
        private integer targetAnchor;
        private integer targetFrame;
        private real offsetX;
        private real offsetY;
        private boolean absolute;
        integer groupOwner;

        STRUCT_SHARED_METHODS(tooltipV2)
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        static method liveCount() -> integer { return count; }
        static method getActiveDraws() -> integer { return activeDraws; }
#endif
        // 借用稳定根帧；调用方不得销毁或修改其尺寸。
        method getRoot() -> integer { return root; }
        // 实例代数供借用者校验，防止销毁复用后误操作。
        method getEpoch() -> integer { return epoch; }
        // 最近提交的可见外宽，包含留白及横向缩放。
        method getWidth() -> real { return width; }
        // 最近准备排版使用的横向缩放。
        method getScaleX() -> real { return scale; }
        // 最近提交的可见外高，单位为原生画布。
        method getHeight() -> real { return height; }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        method getCommittedVersion() -> integer { return committedVersion; }
#endif
        // 0为正常；1测量失败、2成员失效、3整组超出屏幕。
        method getError() -> integer { return error; }
        // 当前模型已经提交并可显示。
        method isReady() -> boolean { return phase == 0 && committedVersion == revision && front >= 0; }
        // 后备内容已稳定，等待组内统一提交。
        method isPrepared() -> boolean { return phase == 3 && preparedVersion == revision; }
        // 最近一次显隐事件计算出的有效可见状态。
        method isShown() -> boolean { return visible; }
        // 供组调度读取待提交或当前外宽。
        method layoutWidth() -> real { if (this.isPrepared()) { return nextWidth; } return width; }
        // 供组调度读取待提交或当前外高。
        method layoutHeight() -> real { if (this.isPrepared()) { return nextHeight; } return height; }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 借用句柄仅用于检查；不得外部销毁/改尺寸，内容修改走块 API。
        method getTextFrame(integer index) -> integer {
            if (front < 0 || index < 0 || index >= frontBlocks) { return 0; }
            return label[this*48+(front*TIPV2_BLOCKS+index)];
        }
        method getGridIcon(integer block, integer cell) -> integer {
            if (front < 0 || block < 0 || block >= gridLimit || gridModel[this*TIPV2_BLOCKS+block] == 0) { return 0; }
            return gridModel[this*TIPV2_BLOCKS+block].getImage(front,cell);
        }
        method getGridCaption(integer block, integer cell) -> integer {
            if (front < 0 || block < 0 || block >= gridLimit || gridModel[this*TIPV2_BLOCKS+block] == 0) { return 0; }
            return gridModel[this*TIPV2_BLOCKS+block].getCaption(front,cell);
        }
        method getGridShadow(integer block, integer cell) -> integer {
            if (front < 0 || block < 0 || block >= gridLimit || gridModel[this*TIPV2_BLOCKS+block] == 0) { return 0; }
            return gridModel[this*TIPV2_BLOCKS+block].getShadow(front,cell);
        }
        method getDividerCount() -> integer { return frontRules; }
        method getMetaCount() -> integer { return frontMetaCount; }
        method getMetaText(integer i) -> integer {
            if (front < 0 || i < 0 || i >= frontMetaCount) { return 0; }
            return metaLabel[this*6+front*3+i];
        }
        method getMetaIcon(integer i) -> integer {
            if (front < 0 || i < 0 || i >= frontMetaCount) { return 0; }
            return metaImage[this*6+front*3+i];
        }
        method getDivider(integer index) -> integer {
            if (front < 0 || index < 0 || index >= frontRules) { return 0; }
            return decoration[this*8+(front*4+index)];
        }
        method getHeaderIcon() -> integer { if (!frontIcon || front < 0) { return 0; } return decoration[this*8+(front*4+2)]; }
        method getSubtitleIcon() -> integer {
            if (front < 0 || !frontSubtitleIcon) { return 0; }
            return image[this*48+(front*TIPV2_BLOCKS+2)];
        }
        method getSlice(integer index) -> integer { if (front < 0) { return 0; } return skin[this*2+(front)].getTile(index); }
#endif
        // 本地修改合并成一项待排版工作，不创建同步句柄。
        method invalidateLayout() -> thistype {
            if (!this.isExist()) { return this; }
            if (!queued) { queued = true; pendingCount += 1; }
            revision += 1; phase = 1; error = 0;
            if (groupOwner == -1) { managedRevision += 1; }
            return this;
        }
        private method applyPoint() {
            DzFrameClearAllPoints(root);
            if (absolute) { DzFrameSetAbsolutePoint(root,anchor,offsetX,offsetY); }
            else { DzFrameSetPoint(root,anchor,targetFrame,targetAnchor,offsetX,offsetY); }
        }
        // 锚到借用的外部帧；相对帧生命周期由调用方保证。
        method alignToFrame(integer point, integer relative, integer relativePoint, real x, real y) -> thistype {
            if (!this.isExist() || relative == 0 || relative == root || point < 0 || point > 8 || relativePoint < 0 || relativePoint > 8) { return this; }
            target = 0; targetEpoch = 0; absolute = false;
            anchor = point; targetFrame = relative; targetAnchor = relativePoint; offsetX = x; offsetY = y;
            this.applyPoint(); visibilityChanged(); return this;
        }
        // 锚到另一稳定根帧，拒绝循环并记录对方代数。
        method alignToTooltip(integer point, thistype other, integer relativePoint, real x, real y) -> boolean {
            thistype cursor = other;
            integer depth = 0;
            if (!this.isExist() || !other.isExist() || point < 0 || point > 8 || relativePoint < 0 || relativePoint > 8) { return false; }
            while (cursor != 0 && depth <= count) {
                if (cursor == this) { return false; }
                if (!cursor.isExist()) { return false; }
                if (cursor.target != 0 && (!cursor.target.isExist() || cursor.target.epoch != cursor.targetEpoch)) { cursor = 0; }
                else { cursor = cursor.target; }
                depth += 1;
            }
            if (depth > count) { return false; }
            this.alignToFrame(point,other.root,relativePoint,x,y);
            target = other; targetEpoch = other.epoch; visibilityChanged(); return true;
        }
        // 设置原生画布绝对锚点；不触发文字重新测量。
        method setAbsPoint(integer point, real x, real y) -> thistype {
            if (!this.isExist() || point < 0 || point > 8) { return this; }
            target = 0; targetEpoch = 0; absolute = true; anchor = point; offsetX = x; offsetY = y;
            this.applyPoint(); visibilityChanged(); return this;
        }
        // 仅由显示、提交、绑定和销毁事件刷新；绝不在空闲绘制中扫描。
        private method refreshVisibility() {
            thistype cursor = this;
            integer depth = 0;
            integer i;
            boolean state = true;
            while (cursor != 0 && depth <= count && state) {
                if (!cursor.isExist() || !cursor.wanted || cursor.front < 0) { state = false; }
                else if (cursor.target != 0 && (!cursor.target.isExist() || cursor.target.epoch != cursor.targetEpoch)) { state = false; }
                else { cursor = cursor.target; }
                depth += 1;
            }
            state = state && cursor == 0;
            if (front >= 0 && state != visible) {
                if (state) {
                    DzFrameSetAlpha(bank[this*2+(front)],255);
                    // 父帧透明度会覆盖后代；显示后恢复主/次分隔线的独立透明度。
                    if (frontRules > 0) { DzFrameSetAlpha(decoration[this*8+(front*4)],173); }
                    if (frontRules > 1) { DzFrameSetAlpha(decoration[this*8+(front*4+1)],115); }
                    for (0 <= i < gridLimit) {
                        if (gridModel[this*TIPV2_BLOCKS+i] != 0) { gridModel[this*TIPV2_BLOCKS+i].restoreAlpha(front); }
                    }
                }
                else { DzFrameSetAlpha(bank[this*2+(front)],0); }
            }
            visible = state;
        }
        // 事件边界同时更新依附链，避免目标隐藏后副卡残留。
        private static method visibilityChanged() {
            integer i;
            for (1 <= i <= count) { live[i].refreshVisibility(); }
        }
        // 本地显隐；保留已提交内容，首次显示等待测量完成。
        method show(boolean state) -> thistype {
            if (this.isExist() && wanted != state) { wanted = state; visibilityChanged(); }
            return this;
        }
        // 组取消失败/失效会话时移除待测工作；下次内容修改可重新排版。
        method cancelPending() {
            if (queued) { queued = false; pendingCount -= 1; }
            phase = 4;
        }
        // 设置内容宽并关闭自动窄卡模式；外宽另加两侧留白。
        method setWidth(real w) -> thistype { if (!this.isExist()) { return this; } autoNarrow = false; contentWidth = RMaxBJ(0.03,RMinBJ(0.6,w)); return this.invalidateLayout(); }
        // 内容宽按实测自然行宽收缩；再约束重排，禁止按字符数估算。
        method setNarrowWidth(real minimum, real maximum) -> thistype {
            if (!this.isExist()) { return this; }
            contentWidth = RMaxBJ(0.03,RMinBJ(0.6,maximum));
            narrowMinimum = RMaxBJ(0.03,RMinBJ(contentWidth,minimum)); autoNarrow = true;
            return this.invalidateLayout();
        }
        // 0跟随窗口，正数固定横向缩放；提供宿主适配及可重复比例测试入口。
        method setScaleX(real factor) -> thistype { if (!this.isExist()) { return this; } scaleOverride = RMaxBJ(0,factor); return this.invalidateLayout(); }
        // 设置后续追加文本的原生字号，不追溯修改已有块。
        method setFontSize(real size) -> thistype { if (!this.isExist()) { return this; } defaultFont = RMaxBJ(0.006,RMinBJ(0.04,size)); return this; }
        // 清空内容模型；保留前台图像和已创建帧直到下一次提交。
        method clear() -> thistype {
            integer i;
            if (!this.isExist()) { return this; }
            for (0 <= i < blocks) {
                value[this*TIPV2_BLOCKS+i] = null; texture[this*TIPV2_BLOCKS+i] = null;
                if (gridModel[this*TIPV2_BLOCKS+i] != 0) { gridModel[this*TIPV2_BLOCKS+i].reset(1,0.025); }
            }
            metaCount = 0; blocks = 0; compact = false; sectioned = false; headerIcon = ""; return this.invalidateLayout();
        }
        // 块索引从0开始，-1表示已满；自由布局沿用向顶部追加语义。
        method addText(string text) -> integer {
            integer i = blocks;
            if (!this.isExist() || i >= TIPV2_BLOCKS) { return -1; }
            if (i > 0) { compact = false; }
            value[this*TIPV2_BLOCKS+(i)] = text; texture[this*TIPV2_BLOCKS+(i)] = ""; font[this*TIPV2_BLOCKS+(i)] = defaultFont; tint[this*TIPV2_BLOCKS+(i)] = 0xffe4eceb;
            fixedHeight[this*TIPV2_BLOCKS+(i)] = 0; iconSize[this*TIPV2_BLOCKS+(i)] = 0; blocks += 1;
            this.invalidateLayout(); return i;
        }
        // 添加图文行；图标和文字按实际行高垂直居中。
        method addIconLeft(string text, string path, real size) -> integer {
            integer i = this.addText(text);
            if (i >= 0) { texture[this*TIPV2_BLOCKS+(i)] = path; iconSize[this*TIPV2_BLOCKS+(i)] = RMaxBJ(0.008,RMinBJ(0.05,size)); }
            return i;
        }
        // 添加自有网格块，返回块索引；-1表示块或网格容量已满。
        method addGrid(integer columns, real size) -> integer {
            integer i = this.addText("");
            integer key;
            if (i < 0) { return -1; }
            key = this*TIPV2_BLOCKS+i;
            if (gridModel[key] == 0) { gridModel[key] = tooltipV2Grid.create(); }
            if (gridModel[key] == 0) { blocks -= 1; return -1; }
            gridLimit = IMaxBJ(gridLimit,i+1); gridModel[key].reset(columns,size);
            fixedHeight[key] = -1; return i;
        }
        // 最多32格；caption可空，未拥有时自动叠加灰暗遮罩。
        method addGridCell(integer block, string art, string caption, boolean owned) -> boolean {
            if (!this.isExist() || block < 0 || block >= blocks || fixedHeight[this*TIPV2_BLOCKS+block] != -1) { return false; }
            if (!gridModel[this*TIPV2_BLOCKS+block].add(art,caption,owned)) { return false; }
            this.invalidateLayout(); return true;
        }
        // 添加无原生文本帧的固定高度留白块。
        method addSpacer(real size) -> integer {
            integer i = this.addText("");
            if (i >= 0) { fixedHeight[this*TIPV2_BLOCKS+(i)] = RMaxBJ(0.001,size); }
            return i;
        }
        // 修改已有块文本；同帧多次修改只排队一次。
        method setText(integer i, string text) -> thistype {
            if (this.isExist() && i >= 0 && i < blocks) { value[this*TIPV2_BLOCKS+(i)] = text; this.invalidateLayout(); } return this;
        }
        // 修改指定块字号，保留该块其他格式。
        method setBlockFont(integer i, real size) -> thistype {
            if (this.isExist() && i >= 0 && i < blocks) { font[this*TIPV2_BLOCKS+(i)] = RMaxBJ(0.006,RMinBJ(0.04,size)); this.invalidateLayout(); } return this;
        }
        // 修改指定块ARGB文字颜色。
        method setBlockColor(integer i, integer color) -> thistype {
            if (this.isExist() && i >= 0 && i < blocks) { tint[this*TIPV2_BLOCKS+(i)] = color; this.invalidateLayout(); } return this;
        }
        // 单行短提示居中；超过请求宽度后重新约束测量。
        method layoutTitle(string text) -> thistype { this.clear(); compact = true; this.addText(text); return this; }
        // 自由块布局，从底部文本开始向上追加。
        method layoutFlexible(string text) -> thistype { this.clear(); this.addText(text); return this; }
        // 无副标题的标题与说明布局。
        method layoutTitleDesc(string title, string description) -> thistype {
            return this.layoutText(title,"",description);
        }
        // 固定索引：0正文、1标题、2副标题、3footer；后续追加块排在正文之后。
        method layoutText(string title, string subtitle, string description) -> thistype {
            this.clear(); this.addText(description); this.addText(title); this.addText(subtitle); this.addText("");
            sectioned = true; font[this*TIPV2_BLOCKS+(1)] = 0.012; tint[this*TIPV2_BLOCKS+(1)] = 0xffedf3f2;
            font[this*TIPV2_BLOCKS+(2)] = 0.009; tint[this*TIPV2_BLOCKS+(2)] = 0xff8a9496;
            font[this*TIPV2_BLOCKS+(3)] = 0.010; tint[this*TIPV2_BLOCKS+(3)] = 0xff8a9496; return this;
        }
        // 图文卡：40px头图、标题、副标题与正文，页脚另设。
        method layoutCard(string icon, string title, string subtitle, string description) -> thistype {
            this.layoutText(title,subtitle,description); headerIcon = icon; return this;
        }
        // 副标题支持最多三组短数值；图标所有权归双缓冲银行。
        method addMeta(string path, string text) -> thistype {
            if (!this.isExist() || !sectioned || metaCount >= 3 || text == "" || text == null) { return this; }
            metaPath[this*3+metaCount] = path; metaValue[this*3+metaCount] = text;
            metaCount += 1; return this.invalidateLayout();
        }
        // 清空元数据后恢复 layoutCard/layoutText 传入的普通副标题。
        method clearMeta() -> thistype { if (!this.isExist()) { return this; } metaCount = 0; return this.invalidateLayout(); }
        // 切回普通副标题，可带单个15px图标；清除MetaRow模型。
        method setSubtitle(string text, string icon) -> thistype {
            if (this.isExist() && sectioned) {
                metaCount = 0; value[this*TIPV2_BLOCKS+(2)] = text; texture[this*TIPV2_BLOCKS+(2)] = icon; iconSize[this*TIPV2_BLOCKS+(2)] = 0;
                if (icon != "" && icon != null && text != "" && text != null) { iconSize[this*TIPV2_BLOCKS+(2)] = TIPV2_META_ICON; }
                this.invalidateLayout();
            }
            return this;
        }
        // 设置可选次级段落；非空时自动增加淡分隔线。
        method setFooter(string text) -> thistype {
            if (this.isExist() && sectioned) { this.setText(3,text); } return this;
        }
        private method hasHeaderIcon() -> boolean { return sectioned && headerIcon != "" && headerIcon != null; }
        private method iconGap(integer i) -> real {
            if (sectioned && i == 2) { return TIPV2_META_GAP; } return 0.004;
        }
        private method activeBlock(integer i) -> boolean {
            return (i == 2 && metaCount > 0) || !sectioned || (i != 2 && i != 3) || (value[this*TIPV2_BLOCKS+(i)] != "" && value[this*TIPV2_BLOCKS+(i)] != null);
        }
        private method placeDecoration(integer part, string path, real x, real y, real w, real h, integer alpha) {
            integer back = 1-IMaxBJ(0,front);
            integer index = back*4+part;
            if (decoration[this*8+(index)] == 0) {
                decoration[this*8+(index)] = DzCreateFrameByTagName("BACKDROP","TooltipV2Decoration",bank[this*2+(back)],"",0);
                DzFrameSetIgnoreTrackEvents(decoration[this*8+(index)],true);
                DzFrameSetPriority(decoration[this*8+(index)],1);
            }
            DzFrameShow(decoration[this*8+(index)],true); DzFrameSetAlpha(decoration[this*8+(index)],alpha);
            DzFrameSetTexture(decoration[this*8+(index)],path,0); DzFrameClearAllPoints(decoration[this*8+(index)]);
            DzFrameSetPoint(decoration[this*8+(index)],ANCHOR_TOPLEFT,bank[this*2+(back)],ANCHOR_TOPLEFT,x,y);
            DzFrameSetSize(decoration[this*8+(index)],w,h);
        }
        private method prepareMeta(integer back) {
            integer i;
            integer index;
            for (0 <= i < IMaxBJ(metaCount,metaUsed[this*2+back])) {
                index = this*6+back*3+i;
                if (i < metaCount) {
                    if (metaLabel[index] == 0) {
                        metaLabel[index] = DzCreateFrameByTagName("TEXT","TooltipV2MetaText",bank[this*2+back],"T1",0);
                        DzFrameSetIgnoreTrackEvents(metaLabel[index],true); DzFrameSetPriority(metaLabel[index],2);
                        DzFrameSetFont(metaLabel[index],"fonts\\YaHeiBold.ttf",0.009,0);
                        DzFrameSetTextAlignment(metaLabel[index],9); DzFrameSetTextColor(metaLabel[index],0xff8a9496);
                        metaImage[index] = DzCreateFrameByTagName("BACKDROP","TooltipV2MetaIcon",bank[this*2+back],"",0);
                        DzFrameSetIgnoreTrackEvents(metaImage[index],true); DzFrameSetPriority(metaImage[index],1);
                    }
                    DzFrameShow(metaLabel[index],true); DzFrameSetText(metaLabel[index],metaValue[this*3+i]);
                    DzFrameClearAllPoints(metaLabel[index]); DzFrameSetPoint(metaLabel[index],ANCHOR_TOPLEFT,bank[this*2+back],ANCHOR_TOPLEFT,0,0);
                    DzFrameSetSize(metaLabel[index],0,0);
                    DzFrameShow(metaImage[index],metaPath[this*3+i] != "" && metaPath[this*3+i] != null);
                    if (metaPath[this*3+i] != "" && metaPath[this*3+i] != null) {
                        DzFrameSetTexture(metaImage[index],metaPath[this*3+i],0);
                        DzFrameSetSize(metaImage[index],TIPV2_META_ICON*scale,TIPV2_META_ICON);
                    }
                } else { DzFrameShow(metaLabel[index],false); DzFrameShow(metaImage[index],false); }
            }
            metaUsed[this*2+back] = IMaxBJ(metaUsed[this*2+back],metaCount);
        }
        private method placeMeta(integer back, real x, real y) {
            integer i;
            integer index;
            real h = measuredHeight[this*TIPV2_BLOCKS+2];
            for (0 <= i < metaCount) {
                index = this*6+back*3+i;
                if (metaPath[this*3+i] != "" && metaPath[this*3+i] != null) {
                    DzFrameClearAllPoints(metaImage[index]);
                    DzFrameSetPoint(metaImage[index],ANCHOR_TOPLEFT,bank[this*2+back],ANCHOR_TOPLEFT,x,y-(h-TIPV2_META_ICON)*0.5);
                    x += (TIPV2_META_ICON+TIPV2_META_GAP)*scale;
                }
                DzFrameClearAllPoints(metaLabel[index]);
                DzFrameSetPoint(metaLabel[index],ANCHOR_TOPLEFT,bank[this*2+back],ANCHOR_TOPLEFT,x,y-(h-DzFrameGetRealHeight(metaLabel[index]))*0.5);
                x += DzFrameGetRealWidth(metaLabel[index])+TIPV2_SUBTITLE_GAP*scale;
            }
        }
        private method prepare() {
            integer back = 1-IMaxBJ(0,front);
            integer i;
            integer index;
            real w;
            DzFrameSetAlpha(bank[this*2+(back)],0);
            for (0 <= i < 4) { if (decoration[this*8+(back*4+i)] != 0) { DzFrameShow(decoration[this*8+(back*4+i)],false); } }
            scale = scaleOverride; if (scale <= 0) { scale = GetResizeRate(); }
            scale = RMaxBJ(0.25,RMinBJ(3,scale));
            layoutContentWidth = contentWidth;
            // 保留模型宽度；带头图时给标题至少留出可读列，切回文本仍恢复请求宽度。
            if (this.hasHeaderIcon()) { layoutContentWidth = RMaxBJ(0.06,contentWidth); }
            for (0 <= i < IMaxBJ(blocks,used[this*2+(back)])) {
                index = back*TIPV2_BLOCKS+i;
                if (i < blocks && this.activeBlock(i) && !(i == 2 && metaCount > 0) && fixedHeight[this*TIPV2_BLOCKS+(i)] == 0) {
                    if (label[this*48+(index)] == 0) {
                        label[this*48+(index)] = DzCreateFrameByTagName("TEXT","TooltipV2Text",bank[this*2+(back)],"T1",0);
                        DzFrameSetIgnoreTrackEvents(label[this*48+(index)],true); DzFrameSetPriority(label[this*48+(index)],2);
                    }
                    DzFrameShow(label[this*48+(index)],true); DzFrameClearAllPoints(label[this*48+(index)]);
                    DzFrameSetPoint(label[this*48+(index)],ANCHOR_TOPLEFT,bank[this*2+(back)],ANCHOR_TOPLEFT,0,0);
                    if (cachedFont[this*48+(index)] != font[this*TIPV2_BLOCKS+(i)]) {
                        DzFrameSetFont(label[this*48+(index)],"fonts\\YaHeiBold.ttf",font[this*TIPV2_BLOCKS+(i)],0);
                        cachedFont[this*48+(index)] = font[this*TIPV2_BLOCKS+(i)];
                    }
                    DzFrameSetTextAlignment(label[this*48+(index)],9);
                    DzFrameSetTextColor(label[this*48+(index)],tint[this*TIPV2_BLOCKS+(i)]);
                    if (value[this*TIPV2_BLOCKS+(i)] == null) { DzFrameSetText(label[this*48+(index)],""); } else { DzFrameSetText(label[this*48+(index)],value[this*TIPV2_BLOCKS+(i)]); }
                    w = layoutContentWidth*scale;
                    if (sectioned && (i == 1 || i == 2) && this.hasHeaderIcon()) { w = RMaxBJ(0.006*scale,w-TIPV2_HEADER_ADVANCE*scale); }
                    if (iconSize[this*TIPV2_BLOCKS+(i)] > 0) { w = RMaxBJ(0.006*scale,w-(iconSize[this*TIPV2_BLOCKS+(i)]+this.iconGap(i))*scale); }
                    if (compact || autoNarrow) { w = 0; }
                    DzFrameSetSize(label[this*48+(index)],RMaxBJ(0,w),0);
                    if (iconSize[this*TIPV2_BLOCKS+(i)] > 0) {
                        if (image[this*48+(index)] == 0) {
                            image[this*48+(index)] = DzCreateFrameByTagName("BACKDROP","TooltipV2Icon",bank[this*2+(back)],"",0);
                            DzFrameSetIgnoreTrackEvents(image[this*48+(index)],true); DzFrameSetPriority(image[this*48+(index)],1);
                        }
                        DzFrameSetTexture(image[this*48+(index)],texture[this*TIPV2_BLOCKS+(i)],0); DzFrameShow(image[this*48+(index)],true);
                        DzFrameSetSize(image[this*48+(index)],iconSize[this*TIPV2_BLOCKS+(i)]*scale,iconSize[this*TIPV2_BLOCKS+(i)]);
                    } else if (image[this*48+(index)] != 0) { DzFrameShow(image[this*48+(index)],false); }
                } else {
                    if (label[this*48+(index)] != 0) { DzFrameShow(label[this*48+(index)],false); }
                    if (image[this*48+(index)] != 0) { DzFrameShow(image[this*48+(index)],false); }
                }
                if (gridModel[this*TIPV2_BLOCKS+i] != 0) {
                    gridModel[this*TIPV2_BLOCKS+i].prepare(back,bank[this*2+back],scale,layoutContentWidth*scale,i < blocks && fixedHeight[this*TIPV2_BLOCKS+i] == -1);
                }
                measuredWidth[this*TIPV2_BLOCKS+(i)] = -1; measuredHeight[this*TIPV2_BLOCKS+(i)] = -1;
            }
            this.prepareMeta(back);
            used[this*2+(back)] = IMaxBJ(used[this*2+(back)],blocks);
            clamped = false; attempts = 0; preparedVersion = revision; waitUntil = frame+TIPV2_MEASURE_DELAY; phase = 2;
        }
        private method measure() {
            integer back = 1-IMaxBJ(0,front);
            integer i;
            integer index;
            real w;
            real h;
            real metaHeight;
            integer metaIndex;
            integer m;
            real maxWidth = 0;
            real sum = 0;
            boolean stable = true;
            boolean valid = true;
            if (preparedVersion != revision) { phase = 1; return; }
            attempts += 1;
            for (0 <= i < blocks) {
                index = back*TIPV2_BLOCKS+i;
                w = 0; h = fixedHeight[this*TIPV2_BLOCKS+(i)];
                if (!this.activeBlock(i)) { h = 0; }
                else if (h == -1) {
                    if (!gridModel[this*TIPV2_BLOCKS+i].measure(back)) { valid = false; }
                    w = gridModel[this*TIPV2_BLOCKS+i].getWidth(); h = gridModel[this*TIPV2_BLOCKS+i].getHeight();
                }
                else if (i == 2 && metaCount > 0) {
                    for (0 <= m < metaCount) {
                        metaIndex = this*6+back*3+m;
                        metaHeight = DzFrameGetRealHeight(metaLabel[metaIndex]);
                        if (metaHeight <= 0.00001 || DzFrameGetRealWidth(metaLabel[metaIndex]) <= 0.00001) { valid = false; }
                        w += DzFrameGetRealWidth(metaLabel[metaIndex]);
                        if (m > 0) { w += TIPV2_SUBTITLE_GAP*scale; }
                        if (metaPath[this*3+m] != "" && metaPath[this*3+m] != null) {
                            w += (TIPV2_META_ICON+TIPV2_META_GAP)*scale;
                            metaHeight = RMaxBJ(metaHeight,TIPV2_META_ICON);
                        }
                        h = RMaxBJ(h,metaHeight);
                    }
                }
                else if (h == 0) {
                    w = DzFrameGetRealWidth(label[this*48+(index)]); h = DzFrameGetRealHeight(label[this*48+(index)]);
                    if (value[this*TIPV2_BLOCKS+(i)] == "" || value[this*TIPV2_BLOCKS+(i)] == null) { h = RMaxBJ(font[this*TIPV2_BLOCKS+(i)],h); }
                    if (compact && !clamped && w > contentWidth*scale) {
                        DzFrameSetSize(label[this*48+(index)],contentWidth*scale,0);
                        clamped = true; waitUntil = frame+TIPV2_MEASURE_DELAY; return;
                    }
                    if (h <= 0.00001 || (value[this*TIPV2_BLOCKS+(i)] != "" && value[this*TIPV2_BLOCKS+(i)] != null && w <= 0.00001)) { valid = false; }
                    if (iconSize[this*TIPV2_BLOCKS+(i)] > 0) { w += (iconSize[this*TIPV2_BLOCKS+(i)]+this.iconGap(i))*scale; h = RMaxBJ(h,iconSize[this*TIPV2_BLOCKS+(i)]); }
                }
                if (RAbsBJ(w-measuredWidth[this*TIPV2_BLOCKS+(i)]) > 0.00001 || RAbsBJ(h-measuredHeight[this*TIPV2_BLOCKS+(i)]) > 0.00001) { stable = false; }
                measuredWidth[this*TIPV2_BLOCKS+(i)] = w; measuredHeight[this*TIPV2_BLOCKS+(i)] = h;
                if (autoNarrow && sectioned && (i == 1 || i == 2) && this.hasHeaderIcon()) {
                    maxWidth = RMaxBJ(maxWidth,w+TIPV2_HEADER_ADVANCE*scale);
                }
                maxWidth = RMaxBJ(maxWidth,w); sum += h;
            }
            if (autoNarrow && !compact && !clamped && valid && stable) {
                layoutContentWidth = RMaxBJ(narrowMinimum,RMinBJ(contentWidth,maxWidth/scale));
                if (this.hasHeaderIcon()) { layoutContentWidth = RMaxBJ(0.06,layoutContentWidth); }
                for (0 <= i < blocks) {
                    index = back*TIPV2_BLOCKS+i;
                    if (this.activeBlock(i) && !(i == 2 && metaCount > 0) && fixedHeight[this*TIPV2_BLOCKS+i] == 0) {
                        w = layoutContentWidth*scale;
                        if (sectioned && (i == 1 || i == 2) && this.hasHeaderIcon()) { w = w-TIPV2_HEADER_ADVANCE*scale; }
                        if (iconSize[this*TIPV2_BLOCKS+i] > 0) { w = w-(iconSize[this*TIPV2_BLOCKS+i]+this.iconGap(i))*scale; }
                        DzFrameSetSize(label[this*48+index],RMaxBJ(0.006*scale,w),0);
                    }
                }
                clamped = true; waitUntil = frame+TIPV2_MEASURE_DELAY; return;
            }
            if (sectioned) {
                headerHeight = measuredHeight[this*TIPV2_BLOCKS+(1)];
                if (this.activeBlock(2)) { headerHeight += TIPV2_SUBTITLE_GAP+measuredHeight[this*TIPV2_BLOCKS+(2)]; }
                if (this.hasHeaderIcon()) { headerHeight = RMaxBJ(headerHeight,TIPV2_HEADER_ICON); }
                sum = headerHeight+TIPV2_RULE_SPAN+measuredHeight[this*TIPV2_BLOCKS+(0)];
                for (4 <= i < blocks) { sum += 0.004+measuredHeight[this*TIPV2_BLOCKS+(i)]; }
                if (this.activeBlock(3)) { sum += TIPV2_RULE_SPAN+measuredHeight[this*TIPV2_BLOCKS+(3)]; }
            } else if (blocks > 1) { sum += (blocks-1)*0.004; }
            if (!compact) { maxWidth = layoutContentWidth*scale; }
            nextWidth = RMaxBJ(0.044*scale,maxWidth+0.016*scale);
            nextHeight = RMaxBJ(0.038,sum+0.015);
            if (compact) { nextHeight = RMaxBJ(0.021,sum+0.010); }
            if (valid && stable) { phase = 3; }
            else if (attempts >= 90) { error = 1; this.cancelPending(); }
            else { waitUntil = frame+1; }
        }
        private method placeBlock(integer i, real x, real y) {
            integer back = 1-IMaxBJ(0,front);
            integer index = back*TIPV2_BLOCKS+i;
            if (fixedHeight[this*TIPV2_BLOCKS+i] == -1) { gridModel[this*TIPV2_BLOCKS+i].place(back,x,y); return; }
            if (i == 2 && metaCount > 0) { this.placeMeta(back,x,y); return; }
            if (!this.activeBlock(i) || fixedHeight[this*TIPV2_BLOCKS+(i)] != 0) { return; }
            if (iconSize[this*TIPV2_BLOCKS+(i)] > 0) {
                DzFrameClearAllPoints(image[this*48+(index)]);
                DzFrameSetPoint(image[this*48+(index)],ANCHOR_TOPLEFT,bank[this*2+(back)],ANCHOR_TOPLEFT,x,y-(measuredHeight[this*TIPV2_BLOCKS+(i)]-iconSize[this*TIPV2_BLOCKS+(i)])*0.5);
                x += (iconSize[this*TIPV2_BLOCKS+(i)]+this.iconGap(i))*scale;
            }
            DzFrameClearAllPoints(label[this*48+(index)]);
            if (iconSize[this*TIPV2_BLOCKS+(i)] > 0) { y = y - (measuredHeight[this*TIPV2_BLOCKS+(i)]-DzFrameGetRealHeight(label[this*48+(index)]))*0.5; }
            DzFrameSetPoint(label[this*48+(index)],ANCHOR_TOPLEFT,bank[this*2+(back)],ANCHOR_TOPLEFT,x,y);
        }
        private method placeSections() {
            integer back = 1-IMaxBJ(0,front);
            integer i;
            real x = 0.008*scale;
            real headerX = x;
            real y = -0.0075;
            if (this.hasHeaderIcon()) {
                // 外框40px，内部图标留2px边；切图沿用LuaLib原始资产。
                this.placeDecoration(3,"ui\\tooltip-v2\\icon-frame.blp",x,y,TIPV2_HEADER_ICON*scale,TIPV2_HEADER_ICON,255);
                this.placeDecoration(2,headerIcon,x+TIPV2_ICON_INSET*scale,y-TIPV2_ICON_INSET,TIPV2_ICON_INNER*scale,TIPV2_ICON_INNER,255);
                headerX += TIPV2_HEADER_ADVANCE*scale;
            }
            this.placeBlock(1,headerX,y);
            this.placeBlock(2,headerX,y-measuredHeight[this*TIPV2_BLOCKS+(1)]-TIPV2_SUBTITLE_GAP);
            y = y - headerHeight - TIPV2_RULE_TOP;
            this.placeDecoration(0,"ui\\tooltip-v2\\divider.blp",x,y,layoutContentWidth*scale,TIPV2_RULE_HEIGHT,173);
            y = y - TIPV2_RULE_AFTER;
            this.placeBlock(0,x,y); y = y - measuredHeight[this*TIPV2_BLOCKS+(0)];
            for (i = blocks-1; i >= 4; i -= 1) { y = y - 0.004; this.placeBlock(i,x,y); y = y - measuredHeight[this*TIPV2_BLOCKS+(i)]; }
            if (this.activeBlock(3)) {
                y = y - TIPV2_RULE_TOP;
                this.placeDecoration(1,"ui\\tooltip-v2\\divider.blp",x,y,layoutContentWidth*scale,TIPV2_RULE_HEIGHT,115);
                y = y - TIPV2_RULE_AFTER; this.placeBlock(3,x,y);
            }
        }
        // 组调度仅在全部成员准备好后调用；不读刚设置的原生尺寸。
        method commitPrepared() {
            integer back = 1-IMaxBJ(0,front);
            integer i;
            integer index;
            real x;
            real y = -0.0075;
            if (!this.isPrepared()) { return; }
            if (compact) { y = -0.005; }
            DzFrameSetSize(bank[this*2+(back)],nextWidth,nextHeight);
            if (!sectioned) {
                for (i = blocks-1; i >= 0; i -= 1) {
                    x = TIPV2_PADDING_X*scale;
                    if (compact) { x = (nextWidth-measuredWidth[this*TIPV2_BLOCKS+(i)])*0.5; }
                    this.placeBlock(i,x,y);
                    y = y - measuredHeight[this*TIPV2_BLOCKS+(i)] - TIPV2_BLOCK_GAP;
                }
            }
            frontRules = 0;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            frontIcon = false; frontSubtitleIcon = false;
#endif
            if (sectioned) {
                this.placeSections(); frontRules = 1;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
                frontIcon = this.hasHeaderIcon(); frontSubtitleIcon = metaCount == 0 && this.activeBlock(2) && iconSize[this*TIPV2_BLOCKS+(2)] > 0;
#endif
                if (this.activeBlock(3)) { frontRules = 2; }
            }
            skin[this*2+(back)].layout(compact,nextWidth,nextHeight,scale);
            if (front >= 0) { DzFrameSetAlpha(bank[this*2+(front)],0); }
            width = nextWidth; height = nextHeight; DzFrameSetSize(root,width,height);
            front = back;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            frontBlocks = blocks; frontMetaCount = metaCount;
#endif
            if (queued) { queued = false; pendingCount -= 1; }
            phase = 0; committedVersion = revision; visible = false;
            this.applyPoint(); visibilityChanged();
        }
        // 推进已排队模型的准备、稳定测量与单卡提交。
        static method stepPending() {
            integer i;
            thistype tip;
            frame += 1;
            for (1 <= i <= count) {
                tip = live[i];
                if (tip.phase == 1) { tip.prepare(); }
                else if (tip.phase == 2 && frame >= tip.waitUntil) { tip.measure(); }
                if (tip.phase == 3 && tip.groupOwner == 0) { tip.commitPrepared(); }
            }
        }
        // 同步初始化注册的窗口回调；只将跟随窗口的实例标脏。
        static method onResize() -> boolean {
            integer i;
            for (1 <= i <= count) { if (live[i].scaleOverride == 0) { live[i].invalidateLayout(); } }
            return true;
        }
        // 底层自有实例入口；业务应借用tipUI的三个永久槽位。
        static method create() -> thistype {
            thistype this;
            integer i;
            // 保护平铺原生帧数组；业务通过 tipUI 三槽位复用，不会增长至此上限。
            if (count >= 169) { return 0; }
            this = allocate(); if (this == 0) { return 0; }
            serial += 1; epoch = serial;
            count += 1; live[count] = this; slot = count;
            sectioned = false; headerIcon = ""; frontRules = 0; queued = false; metaCount = 0; gridLimit = 0;
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            frontIcon = false; frontSubtitleIcon = false; frontBlocks = 0; frontMetaCount = 0;
#endif
            for (0 <= i < 8) { decoration[this*8+(i)] = 0; }
            blocks = 0; defaultFont = TIPV2_BODY_FONT; contentWidth = TIPV2_CONTENT_WIDTH; autoNarrow = false; narrowMinimum = 0.13; scaleOverride = 0; scale = 1;
            front = -1; phase = 0; revision = 0; committedVersion = -1; groupOwner = 0;
            wanted = false; visible = false; error = 0; compact = false;
            width = 0; height = 0; target = 0; targetEpoch = 0;
            root = DzCreateFrameByTagName("FRAME","TooltipV2Root",DzGetGameUI(),"",0);
            DzFrameSetIgnoreTrackEvents(root,true); DzFrameSetPriority(root,10); DzFrameSetSize(root,0.001,0.001);
            for (0 <= i < 2) {
                used[this*2+(i)] = 0; metaUsed[this*2+i] = 0;
                bank[this*2+(i)] = DzCreateFrameByTagName("FRAME","TooltipV2Bank",root,"",0);
                DzFrameSetIgnoreTrackEvents(bank[this*2+(i)],true); DzFrameSetSize(bank[this*2+(i)],0.001,0.001);
                DzFrameSetPoint(bank[this*2+(i)],ANCHOR_TOPLEFT,root,ANCHOR_TOPLEFT,0,0);
                DzFrameSetAlpha(bank[this*2+(i)],0); skin[this*2+(i)] = tooltipV2Skin.create(bank[this*2+(i)]);
            }
            this.setAbsPoint(ANCHOR_BOTTOMRIGHT,0.78,0.17);
            return this;
        }
        method onDestroy() {
            integer i;
            integer b;
            integer index;
            thistype other;
            this.cancelPending(); revision += 1; wanted = false;
            if (groupOwner != 0) { groupsChanged = true; }
            // 释放根帧前断开直接依赖；后继通过可见性检查隐藏。
            for (1 <= i <= count) {
                other = live[i];
                if (other.target == this && other.targetEpoch == epoch) {
                    other.show(false); other.setAbsPoint(ANCHOR_TOPLEFT,0,0.6);
                }
            }
            for (0 <= i < gridLimit) {
                if (gridModel[this*TIPV2_BLOCKS+i] != 0) { gridModel[this*TIPV2_BLOCKS+i].destroy(); gridModel[this*TIPV2_BLOCKS+i] = 0; }
            }
            gridLimit = 0;
            for (0 <= b < 2) {
                for (0 <= i < metaUsed[this*2+b]) {
                    index = this*6+b*3+i;
                    DzDestroyFrame(metaLabel[index]); DzDestroyFrame(metaImage[index]);
                    metaLabel[index] = 0; metaImage[index] = 0;
                }
                metaUsed[this*2+b] = 0;
                for (0 <= i < used[this*2+(b)]) {
                    index = b*TIPV2_BLOCKS+i;
                    if (image[this*48+(index)] != 0) { DzDestroyFrame(image[this*48+(index)]); image[this*48+(index)] = 0; }
                    if (label[this*48+(index)] != 0) { DzDestroyFrame(label[this*48+(index)]); label[this*48+(index)] = 0; }
                    cachedFont[this*48+(index)] = 0;
                }
                used[this*2+(b)] = 0;
            }
            for (0 <= i < 8) { if (decoration[this*8+(i)] != 0) { DzDestroyFrame(decoration[this*8+(i)]); decoration[this*8+(i)] = 0; } }
            for (0 <= i < 3) { metaValue[this*3+i] = null; metaPath[this*3+i] = null; }
            headerIcon = null;
            for (0 <= i < blocks) { value[this*TIPV2_BLOCKS+(i)] = null; texture[this*TIPV2_BLOCKS+(i)] = null; }
            for (0 <= i < 2) { skin[this*2+(i)].destroy(); DzDestroyFrame(bank[this*2+(i)]); bank[this*2+(i)] = 0; }
            DzDestroyFrame(root); root = 0;
            if (slot > 0 && slot <= count) {
                live[slot] = live[count]; live[slot].slot = slot; live[count] = 0; count -= 1;
            }
            slot = 0; groupOwner = 0; visibilityChanged();
        }
    }

    // 借用至多8张卡片；组负责就绪屏障、联排和整组边界，不拥有成员。
    public struct tooltipV2Group {
        private static thistype live[];
        private static integer count = 0;
        private integer slot;
        private static tooltipV2 member[];
        private static integer generation[];
        private integer size;
        private real x;
        private real y;
        private real gap;
        private boolean left;
        private boolean dirty;
        private boolean wanted;
        private integer error;
        private real totalWidth;
        private real totalHeight;
        STRUCT_SHARED_METHODS(tooltipV2Group)
        // 0为正常；1测量失败、2成员失效、3整组超出屏幕。
        method getError() -> integer { return error; }
        // 最近提交的可见外宽，包含留白及横向缩放。
        method getWidth() -> real { return totalWidth; }
        // 最近提交的可见外高，单位为原生画布。
        method getHeight() -> real { return totalHeight; }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        static method liveCount() -> integer { return count; }
#endif
        private method markDirty() { if (!dirty) { dirty = true; dirtyGroups += 1; } }
        // 创建借用组；销毁组不销毁卡片。
        static method create(real spacing) -> thistype {
            thistype this;
            if (count >= 1023) { return 0; }
            this = allocate(); if (this == 0) { return 0; }
            size = 0; x = 0.78; y = 0.53; gap = RMaxBJ(0,spacing); left = true; wanted = false;
            dirty = false; this.markDirty(); error = 0; totalWidth = 0; totalHeight = 0;
            count += 1; live[count] = this; slot = count; return this;
        }
        // 将未归组的成员借入，记录其代数并等待整组提交。
        method add(tooltipV2 tip) -> boolean {
            if (!this.isExist() || !tip.isExist() || tip.groupOwner != 0 || size >= 8) { return false; }
            member[this*8+(size)] = tip; generation[this*8+(size)] = tip.getEpoch(); size += 1;
            tip.groupOwner = this; tip.show(false); this.markDirty(); return true;
        }
        // 设置线性组的原生坐标和向左/向右方向。
        method setPosition(real px, real py, boolean toLeft) -> thistype { x = px; y = py; left = toLeft; this.markDirty(); return this; }
        method show(boolean state) -> thistype {
            integer i;
            wanted = state; this.markDirty();
            if (!state) { for (0 <= i < size) { if (member[this*8+(i)].isExist() && member[this*8+(i)].getEpoch() == generation[this*8+(i)]) { member[this*8+(i)].show(false); } } }
            return this;
        }
        private method failLayout(integer reason) {
            integer i;
            tooltipV2 tip;
            error = reason; wanted = false;
            for (0 <= i < size) {
                tip = member[this*8+(i)];
                if (tip.isExist() && tip.getEpoch() == generation[this*8+(i)]) { tip.cancelPending(); tip.show(false); }
            }
            if (dirty) { dirtyGroups -= 1; dirty = false; }
        }
        private method step() {
            integer i;
            real w = 0;
            real h = 0;
            real px;
            real py;
            boolean ready = true;
            boolean changed = dirty;
            tooltipV2 tip;
            for (0 <= i < size) {
                tip = member[this*8+(i)];
                if (!tip.isExist() || tip.getEpoch() != generation[this*8+(i)]) { this.failLayout(2); return; }
                if (!tip.isReady() && !tip.isPrepared()) { ready = false; }
                if (tip.isPrepared()) { changed = true; }
                if (tip.getError() != 0) { this.failLayout(1); return; }
                w += tip.layoutWidth(); h = RMaxBJ(h,tip.layoutHeight());
            }
            if (!ready || !changed || size == 0) { return; }
            w += (size-1)*gap;
            if (w > 0.78 || h > 0.58) { this.failLayout(3); return; }
            totalWidth = w; totalHeight = h; error = 0;
            px = RMaxBJ(0.01,RMinBJ(0.79-w,x));
            if (left) { px = RMaxBJ(0.01+w,RMinBJ(0.79,x)); }
            py = RMaxBJ(0.01+h,RMinBJ(0.59,y));
            for (0 <= i < size) { member[this*8+(i)].commitPrepared(); }
            if (left) { member[this*8+(0)].setAbsPoint(ANCHOR_TOPRIGHT,px,py); }
            else { member[this*8+(0)].setAbsPoint(ANCHOR_TOPLEFT,px,py); }
            for (1 <= i < size) {
                if (left) { member[this*8+(i)].alignToTooltip(ANCHOR_TOPRIGHT,member[this*8+(i-1)],ANCHOR_TOPLEFT,-gap,0); }
                else { member[this*8+(i)].alignToTooltip(ANCHOR_TOPLEFT,member[this*8+(i-1)],ANCHOR_TOPRIGHT,gap,0); }
            }
            for (0 <= i < size) { member[this*8+(i)].show(wanted); }
            if (dirty) { dirtyGroups -= 1; dirty = false; }
        }
        // 唯一绘制入口；空闲时不读原生帧、不遍历实例或组。
        static method onUpdate() -> boolean {
            integer i;
            if (pendingCount == 0 && dirtyGroups == 0 && !groupsChanged) { return true; }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            activeDraws += 1;
#endif
            groupsChanged = false;
            tooltipV2.stepPending();
            for (1 <= i <= count) { live[i].step(); }
            return true;
        }
        method onDestroy() {
            integer i;
            tooltipV2 tip;
            for (0 <= i < size) {
                tip = member[this*8+(i)];
                if (tip.isExist() && tip.getEpoch() == generation[this*8+(i)]) {
                    tip.groupOwner = 0; tip.show(false); tip.setAbsPoint(ANCHOR_TOPLEFT,0,0.6);
                }
                member[this*8+(i)] = 0;
            }
            if (dirty) { dirtyGroups -= 1; dirty = false; }
            size = 0;
            if (slot > 0 && slot <= count) {
                live[slot] = live[count]; live[slot].slot = slot; live[count] = 0; count -= 1;
            }
            slot = 0;
        }
    }
    function onInit() {
        hardware.regUpdateEvent(function tooltipV2Group.onUpdate);
        hardware.regResizeEvent(function tooltipV2.onResize);
    }
}
//! endzinc
#endif
