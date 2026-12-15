#ifndef UIDialogIncluded
#define UIDialogIncluded

#include "Crainax/config/SharedMethod.h"
#include "Crainax/ui/constants/UIConstants.j"

//! zinc
/*
通用分页对话框。dialogData 在同步域管理数据、注册回调并核对会话。
仅所属玩家创建 uidialog，内容、悬停、翻页、拖拽和动画均在本地执行。
SyncBus 通道 UIDialog 只接收 C,<id>,<token>,<pos>，校验通过后同步派发点击。
show 当帧建帧，refresh 复用命中层。关闭先停止监听、补发离开，再由子到父释放。
*/

//# dependency:map/fonts/YaHeiBold.ttf
//# dependency:resource/ui/frame/shell0.blp
//# dependency:resource/ui/frame/shell1.blp
//# dependency:resource/ui/frame/shell2.blp
//# dependency:resource/ui/frame/shell3.blp
//# dependency:resource/ui/frame/shell4.blp
//# dependency:resource/ui/frame/shell5.blp
//# dependency:resource/ui/frame/shell6.blp
//# dependency:resource/ui/frame/shell7.blp
//# dependency:resource/ui/frame/shell8.blp
//# dependency:resource/ui/frame/title-left.blp
//# dependency:resource/ui/frame/title-right.blp
//# dependency:resource/ui/frame/rule.blp
//# dependency:resource/ui/frame/stripes.blp
//# dependency:resource/ui/frame/btn-idle0.blp
//# dependency:resource/ui/frame/btn-idle1.blp
//# dependency:resource/ui/frame/btn-idle2.blp
//# dependency:resource/ui/frame/btn-hover0.blp
//# dependency:resource/ui/frame/btn-hover1.blp
//# dependency:resource/ui/frame/btn-hover2.blp
//# dependency:resource/ui/frame/btn-pressed0.blp
//# dependency:resource/ui/frame/btn-pressed1.blp
//# dependency:resource/ui/frame/btn-pressed2.blp
//# dependency:resource/ui/frame/tab-idle0.blp
//# dependency:resource/ui/frame/tab-idle1.blp
//# dependency:resource/ui/frame/tab-idle2.blp
//# dependency:resource/ui/frame/tab-hover0.blp
//# dependency:resource/ui/frame/tab-hover1.blp
//# dependency:resource/ui/frame/tab-hover2.blp
//# dependency:resource/ui/frame/tab-pressed0.blp
//# dependency:resource/ui/frame/tab-pressed1.blp
//# dependency:resource/ui/frame/tab-pressed2.blp

#define UIDIALOG_PAGE_ITEM_MAX 9 // 每页槽数
#define UIDIALOG_SYNC_TAG "UIDialog" // 点击通道
#define UIDIALOG_WIDTH 0.268 // 默认逻辑宽度
#define UIDIALOG_CENTER_OFFSET_Y 0.080 // 居中时向上偏移
#define UIDIALOG_HASH_KEY_PAGE 1 // 本地页码子键

library UIDialog requires SyncBus,UIButton,UIImage,UIText,UIHashTable,HashTable,FrameTheme,FrameNineSlice,FrameCoordinates,UIExtendDrag,UIExtendEvent,UIExtendResize,UIButtonPressFx,UIAnimTimer,Hardware,Music {
    private constant real PX = 1.0 / 1800.0; // 设计像素单位
    private constant real ROW_HEIGHT = 0.029; // 选项行高
    private constant real ROW_GAP = 6.0 / 1800.0; // 行间距
    private constant real RULE_HEIGHT = 0.0016; // 主分割线高度
    private constant real TAB_HEIGHT = 40.0 / 1800.0; // 翻页键高度
    private constant real TITLE_LINE = 38.0 / 1800.0; // 标题行高

    private dialogData currentData      = 0; // 同步点击数据
    private dialogData currentDataAsync = 0; // 本地内容或悬停数据
    private integer currentPos          = 0; // 同步点击序号
    private integer currentPosAsync     = 0; // 本地内容或悬停序号
    private integer currentFrameAsync   = 0; // 本地悬停命中帧
    private string currentContent       = ""; // 本地内容回填文本
    private integer dialogGeneration[]; // 按实例编号递增的会话代数

    // 同步读取本次点击的数据。
    public function GetUIDialogData() -> dialogData {
        return currentData;
    }

    // 本地读取内容或悬停数据。
    public function GetUIDialogDataAsync() -> dialogData {
        return currentDataAsync;
    }

    // 同步读取点击的全局序号。
    public function GetUIDialogPos() -> integer {
        return currentPos;
    }

    // 本地读取内容或悬停的全局序号。
    public function GetUIDialogPosAsync() -> integer {
        return currentPosAsync;
    }

    // 本地读取悬停回调借用的命中帧。
    public function GetUIDialogFrameAsync() -> integer {
        return currentFrameAsync;
    }

    // 本地回填当前选项文案。
    public function CallbackUIDialogContent(string s) {
        currentContent = s;
    }

    // 同步解析报文，返回下一个逗号的位置。
    private function UIDialogFindComma(string s, integer startPos) -> integer {
        integer i = startPos;
        integer len = StringLength(s);
        while (i < len) {
            if (SubString(s, i, i + 1) == ",") {
                return i;
            }
            i += 1;
        }
        return -1;
    }

    // 只持有视觉子帧。外层透明按钮负责定位、命中、Tooltip 所有权和事件。
    private struct dialogFace {
        private uiImage left; // 左端帽
        private uiImage middle; // 居中拉伸段
        private uiImage right; // 右端帽
        private uiImage stripes; // 选项右下斜纹，页签为零
        private uiText label; // 固定文案
        private string prefix; // 贴图状态前缀
        private real cap; // 端帽原宽
        private real height; // 原始高度
        private real width; // 布局宽度
        private uiButtonPressFx fx; // 按压反馈

        // 本地按状态更换三段贴图。
        static method paint(integer id, string state) {
            thistype this = id;
            string path = prefix + state;
            left.setTexture(FrameTexture(path + "0"));
            middle.setTexture(FrameTexture(path + "1"));
            right.setTexture(FrameTexture(path + "2"));
        }

        // 本地按中心缩放三段和斜纹，命中层不变。
        static method resize(integer id, real k) {
            thistype this = id;
            real h = height * k;
            real rate = GetResizeRate();
            DzFrameSetSize(middle.ui,(width - 2 * cap) * k * rate,h);
            DzFrameSetSize(left.ui,cap * k * rate,h);
            DzFrameSetSize(right.ui,cap * k * rate,h);
            if (stripes != 0) {
                DzFrameSetSize(stripes.ui,0.013 * k * rate,0.006 * k);
                DzFrameClearAllPoints(stripes.ui);
                DzFrameSetPoint(stripes.ui,ANCHOR_BOTTOMRIGHT,right.ui,ANCHOR_BOTTOMRIGHT,-0.006 * k * rate,0.004 * k);
            }
        }

        // 本地窗口变化时按当前按压倍率重排可见皮肤。
        method resizeVisible(uiBtn hit) {
            if (DzFrameIsVisible(hit.ui)) { thistype.resize(this,fx.scale); }
        }

        // 本地建立视觉层，绑定绘制和缩放回调。
        static method create(integer hit, boolean tab) -> thistype {
            thistype this = allocate();
            width = 0.12;
            height = ROW_HEIGHT;
            cap = 0.00725;
            prefix = "btn-";
            middle = uiImage.create(hit).setPoint(ANCHOR_CENTER,hit,ANCHOR_CENTER,0,0);
            left = uiImage.create(hit).setPoint(ANCHOR_RIGHT,middle.ui,ANCHOR_LEFT,0,0);
            right = uiImage.create(hit).setPoint(ANCHOR_LEFT,middle.ui,ANCHOR_RIGHT,0,0);
            DzFrameSetIgnoreTrackEvents(middle.ui,true);
            DzFrameSetIgnoreTrackEvents(left.ui,true);
            DzFrameSetIgnoreTrackEvents(right.ui,true);
            stripes = 0;
            if (tab) {
                prefix = "tab-";
                height = TAB_HEIGHT;
                cap = cap * height / 0.030;
            } else {
                stripes = uiImage.create(hit).setTexture(FrameTexture("stripes"));
                DzFrameSetIgnoreTrackEvents(stripes.ui,true);
            }
            label = uiText.create(hit).setAlign(4).setPoint(ANCHOR_CENTER,hit,ANCHOR_CENTER,0,0);
            DzFrameSetIgnoreTrackEvents(label.ui,true);
            if (tab) { FrameFont(label,16 * PX); }
            else { FrameFont(label,0.011); }
            fx = uiButtonPressFx.bind(hit,0,1.0,null,true);
            fx.setPressScale(0.96);
            fx.setPainter(this,pressSkinEvent.dialogFace.paint);
            fx.setScaler(this,pressScaleEvent.dialogFace.resize);
            return this;
        }

        // 本地定位命中层并刷新皮肤和文案。
        method layout(uiBtn hit, frameNineSlice shell, real x, real y, real w, string caption) {
            width = w;
            // 翻页当帧外壳的原生实高仍可能是上一页的值。用已知高度对齐中心，
            // 使 FrameCoordinates 读取命中帧中心时不再依赖旧的父帧尺寸。
            hit.exReSize(w,height).exRePoint(ANCHOR_CENTER,shell.root.ui,ANCHOR_CENTER,x,(shell.height - height) * 0.5 - y);
            if (stripes != 0) {
                stripes.show(w >= 0.105);
                label.exReSize(w - 32 * PX,height);
                fx.reset();
                thistype.resize(this,1.0);
            } else {
                // 翻页不更换页签的用途，保留这次按压直至抬起。
                DzFrameSetScale(label.ui,RMinBJ(1.0,w / (68 * PX)));
                thistype.resize(this,fx.scale);
            }
            label.setText(caption);
            fx.setEnabled(true);
            hit.show(true);
        }
        // 本地停止反馈并隐藏命中层。
        method hide(uiBtn hit) {
            fx.setEnabled(false);
            hit.show(false);
        }
        // 本地解除反馈，先于命中帧销毁。
        method unbind() {
            fx.destroy();
            fx = 0;
        }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 本地单测推进按压动画。
        method testScale(boolean pressed, integer ticks) -> real {
            while (ticks > 0) { fx.testStep(true,pressed); ticks -= 1; }
            return fx.scale;
        }
        // 本地单测读取三段实际合宽。
        method testWidth() -> real {
            return DzFrameGetWidth(left.ui) + DzFrameGetWidth(middle.ui) + DzFrameGetWidth(right.ui);
        }
#endif
        // 本地释放反馈与视觉子帧。
        method onDestroy() {
            if (fx != 0) { fx.destroy(); fx = 0; }
            label.destroy(); label = 0;
            if (stripes != 0) { stripes.destroy(); stripes = 0; }
            right.destroy(); right = 0;
            left.destroy(); left = 0;
            middle.destroy(); middle = 0;
            prefix = null;
        }
    }

    public struct uidialog {
        private dialogData dd; // 绑定的同步数据
        private integer sessionToken; // 建窗时的会话快照
        private frameNineSlice shell; // 九宫格外壳
        private uiBtn uiBlocker; // 背景拖拽命中层
        private uiText uiTitle; // 标题文本
        private uiImage leftWing; // 左侧标题装饰
        private uiImage rightWing; // 右侧标题装饰
        private uiImage rule; // 列表上分割线
        private uiImage pageRule; // 翻页分割线
        private uiText pageText; // 页码文字
        private uiBtn itemButton[UIDIALOG_PAGE_ITEM_MAX]; // 固定选项命中层
        private dialogFace itemFace[UIDIALOG_PAGE_ITEM_MAX]; // 对应槽位的视觉层
        private uiBtn pagePrevButton; // 上一页命中层
        private uiBtn pageNextButton; // 下一页命中层
        private dialogFace prevFace; // 上一页视觉层
        private dialogFace nextFace; // 下一页视觉层

        private static thistype active[]; // 本地活跃视图表
        private static integer size = 0; // 活跃视图数
        private static uianim measureTimer; // 同步创建、本地注册的测量计时器
        private static integer pendingMeasures = 0; // 待测视图数，重复排版只计一次
        private integer listIndex; // 活跃表下标，零表示未挂入
        private boolean moved; // 是否已手动拖动
        private real lastX; // 上次定位中心横坐标
        private real lastY; // 上次定位中心纵坐标
        private real lastHeight; // 上次布局高度
        private real contentWidth; // 扣除侧距后的宽度
        private integer lines; // 标题占用行数
        private integer measureTicks; // 测量前剩余节拍
        private boolean disposing; // 关闭中的重入保护
        private integer enteredPos; // 当前悬停的全局序号
        private integer enteredFrame; // 待补发离开的命中帧

        STRUCT_SHARED_METHODS(uidialog)

        // 本地查询是否正在关闭。
        method isClosing() -> boolean { return disposing; }

        // 本地借用当前页按钮帧；不跨关闭、翻页或销毁保存。
        method getItemFrame(integer pos) -> integer {
            integer slot;
            if (!this.isExist() || !dd.isExist() || pos < 1 || pos > dd.count) { return 0; }
            slot = pos-(getCurrentPage()-1)*UIDIALOG_PAGE_ITEM_MAX;
            if (slot < 1 || slot > UIDIALOG_PAGE_ITEM_MAX || itemButton[slot] == 0) { return 0; }
            return itemButton[slot].ui;
        }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 本地单测借用翻页命中帧。
        method testPagerFrame(boolean next) -> integer {
            if (next) { return pageNextButton.ui; }
            return pagePrevButton.ui;
        }
        // 本地单测读取拖拽命中帧。
        method testDragHit() -> integer { return uiBlocker.ui; }
        // 本地单测读取中心横坐标。
        method testX() -> real { return uiBlocker.getDragX(); }
        // 本地单测读取上边缘位置。
        method testTop() -> real { return uiBlocker.getDragY() + shell.height * 0.5; }
        // 本地单测读取逻辑宽度。
        method testWidth() -> real { return shell.width; }
        // 本地单测读取窗口高度。
        method testHeight() -> real { return shell.height; }
        // 本地单测检查双翼显隐。
        method testWings() -> boolean { return DzFrameIsVisible(leftWing.ui) && DzFrameIsVisible(rightWing.ui); }
        // 本地单测检查分割线显隐。
        method testRule() -> boolean { return DzFrameIsVisible(rule.ui); }
        // 本地单测推进选项或翻页键动画。
        method testScale(boolean tab, boolean down, integer ticks) -> real {
            if (tab) { return nextFace.testScale(down,ticks); }
            return itemFace[1].testScale(down,ticks);
        }
        // 本地单测读取首行皮肤宽度。
        method testFaceWidth() -> real { return itemFace[1].testWidth(); }
        // 本地单测读取下一页皮肤宽度。
        method testTabWidth() -> real { return nextFace.testWidth(); }
        // 本地单测检查测量任务注册状态。
        static method testMeasuring() -> boolean { return measureTimer.trID != 0; }
        // 本地单测读取活跃窗口数。
        static method testActive() -> integer { return size; }
        // 本地单测触发窗口重排。
        static method testResize() { thistype.windowResized(); }
#endif
        // 本地清理悬停并向原命中帧补发离开。
        private method clearHover() {
            integer frame = enteredFrame;
            integer pos = enteredPos;
            enteredPos = 0; enteredFrame = 0;
            if (frame != 0 && dd.isExist() && dd.trLeaveTrigger != null) {
                currentDataAsync = dd; currentPosAsync = pos; currentFrameAsync = frame;
                TriggerEvaluate(dd.trLeaveTrigger);
                currentFrameAsync = 0;
            }
        }

        // 本地计算总页数，空列表保留一页。
        private method getPageCount() -> integer {
            if (dd.count <= 0) { return 1; }
            return (dd.count + UIDIALOG_PAGE_ITEM_MAX - 1) / UIDIALOG_PAGE_ITEM_MAX;
        }

        // 本地读取并限制页码，不回写。
        private method getCurrentPage() -> integer {
            integer page;
            integer maxPage;
            page = LoadInteger(HASH_DIALOG, dd, UIDIALOG_HASH_KEY_PAGE);
            maxPage = this.getPageCount();

            if (page < 1) { page = 1; }
            if (page > maxPage) { page = maxPage; }
            return page;
        }

        // 本地保存限定范围后的页码。
        private method setCurrentPage(integer page) {
            integer maxPage;
            maxPage = this.getPageCount();
            if (page < 1) { page = 1; }
            if (page > maxPage) { page = maxPage; }
            SaveInteger(HASH_DIALOG, dd, UIDIALOG_HASH_KEY_PAGE, page);
        }

        // 本地将当前页槽位映射为全局序号。
        private method getGlobalPosBySlot(integer slot) -> integer {
            integer page;
            page = this.getCurrentPage();
            return (page - 1) * UIDIALOG_PAGE_ITEM_MAX + slot;
        }


        // 本地循环翻页并刷新内容。
        private method pageTurn(integer delta) {
            integer page;
            integer maxPage;
            maxPage = this.getPageCount();
            if (maxPage <= 1) { return; }

            page = this.getCurrentPage();
            page += delta;
            if (page < 1) {
                page = maxPage;
            }
            if (page > maxPage) {
                page = 1;
            }

            this.setCurrentPage(page);
            this.refresh();
        }

        // 本地应用锚点，拖动后保持窗口顶部。
        private method place(boolean reset) {
            real halfW = shell.width * GetResizeRate() * 0.5;
            real halfH = shell.height * 0.5;
            real minX = RMinBJ(0.04,halfW) - halfW;
            real minY = RMinBJ(0.04,halfH) - halfH;
            real x = uiBlocker.getDragX();
            real y = uiBlocker.getDragY();
            if (reset || lastHeight == 0) {
                moved = false;
                uiBlocker.stopDrag();
            } else if (x != lastX || y != lastY) {
                moved = true;
            }
            if (moved) {
                y += lastHeight * 0.5 - halfH;
            } else if (dd.useAbsPoint) {
                x = dd.absX + (1 - ModuloInteger(dd.absAnchor,3)) * halfW;
                y = dd.absY + (dd.absAnchor / 3 - 1) * halfH;
            } else {
                x = 0.4;
                y = 0.3 + UIDIALOG_CENTER_OFFSET_Y;
            }
            uiBlocker.enableDragAt(shell.root.ui,x,y,minX,0.8 - minX,minY,0.6 - minY);
            lastX = uiBlocker.getDragX();
            lastY = uiBlocker.getDragY();
            lastHeight = shell.height;
        }

        // 本地取消拖动并恢复业务定位。
        method resetPosition() {
            if (this.isExist() && !disposing) { this.place(true); }
        }

        // 本地按预留行数排版并安排延后测量。
        private method layoutTitle() {
            integer i = 0;
            integer length = StringLength(dd.title);
            lines = 1;
            while (i < length) {
                if (SubString(dd.title,i,i+2) == "|n") {
                    lines += 1;
                    i += 1;
                } else if (SubString(dd.title,i,i+1) == "\n") {
                    lines += 1;
                }
                i += 1;
            }
            // 明确分段的标题保留自然宽度，避免最后一字单独折行。
            // 只有业务额外预留了行数时，才用内容宽度自动折行（如装备合成）。
            if (lines < dd.titleLines) { uiTitle.exReSize(contentWidth,0); }
            else { uiTitle.exReSize(0,0); }
            lines = IMaxBJ(lines,dd.titleLines);
            uiTitle.clearPoint().setPoint(ANCHOR_CENTER,shell.root.ui,ANCHOR_TOP,0,-24 * PX - lines * TITLE_LINE * 0.5);
            FrameFont(uiTitle,32 * PX);
            uiTitle.setText(dd.title);
            leftWing.show(false);
            rightWing.show(false);
            if (measureTicks == 0) {
                pendingMeasures += 1;
                measureTimer.reg();
            }
            measureTicks = 2;
        }

        // 本地重算拖动边界、标题和可见按钮。
        private static method windowResized() {
            integer i, slot;
            thistype view;
            for (1 <= i <= size) {
                view = active[i];
                view.place(false);
                view.layoutTitle();
                for (1 <= slot <= UIDIALOG_PAGE_ITEM_MAX) {
                    view.itemFace[slot].resizeVisible(view.itemButton[slot]);
                }
                view.prevFace.resizeVisible(view.pagePrevButton);
                view.nextFace.resizeVisible(view.pageNextButton);
            }
        }

        // 本地测量标题，更新双翼与字号，任务清空后停表。
        private static method update() {
            integer i;
            thistype view;
            real width, height, available;
            boolean wings;
            for (1 <= i <= size) {
                view = active[i];
                if (view.measureTicks > 0) {
                    view.measureTicks -= 1;
                    if (view.measureTicks == 0) {
                        pendingMeasures -= 1;
                        width = DzFrameGetRealWidth(view.uiTitle.ui);
                        height = DzFrameGetRealHeight(view.uiTitle.ui);
                        available = view.contentWidth * GetResizeRate();
                        wings = view.lines == 1 && width > 0 && view.dd.title != "" && width + 168 * PX * GetResizeRate() <= available;
                        view.leftWing.show(wings);
                        view.rightWing.show(wings);
                        // 1.27 缩放自动高度文本会偏移基线，溢出时只调整字号。
                        if (width > 0 && height > 0 && (width > available || height > view.lines * TITLE_LINE)) {
                            FrameFont(view.uiTitle,32 * PX * RMinBJ(available / width,view.lines * TITLE_LINE / height));
                        }
                    }
                }
            }
            if (pendingMeasures == 0) { measureTimer.unreg(); }
        }

        // 同步创建共享计时器并注册本地窗口变化事件。
        static method onInit() {
            measureTimer = uianim.create(function thistype.update);
            hardware.regResizeEvent(function thistype.windowResized);
        }

        // 本地补发离开并当帧重排所有可见项。
        method refresh() {
            integer i;
            integer pos;
            integer visibleCount;
            integer currentPage;
            integer maxPage;
            real dialogWidth;
            real side = 34 * PX;
            real y;
            real tabWidth;
            real dx;
            real bottom;
            integer root;
            if (!this.isExist() || disposing || !dd.isExist() || GetLocalPlayer() != dd.owner) { return; }
            this.clearHover();
            if (!this.isExist() || disposing) { return; }

            root = shell.root.ui;
            maxPage = this.getPageCount();
            currentPage = LoadInteger(HASH_DIALOG, dd, UIDIALOG_HASH_KEY_PAGE);
            if (currentPage < 1 || currentPage > maxPage) {
                currentPage = IMaxBJ(1,IMinBJ(currentPage,maxPage));
                SaveInteger(HASH_DIALOG, dd, UIDIALOG_HASH_KEY_PAGE, currentPage);
            }
            visibleCount = IMinBJ(UIDIALOG_PAGE_ITEM_MAX,IMaxBJ(0,dd.count - (currentPage - 1) * UIDIALOG_PAGE_ITEM_MAX));
            dialogWidth = dd.width;
            if (dialogWidth <= 0) { dialogWidth = UIDIALOG_WIDTH; }
            dialogWidth = RMaxBJ(dialogWidth,216 * PX);
            if (dialogWidth <= 0.21) { side = 24 * PX; }
            contentWidth = dialogWidth - 2 * side;

            this.layoutTitle();
            y = 24 * PX + lines * TITLE_LINE;
            rule.show(visibleCount > 0);
            if (visibleCount > 0) {
                y += 16 * PX;
                rule.exReSize(contentWidth,RULE_HEIGHT).exRePoint(ANCHOR_TOP,root,ANCHOR_TOP,0,-y);
                y += RULE_HEIGHT + 18 * PX;
            }
            bottom = y + 26 * PX;
            if (visibleCount > 0) { bottom += visibleCount * ROW_HEIGHT + (visibleCount - 1) * ROW_GAP; }
            if (maxPage > 1) { bottom += 14 * PX + TAB_HEIGHT; }
            shell.setSize(dialogWidth,bottom);
            this.place(false);
            for (1 <= i <= UIDIALOG_PAGE_ITEM_MAX) {
                if (i <= visibleCount) {
                    if (i > 1) { y += ROW_GAP; }
                    pos = this.getGlobalPosBySlot(i);
                    currentContent = "";
                    if (dd.trContentTrigger != null) {
                        currentDataAsync = dd;
                        currentPosAsync = pos;
                        TriggerEvaluate(dd.trContentTrigger);
                        if (!this.isExist() || disposing) { return; }
                    }
                    itemFace[i].layout(itemButton[i],shell,0,y,contentWidth,currentContent);
                    y += ROW_HEIGHT;
                } else {
                    itemFace[i].hide(itemButton[i]);
                }
            }
            pageRule.show(maxPage > 1);
            pageText.show(maxPage > 1);
            if (maxPage > 1) {
                pageRule.exReSize(contentWidth,PX).exRePoint(ANCHOR_TOP,root,ANCHOR_TOP,0,-y - 7 * PX);
                y += 14 * PX;
                tabWidth = (contentWidth - 70 * PX) * 0.5;
                dx = (contentWidth - tabWidth) * 0.5;
                prevFace.layout(pagePrevButton,shell,-dx,y,tabWidth,"‹ 上一页");
                nextFace.layout(pageNextButton,shell,dx,y,tabWidth,"下一页 ›");
                pageText.exRePoint(ANCHOR_CENTER,root,ANCHOR_TOP,0,-y - TAB_HEIGHT * 0.5)
                    .setText("|cff85e4bf" + I2S(currentPage) + " / " + I2S(maxPage) + "|r");
            } else {
                prevFace.hide(pagePrevButton);
                nextFace.hide(pageNextButton);
            }
        }

        // 仅在所属玩家本地创建并立即显示视图。
        static method create(player p, dialogData data) -> thistype {
            thistype this;
            uiEvent build = uiEvent.uidialog.buildFrames;
            if (GetLocalPlayer() != p || !data.isExist()) { return 0; }
            this = allocate();
            if (!this.isExist()) { return 0; }

            dd = data;
            sessionToken = data.getSessionToken();
            disposing = false;
            enteredPos = 0;
            enteredFrame = 0;
            listIndex = 0;
            moved = false;
            lastX = 0;
            lastY = 0;
            lastHeight = 0;
            contentWidth = 0;
            lines = 1;
            measureTicks = 0;
            // 同帧借用预注册的函数接口，隔离连续开关多窗时的 JASS 指令预算。
            build.evaluate(this);
            this.refresh();
            return this;
        }

        // 本地建立子帧、绑定交互并加入活跃表。
        private static method buildFrames(integer id) {
            thistype this = id;
            integer i;
            integer root;
            shell = frameNineSlice.create(DzGetGameUI(),FramePrefix("shell"),0.012,true,UIDIALOG_WIDTH,0.05);
            root = shell.root.ui;
            frameCoordinates.calibrate(root);
            uiBlocker = uiBtn.createBlank(root).setAllPoint(root);
            uiTitle = uiText.create(root).setAlign(4);
            leftWing = uiImage.create(root).setTexture(FrameTexture("title-left")).exReSize(72 * PX,18 * PX)
                .exRePoint(ANCHOR_RIGHT,uiTitle.ui,ANCHOR_LEFT,-12 * PX,0);
            rightWing = uiImage.create(root).setTexture(FrameTexture("title-right")).exReSize(72 * PX,18 * PX)
                .exRePoint(ANCHOR_LEFT,uiTitle.ui,ANCHOR_RIGHT,12 * PX,0);
            rule = uiImage.create(root).setTexture(FrameTexture("rule"));
            pageRule = uiImage.create(root).setTexture(FrameTexture("rule")).setAlpha(96);
            pageText = uiText.create(root).setAlign(4);
            FrameFont(pageText,15 * PX);
            DzFrameSetIgnoreTrackEvents(uiTitle.ui,true);
            DzFrameSetIgnoreTrackEvents(leftWing.ui,true);
            DzFrameSetIgnoreTrackEvents(rightWing.ui,true);
            DzFrameSetIgnoreTrackEvents(rule.ui,true);
            DzFrameSetIgnoreTrackEvents(pageRule.ui,true);
            DzFrameSetIgnoreTrackEvents(pageText.ui,true);

            for (1 <= i <= UIDIALOG_PAGE_ITEM_MAX) {
                itemButton[i] = uiBtn.createBlank(root);
                itemFace[i] = dialogFace.create(itemButton[i].ui,false);
                uiHashTable(itemButton[i].ui).eventdata.bind(this);
                uiHashTable(itemButton[i].ui).eventdata.bind2(i);
                // 本地进入，保存原槽位对应的序号和命中帧。
                itemButton[i].spEnter(function(integer frame) {
                    thistype this = uiHashTable(frame).eventdata.get();
                    integer slot = uiHashTable(frame).eventdata.get2();
                    integer pos;
                    dialogData data;

                    if (!this.isExist() || this.disposing) { return; }
                    data = this.dd;
                    if (!data.isExist()) { return; }

                    pos = this.getGlobalPosBySlot(slot);
                    if (pos < 1 || pos > data.count) { return; }

                    this.enteredPos = pos;
                    this.enteredFrame = frame;

                    if (data.trEnterTrigger != null) {
                        currentDataAsync = data;
                        currentPosAsync = pos;
                        currentFrameAsync = frame;
                        TriggerEvaluate(data.trEnterTrigger);
                        currentFrameAsync = 0;
                    }
                })
                .spLeave(function(integer frame) {
                    // 本地离开，交还悬停所有权。
                    thistype this = uiHashTable(frame).eventdata.get();
                    integer slot = uiHashTable(frame).eventdata.get2();
                    integer pos;
                    dialogData data;

                    if (!this.isExist() || this.disposing) { return; }
                    data = this.dd;
                    if (!data.isExist()) { return; }

                    pos = this.getGlobalPosBySlot(slot);
                    if (pos < 1 || pos > data.count) { return; }

                    if (this.enteredFrame == frame) {
                        this.enteredPos = 0; this.enteredFrame = 0;
                    }

                    if (data.trLeaveTrigger != null) {
                        currentDataAsync = data;
                        currentPosAsync = pos;
                        currentFrameAsync = frame;
                        TriggerEvaluate(data.trLeaveTrigger);
                        currentFrameAsync = 0;
                    }
                })
                .spClick(function(integer frame) {
                    // 本地点击仅播放音效并发送同步请求。
                    thistype this = uiHashTable(frame).eventdata.get();
                    integer slot = uiHashTable(frame).eventdata.get2();
                    integer pos;
                    dialogData data;

                    if (!this.isExist() || this.disposing) { return; }
                    data = this.dd;
                    if (!data.isExist()) { return; }

                    pos = this.getGlobalPosBySlot(slot);
                    if (pos < 1 || pos > data.count) { return; }

                    music[MUSIC_INDEX_BTN_CLICK].play();
                    syncBus.DzSyncDataEx(UIDIALOG_SYNC_TAG, "C," + I2S(data) + "," + I2S(this.sessionToken) + "," + I2S(pos));
                });
            }
            pagePrevButton = uiBtn.createBlank(root);
            prevFace = dialogFace.create(pagePrevButton.ui,true);
            uiHashTable(pagePrevButton.ui).eventdata.bind(this);
            // 本地播放翻页音效并切换页面。
            pagePrevButton.spClick(function(integer frame) {
                thistype this = uiHashTable(frame).eventdata.get();
                if (!this.isExist() || this.disposing) { return; }
                music[MUSIC_INDEX_BTN_CLICK].play();
                this.pageTurn(-1);
            });
            pageNextButton = uiBtn.createBlank(root);
            nextFace = dialogFace.create(pageNextButton.ui,true);
            uiHashTable(pageNextButton.ui).eventdata.bind(this);
            // 本地播放翻页音效并切换页面。
            pageNextButton.spClick(function(integer frame) {
                thistype this = uiHashTable(frame).eventdata.get();
                if (!this.isExist() || this.disposing) { return; }
                music[MUSIC_INDEX_BTN_CLICK].play();
                this.pageTurn(1);
            });

            size += 1;
            listIndex = size;
            active[size] = this;
        }

        // 本地摘除监听并从子帧到外壳依次回收。
        method onDestroy() {
            integer i;
            if (!this.isExist() || disposing) { return; }
            disposing = true;
            if (listIndex > 0) {
                active[listIndex] = active[size];
                active[listIndex].listIndex = listIndex;
                active[size] = 0;
                size -= 1;
                listIndex = 0;
            }
            if (measureTicks > 0) {
                measureTicks = 0;
                pendingMeasures -= 1;
            }
            if (pendingMeasures == 0 || size == 0) { measureTimer.unreg(); }
            uiBlocker.disableDrag();
            nextFace.unbind();
            prevFace.unbind();
            for (1 <= i <= UIDIALOG_PAGE_ITEM_MAX) { itemFace[i].unbind(); }
            // leave 回调仍借用原视图。此时嵌套 show/hide 不重开也不重复回收。
            this.clearHover();
            if (dd.isExist() && dd.uiDialog == this) { dd.uiDialog = 0; }

            nextFace.destroy(); nextFace = 0;
            pageNextButton.destroy(); pageNextButton = 0;
            prevFace.destroy(); prevFace = 0;
            pagePrevButton.destroy(); pagePrevButton = 0;
            for (i = UIDIALOG_PAGE_ITEM_MAX; i >= 1; i -= 1) {
                itemFace[i].destroy();
                itemButton[i].destroy();
                itemFace[i] = 0;
                itemButton[i] = 0;
            }
            pageText.destroy(); pageText = 0;
            pageRule.destroy(); pageRule = 0;
            rule.destroy(); rule = 0;
            rightWing.destroy(); rightWing = 0;
            leftWing.destroy(); leftWing = 0;
            uiTitle.destroy(); uiTitle = 0;
            uiBlocker.destroy(); uiBlocker = 0;
            shell.destroy(); shell = 0;
            dd = 0;
            sessionToken = 0;
        }
    }

    public struct dialogData {
        private integer sessionToken; // 当前生命周期标识
        integer count; // 选项总数
        string title; // 标题内容
        integer titleLines; // 最小标题行数
        player owner; // 所属玩家
        real width; // 窗口逻辑宽度
        boolean useAbsPoint; // 是否使用绝对定位
        integer absAnchor; // 绝对定位锚点
        real absX; // 锚点横坐标
        real absY; // 锚点纵坐标

        // 内容及悬停为本地 UI 回调；点击经过同步接收，涉及随机业务仍须延迟执行。
        trigger trContentTrigger; // 本地生成选项文案
        trigger trEnterTrigger; // 本地进入回调
        trigger trLeaveTrigger; // 本地离开回调
        trigger trClickTrigger; // 同步点击回调
        boolean autoHideOnClick; // 同步点击后自动关闭

        uidialog uiDialog; // 仅所属玩家持有的视图

        STRUCT_SHARED_METHODS(dialogData)

        // 同步分配数据并开启新会话。
        static method create(player p, integer c) -> thistype {
            thistype this = allocate();
            if (this <= 0) { return 0; }

            dialogGeneration[this] += 1;
            if (dialogGeneration[this] <= 0) { dialogGeneration[this] = 1; }
            this.sessionToken = dialogGeneration[this];
            this.count = c;
            if (this.count < 0) { this.count = 0; }

            this.title = "";
            this.titleLines = 1;
            this.owner = p;
            this.width = UIDIALOG_WIDTH;
            this.useAbsPoint = false;
            this.absAnchor = ANCHOR_CENTER;
            this.absX = 0.0;
            this.absY = UIDIALOG_CENTER_OFFSET_Y;
            this.trContentTrigger = null;
            this.trEnterTrigger = null;
            this.trLeaveTrigger = null;
            this.trClickTrigger = null;
            this.autoHideOnClick = true;
            this.uiDialog = 0;

            SaveInteger(HASH_DIALOG, this, UIDIALOG_HASH_KEY_PAGE, 1);
            return this;
        }

        // 同步或本地只读当前会话标识，防止旧点击命中复用编号。
        public method getSessionToken() -> integer {
            if (!this.isExist()) { return 0; }
            return sessionToken;
        }

        // 同步注册或替换本地内容回调。
        method trContent(code func) {
            if (!this.isExist()) { return; }
            if (trContentTrigger != null) { DestroyTrigger(trContentTrigger); trContentTrigger = null; }
            if (func != null) {
                trContentTrigger = CreateTrigger();
                TriggerAddCondition(trContentTrigger, Condition(func));
            }
        }

        // 设置布局宽度，下次本地刷新生效。
        method setWidth(real w) {
            if (!this.isExist()) { return; }
            if (w > 0.0) {
                width = w;
            } else {
                width = UIDIALOG_WIDTH;
            }
        }

        // 设置标题预留行数，下次本地刷新生效。
        method setTitleLines(integer lines) {
            if (!this.isExist()) { return; }
            if (lines < 1) {
                titleLines = 1;
            } else {
                titleLines = lines;
            }
        }

        // 设置绝对锚点，立即重置所属玩家的本地拖动。
        method setAbsPoint(integer anchor, real x, real y) {
            if (!this.isExist()) { return; }
            useAbsPoint = true;
            absAnchor = anchor;
            absX = x;
            absY = y;
            if (GetLocalPlayer() == owner && uiDialog.isExist()) { uiDialog.resetPosition(); }
        }

        // 恢复居中并重置所属玩家的本地拖动。
        method clearAbsPoint() {
            if (!this.isExist()) { return; }
            useAbsPoint = false;
            absAnchor = ANCHOR_CENTER;
            absX = 0.0;
            absY = UIDIALOG_CENTER_OFFSET_Y;
            if (GetLocalPlayer() == owner && uiDialog.isExist()) { uiDialog.resetPosition(); }
        }

        // 同步注册或替换本地进入回调。
        method onEnter(code func) {
            if (!this.isExist()) { return; }
            if (trEnterTrigger != null) { DestroyTrigger(trEnterTrigger); trEnterTrigger = null; }
            if (func != null) {
                trEnterTrigger = CreateTrigger();
                TriggerAddCondition(trEnterTrigger, Condition(func));
            }
        }

        // 同步注册或替换本地离开回调。
        method onLeave(code func) {
            if (!this.isExist()) { return; }
            if (trLeaveTrigger != null) { DestroyTrigger(trLeaveTrigger); trLeaveTrigger = null; }
            if (func != null) {
                trLeaveTrigger = CreateTrigger();
                TriggerAddCondition(trLeaveTrigger, Condition(func));
            }
        }

        // 同步注册或替换同步点击回调。
        method onClick(code func) {
            if (!this.isExist()) { return; }
            if (trClickTrigger != null) { DestroyTrigger(trClickTrigger); trClickTrigger = null; }
            if (func != null) {
                trClickTrigger = CreateTrigger();
                TriggerAddCondition(trClickTrigger, Condition(func));
            }
        }

        // 同步设置点击后是否自动隐藏。
        method setAutoHideOnClick(boolean hideFlag) {
            if (!this.isExist()) { return; }
            autoHideOnClick = hideFlag;
        }

        // 仅在所属玩家本地建窗或刷新。
        method show() {
            if (!this.isExist()) { return; }
            if (GetLocalPlayer() != owner) { return; }

            if (uiDialog.isExist()) {
                uiDialog.refresh();
            } else {
                uiDialog = uidialog.create(owner, this);
            }
        }

        // 仅在所属玩家本地关闭视图，保留数据。
        method hide() {
            if (!this.isExist()) { return; }
            if (GetLocalPlayer() != owner) { return; }

            if (uiDialog.isExist() && !uiDialog.isClosing()) {
                uiDialog.destroy();
            }
        }

        // 仅在所属玩家本地刷新已有视图。
        method refresh() {
            if (!this.isExist()) { return; }
            if (GetLocalPlayer() != owner) { return; }

            if (uiDialog.isExist()) {
                uiDialog.refresh();
            }
        }

        // 同步销毁回调和数据，所属玩家先关闭本地视图。
        method onDestroy() {
            if (!this.isExist()) { return; }

            if (GetLocalPlayer() == owner && uiDialog.isExist() && !uiDialog.isClosing()) {
                uiDialog.destroy();
            }

            if (trContentTrigger != null) { DestroyTrigger(trContentTrigger); trContentTrigger = null; }
            if (trEnterTrigger != null) { DestroyTrigger(trEnterTrigger); trEnterTrigger = null; }
            if (trLeaveTrigger != null) { DestroyTrigger(trLeaveTrigger); trLeaveTrigger = null; }
            if (trClickTrigger != null) { DestroyTrigger(trClickTrigger); trClickTrigger = null; }

            FlushChildHashtable(HASH_DIALOG, this);

            sessionToken = 0;
            count = 0;
            title = null;
            owner = null;
            width = 0.0;
            useAbsPoint = false;
            absAnchor = 0;
            absX = 0.0;
            absY = 0.0;
            autoHideOnClick = true;
        }
    }

    // 同步注册点击通道。
    function onInit() {
        // 同步校验玩家、会话及序号，派发点击后再次核对会话。
        syncBus.onDataSync(UIDIALOG_SYNC_TAG, function () -> boolean {
            string payload;
            player p;
            integer splitPos;
            integer tokenEnd;
            integer token;
            dialogData data;
            integer pos;

            payload = syncBus.getPayload();
            p = syncBus.getPlayer();

            if (StringLength(payload) >= 6 && SubString(payload, 0, 2) == "C,") {
                splitPos = UIDialogFindComma(payload, 2);
                tokenEnd = UIDialogFindComma(payload, splitPos + 1);
                if (splitPos > 2 && tokenEnd > splitPos + 1) {
                    data = S2I(SubString(payload, 2, splitPos));
                    token = S2I(SubString(payload, splitPos + 1, tokenEnd));
                    pos = S2I(SubString(payload, tokenEnd + 1, StringLength(payload)));

                    if (token > 0 && payload == "C," + I2S(data) + "," + I2S(token) + "," + I2S(pos)
                        && data.isExist() && data.getSessionToken() == token && data.owner == p && pos >= 1 && pos <= data.count) {
                        if (data.trClickTrigger != null) {
                            currentData = data;
                            currentPos = pos;
                            TriggerEvaluate(data.trClickTrigger);
                            currentData = 0;
                            currentPos = 0;
                        }

                        // 点击回调可能销毁甚至重新分配同一编号。
                        if (data.isExist() && data.getSessionToken() == token && data.autoHideOnClick) {
                            data.hide();
                        }
                    }
                }
            }

            payload = null;
            p = null;
            data = 0;
            return true;
        });
    }
}

#undef UIDIALOG_PAGE_ITEM_MAX
#undef UIDIALOG_SYNC_TAG

#undef UIDIALOG_WIDTH
#undef UIDIALOG_CENTER_OFFSET_Y
#undef UIDIALOG_HASH_KEY_PAGE

//! endzinc

#endif
