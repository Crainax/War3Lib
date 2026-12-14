#ifndef GridSelectorIncluded
#define GridSelectorIncluded
#include "Crainax/config/SharedMethod.h"
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/data/audio/MusicConstant.j"
//# dependency:map/fonts/YaHeiBold.ttf

//! zinc
// 纯本地视图。仅 selectData 的 owner 建帧，视图借用数据，数据销毁时一并释放视图。
// 虚拟池按条目数和可见行数取小值，默认最多 5 行 × 6 列，共 30 槽，滚动只换映射。
// 悬停和附属面板仅更新本地 UI。选择、关闭、三个动作和创建失败沿用 Select 的 D/C/F/G/H/Z 协议。
// 与 LuaLib selector/grid/config.lua 同一套逻辑尺寸，横向缩放只交给 UIExtendResize。
library GridSelector requires Selector, AdaptiveFrame, FrameInset, FrameScrollbar, FrameCoordinates, UISliceButton, Icon, UIButtonPressFx, UISmoothAnim, UIAnimTimer, TooltipHub, SyncBus, Music, UIExtendResize, UIExtendEvent, UIHashTable, Hardware {
    private constant integer GRID_ITEMS_PER_ROW = 6;   // 每行最多显示的选项数
    private constant real GRID_MAX_VISIBLE_ROWS = 3.5; // 视口行数上限，末行露出半个图标
    private constant integer GRID_MIN_COMPACT_COLS = 3; // 紧凑窗口的最小列宽按此列数计算
    private constant real GRID_CELL = 0.052;           // 相邻图标的水平中心距
    private constant real GRID_ICON = 0.036;           // 图标边长
    private constant real GRID_PITCH = 0.058;          // 行距及滚轮单步距离
    private constant real GRID_ROW_GAP = 0.008;        // 完整末行扣除的行间空隙
    private constant real GRID_GUTTER = 0.016;         // 滚动条预留宽度
    private constant real GRID_BUTTON = 0.065;         // 底栏按钮宽度
    private constant real GRID_BUTTON_GAP = 0.008;     // 底栏按钮间距
    private constant real GRID_INSET_PAD = 0.011;      // 内凹框内边距
    private constant real GRID_TOP = 0.044;            // 标题区预留高度
    private constant real GRID_SIDE = 0.014;           // 窗口单侧边距
    private constant real GRID_ITEM_NAME_SIZE = 0.0062; // 选项名称字号
    private constant real GRID_STRIP = 0.0015;         // 单条渐变遮罩高度
    private constant integer GRID_STRIPS = 4;          // 视口底部遮罩条数

    // 每个节点持有一套固定命中帧和视觉帧，index 为 0 时不占用流光动画。
    private struct gridSlot {
        icon art;           // 带固定命中区的图标
        uiText label;       // 图标下方的名称
        integer index;      // 当前数据序号，0 表示闲置
        thistype next;      // 池中下一槽
        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        static integer live = 0; // 单测统计本地存活槽数
        #endif

        // 绑定的是槽本身，事件发生时再读取当前序号。
        static method create(integer parent, integer view) -> thistype {
            thistype this = allocate();
            uiBtn hit;
            if (this == 0) {return 0;}
            #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            live += 1;
            #endif
            next = 0; index = 0;
            art = 0; label = 0;
            art = icon.create(parent);
            if (art == 0) {this.destroy(); return 0;}
            art.enableResize().setSize(GRID_ICON, GRID_ICON).enablePressFx().show(false);
            hit = art.getClickBtn();
            uiHashTable(hit.ui).eventdata.bind(view);
            uiHashTable(hit.ui).eventdata.bind2(this);
            hit.spEnter(uiEvent.GridItemEnter).spLeave(uiEvent.GridItemLeave).spClick(uiEvent.GridItemClick);
            label = uiText.create(parent).setAlign(4).setPoint(ANCHOR_TOP, hit.ui, ANCHOR_BOTTOM, 0, -0.002).show(false);
            DzFrameSetFont(label.ui, "fonts\\YaHeiBold.ttf", GRID_ITEM_NAME_SIZE, 0);
            DzFrameSetIgnoreTrackEvents(label.ui, true);
            return this;
        }

        // 回收不可见项，保留可复用的帧。
        method hide() {
            if (index == 0) {return;}
            index = 0;
            tipUI.hideByOwner(art.clickBtn.ui);
            art.unGrow().show(false);
            label.show(false);
        }

        // 创建中途失败也会回滚，只清理已取得的帧和本槽持有的提示。
        method onDestroy() {
            #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            live -= 1;
            #endif
            index = 0; next = 0;
            if (art != 0 && art.clickBtn != 0 && art.clickBtn.ui != 0) {tipUI.hideByOwner(art.clickBtn.ui);}
            if (label != 0) {label.destroy(); label = 0;}
            if (art != 0) {art.destroy(); art = 0;}
        }
    }

    // 仅在出现滚动条时创建遮罩，禁用鼠标跟踪，避免遮住末行命中区。
    private struct gridStrip {
        uiImage band;  // 单条半透明底图
        thistype next; // 下一条遮罩

        // 从视口底边向上逐条降低不透明度，新条插入链首。
        static method create(integer parent, integer i, thistype after) -> thistype {
            thistype this = allocate();
            next = after;
            band = uiImage.create(parent).setTexture("UI\\Widgets\\EscMenu\\Human\\editbox-background.blp")
                .setAlpha(64 - i * 12).setPoint(ANCHOR_BOTTOM, parent, ANCHOR_BOTTOM, 0, (i - 1) * GRID_STRIP);
            DzFrameSetPriority(band.ui, 5);
            DzFrameSetIgnoreTrackEvents(band.ui, true);
            return this;
        }

        // 只释放本条底图，整条链由视图遍历回收。
        method onDestroy() {band.destroy(); band = 0; next = 0;}
    }

    public struct gridSelector {
        private static thistype first = 0;           // 本地活动视图链首
        private static uianim ticker;                // 所有网格共用的滚动时钟
        private static uiImage sharedPanelLayer = 0; // 跨轮保留的网格底层，先于独立面板创建
        private thistype prev;            // 上一个活动视图
        private thistype next;            // 下一个活动视图
        private selectData sd;            // 借用的选择数据
        private integer token;            // Select 会话号，0 表示视图已失效
        private adaptiveFrame panel;      // 可拖动的主窗口
        private frameInset inset;         // 内凹框及裁剪视口
        private frameScrollbar bar;       // 垂直滚动条
        private gridStrip strips;         // 底部渐变遮罩链首
        private gridSlot slots;           // 虚拟槽位链首
        private integer slotCount;        // 已分配的槽位数
        private gridSlot entered;         // 待补发离开事件的悬停槽
        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        private real testMouseX;          // 单测指定的停稳鼠标横坐标
        private real testMouseY;          // 单测指定的停稳鼠标纵坐标
        private boolean useTestMouse;     // 仅下一次停稳时使用指定坐标
        #endif
        private integer revision;         // 刷新或销毁时递增，拦截重入后的旧回调
        private real viewWidth;           // 不含滑轨的视口逻辑宽度
        private real viewHeight;          // 视口裁剪高度
        private real maximum;             // 可滚动距离上限
        private real offset;              // 当前滚动偏移
        private real target;              // 滚轮目标偏移
        private real velocity;            // 弹簧当前速度
        private uiSliceButton toggle;     // 附属面板开关及锚点
        private uiSliceButton action1;    // 底栏动作 F
        private uiSliceButton action2;    // 底栏动作 G
        private uiSliceButton action3;    // 底栏动作 H
        private cardPanelEvent openPanel; // 已打开面板的原回调，供替换前关闭

        // 在析构回调中即视为失效，避免销毁帧补发的 spLeave 二次通知。
        method isExist() -> boolean {return this != 0 && token != 0;}

        // 仅供本地锚定或读取，不得销毁借用的帧。
        method getMainFrame() -> integer {
            if (!this.isExist()) {return 0;}
            return panel.getRoot().ui;
        }

        // 附属面板借用固定命中区，不跟随按压缩放。
        method getPanelButtonFrame() -> integer {
            if (!this.isExist() || toggle == 0 || sd.cardPanel == 0) {return 0;}
            return toggle.hit.ui;
        }

        // 按实际锚链读取中心，随拖动与宽屏重排更新，排除右侧滑轨。
        private method inside(real x, real y) -> boolean {
            integer frame = inset.getContentRoot().ui;
            return DzFrameIsVisible(frame)
                && RAbsBJ(x - frameCoordinates.centerCoordinate(frame, true)) <= viewWidth * GetResizeRate() * 0.5
                && RAbsBJ(y - frameCoordinates.centerCoordinate(frame, false)) <= viewHeight * 0.5;
        }

        // 清状态先于外部回调。迟到的旧槽 leave 不影响当前提示。
        private method leave() {
            gridSlot old = entered;
            if (old == 0) {return;}
            entered = 0;
            tipUI.hideByOwner(old.art.clickBtn.ui);
            sd.notifyHoverAsync(old.index, old.art.clickBtn.ui, false);
        }

        // 原生进入与停稳补发共用一次悬停切换，离开回调可能重建视图。
        private method enterSlot(gridSlot slot) {
            integer before = revision;
            if (entered == slot) {return;}
            leave();
            if (revision != before || entered != 0) {return;}
            entered = slot;
            music[MUSIC_INDEX_BTN_OVER_1].play();
            // 固定按钮持有网格锚点，主图只跟随按钮缩放。
            sd.notifyHoverAsync(slot.index, slot.art.clickBtn.ui, true);
        }

        // 回调只操作本地展示或发送带会话号的 Select 消息。
        method itemEvent(gridSlot slot, integer eventId, real x, real y) {
            if (!this.isExist() || slot == 0 || token != sd.getSessionToken()) {return;}
            if (eventId == FRAME_MOUSE_LEAVE) {
                if (entered == slot) {leave();}
                return;
            }
            if (slot.index <= 0 || slot.index > sd.count || !inside(x, y)) {return;}
            if (eventId == FRAME_MOUSE_ENTER) {
                if (offset == target && velocity == 0) {enterSlot(slot);}
            } else if (sd.trClick != null) {
                syncBus.DzSyncDataEx("Select", "D," + I2S(sd) + "," + I2S(token) + "," + I2S(slot.index));
                music[MUSIC_INDEX_BTN_CLICK].play();
            }
        }

        // 截断到实际条目数，滚动时不创建节点。
        private method resizePool(integer wanted) -> boolean {
            gridSlot node;
            while (slotCount > wanted) {
                node = slots; slots = node.next;
                node.destroy();
                slotCount -= 1;
            }
            while (slotCount < wanted) {
                node = gridSlot.create(inset.getContentRoot().ui, this);
                if (node == 0) {return false;}
                node.next = slots; slots = node;
                slotCount += 1;
                if (node.art.mainImage.ui == 0 || node.art.clickBtn.ui == 0 || node.label.ui == 0) {return false;}
            }
            return true;
        }

        // 物理行循环复用。跨行只替换新进入视口的数据，显式 refresh 才使原映射失效。
        private method draw(boolean refresh) {
            integer poolRows = R2I(GRID_MAX_VISIBLE_ROWS) + 2;
            integer firstRow = R2I(offset / GRID_PITCH);
            integer row = firstRow / poolRows * poolRows;
            integer viewport = inset.getContentRoot().ui;
            integer col = 0;
            integer n;
            integer pos;
            real y;
            boolean rowVisible;
            gridSlot node = slots;
            if (row < firstRow) {row += poolRows;}
            while (node != 0) {
                if (col == 0) {
                    n = IMinBJ(GRID_ITEMS_PER_ROW, sd.count - row * GRID_ITEMS_PER_ROW);
                    y = row * GRID_PITCH - offset;
                    rowVisible = y < viewHeight && y + GRID_PITCH - GRID_ROW_GAP > 0;
                }
                if (rowVisible && col < n) {
                    pos = row * GRID_ITEMS_PER_ROW + col + 1;
                    node.art.exRePoint(ANCHOR_TOP, viewport, ANCHOR_TOP,
                        (col + 0.5 - n * 0.5) * GRID_CELL, -y);
                    if (refresh || node.index != pos) {
                        node.index = pos;
                        sd.renderItemAsync(pos, node.art, node.label);
                        node.label.show(sd.trRefName != null);
                        node.art.show(true);
                    }
                } else {node.hide();}
                col += 1;
                if (col == GRID_ITEMS_PER_ROW) {
                    col = 0;
                    row += 1;
                    if (row == firstRow + poolRows) {row = firstRow;}
                }
                node = node.next;
            }
        }

        // 滑块输入直接接管当前位置。
        method dragTo(real value) {
            integer before = revision;
            if (!this.isExist() || offset == value) {return;}
            leave();
            if (revision != before) {return;}
            target = value; offset = value; velocity = 0;
            draw(false);
        }

        // 视口外的滚轮不改变目标。连续滚轮以之前的目标为起点。
        private method wheel(integer delta, real x, real y) -> boolean {
            real destination;
            if (maximum <= 0 || bar.isDragging() || !inside(x, y)) {return false;}
            destination = RLimit(target - I2R(delta) / 120.0 * GRID_PITCH, 0, maximum);
            if (target != destination) {
                target = destination;
                ticker.reg();
            }
            return true;
        }

        // 反推 draw 的行顶与居中列，只读视口几何，槽池只按当前序号匹配。
        private method resumeHover() {
            integer viewport = inset.getContentRoot().ui;
            real vx = frameCoordinates.centerCoordinate(viewport, true);
            real vy = frameCoordinates.centerCoordinate(viewport, false);
            real scale = GetResizeRate();
            real x = hardware.getMouseX();
            real y = hardware.getMouseY();
            real ry;
            real rx;
            real dy;
            integer row;
            integer n;
            integer col;
            integer pos;
            gridSlot node = slots;
            #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            if (useTestMouse) {x = testMouseX; y = testMouseY; useTestMouse = false;}
            #endif
            if (token != sd.getSessionToken() || !DzFrameIsVisible(viewport) || scale <= 0 ||
                RAbsBJ(x - vx) > viewWidth * scale * 0.5 || RAbsBJ(y - vy) > viewHeight * 0.5) {return;}
            ry = vy + viewHeight * 0.5 - y;
            row = R2I((ry + offset) / GRID_PITCH);
            dy = ry - (row * GRID_PITCH - offset);
            if (dy < 0 || dy > GRID_ICON) {return;}
            n = IMinBJ(GRID_ITEMS_PER_ROW, sd.count - row * GRID_ITEMS_PER_ROW);
            if (n <= 0) {return;}
            rx = (x - vx) / scale + n * GRID_CELL * 0.5;
            if (rx < 0) {return;}
            col = R2I(rx / GRID_CELL);
            if (col >= n || RAbsBJ(rx - (col + 0.5) * GRID_CELL) > GRID_ICON * 0.5) {return;}
            pos = row * GRID_ITEMS_PER_ROW + col + 1;
            while (node != 0) {
                if (node.index == pos) {enterSlot(node); return;}
                node = node.next;
            }
        }

        // 异步 20ms 动画时钟，游戏暂停时仍由渲染回调推进。
        private method step() {
            integer before = revision;
            real previous = offset;
            if (bar.isDragging()) {target = offset; velocity = 0; return;}
            if (target == offset && velocity == 0) {return;}
            leave();
            if (revision != before) {return;}
            uiSmooth.dampStep(offset, target, velocity, 0.11, 0.02);
            offset = uiSmooth.dampValue; velocity = uiSmooth.dampVelocity;
            // 大序号处单精度余量可能大于终止阈值，停在相邻浮点数时直接归位。
            if (offset == previous || (RAbsBJ(target - offset) <= 0.000001 && RAbsBJ(velocity) <= 0.00001)) {
                offset = target; velocity = 0;
            }
            bar.changed = 0;
            bar.setValue(offset);
            bar.changed = uiEvent.GridBarChanged;
            draw(false);
            if (offset == target && velocity == 0) {resumeHover();}
        }

        // 自适应重排时收紧窗口边界并保留已拖动的位置。
        private method constrain() {
            real w = panel.getWidth() * GetResizeRate() * 0.5;
            real h = panel.getHeight() * 0.5;
            panel.setDragBounds(w, 0.8 - w, h, 0.6 - h);
        }

        // 按 Lua 布局保留半个图标，完整行末尾扣除行间距。
        private method layout(integer actions) {
            integer rows = (sd.count + GRID_ITEMS_PER_ROW - 1) / GRID_ITEMS_PER_ROW;
            real visible = RMinBJ(I2R(IMaxBJ(1, rows)), GRID_MAX_VISIBLE_ROWS);
            integer full = R2I(visible);
            real inner;
            real width;
            real height;
            integer i;
            gridStrip strip;
            viewWidth = IMinBJ(GRID_ITEMS_PER_ROW, IMaxBJ(GRID_MIN_COMPACT_COLS, sd.count)) * GRID_CELL;
            viewHeight = full * GRID_PITCH;
            if (visible > full) {viewHeight += (visible - full) * GRID_ICON;}
            else {viewHeight -= GRID_ROW_GAP;}
            inner = viewWidth + 2 * GRID_INSET_PAD;
            if (rows > GRID_MAX_VISIBLE_ROWS) {inner += GRID_GUTTER;}
            width = RMaxBJ(inner, actions * GRID_BUTTON + IMaxBJ(0, actions - 1) * GRID_BUTTON_GAP) + 2 * GRID_SIDE;
            height = GRID_TOP + viewHeight + 2 * GRID_INSET_PAD;
            if (actions > 0) {height += 0.051;} else {height += 0.010;}
            panel.setSize(width, height).setTitle(sd.title, 8).setCloseVisible(sd.trClose != null);
            constrain();
            inset.setSize(inner, viewHeight + 2 * GRID_INSET_PAD);
            inset.getContentRoot().exReSize(viewWidth, viewHeight).exRePoint(ANCHOR_TOPLEFT, inset.getRoot().ui, ANCHOR_TOPLEFT, GRID_INSET_PAD, -GRID_INSET_PAD);
            maximum = RMaxBJ(0, rows * GRID_PITCH - GRID_ROW_GAP - viewHeight);
            offset = RMinBJ(offset, maximum); target = offset; velocity = 0;
            bar.changed = 0;
            bar.setLength(viewHeight).setRange(0, maximum).setThumbRatio(viewHeight / (maximum + viewHeight));
            bar.setValue(offset).show(rows > GRID_MAX_VISIBLE_ROWS);
            bar.changed = uiEvent.GridBarChanged;
            if (strips == 0 && rows > GRID_MAX_VISIBLE_ROWS) {
                for (1 <= i <= GRID_STRIPS) {strips = gridStrip.create(inset.getContentRoot().ui, i, strips);}
            }
            strip = strips;
            while (strip != 0) {
                strip.band.exReSize(viewWidth, GRID_STRIP).show(rows > GRID_MAX_VISIBLE_ROWS);
                strip = strip.next;
            }
        }

        // 三切按钮内置 UIButtonPressFx，始终用固定 hit 帧定位。
        private method place(uiSliceButton btn, integer index, boolean visible, string text, integer placed, integer actions) -> uiSliceButton {
            if (!visible) {
                if (btn != 0) {tipUI.hideByOwner(btn.hit.ui); btn.show(false);}
                return btn;
            }
            if (btn == 0) {
                btn = uiSliceButton.create(getMainFrame(), GRID_BUTTON, 0.029, text);
                uiHashTable(btn.hit.ui).eventdata.bind(this);
                uiHashTable(btn.hit.ui).eventdata.bind2(index);
                btn.hit.spClick(uiEvent.GridActionClick);
            }
            btn.setText(text).show(true);
            btn.hit.exRePoint(ANCHOR_BOTTOM, getMainFrame(), ANCHOR_BOTTOM,
                (placed + 0.5 - actions * 0.5) * (GRID_BUTTON + GRID_BUTTON_GAP), 0.014);
            return btn;
        }

        // 共享面板被另一网格接管时，只复位旧按钮。
        private method setOpen(boolean visible) {
            thistype other = first;
            if (visible && sd.claimCardPanel != 0) {
                while (other != 0) {
                    if (other != this && other.openPanel != 0 && other.sd.claimCardPanel == sd.claimCardPanel) {
                        other.openPanel = 0;
                        other.toggle.setText(other.sd.cardPanelText + "<<");
                    }
                    other = other.next;
                }
            }
            if (visible) {openPanel = sd.cardPanel; toggle.setText(sd.cardPanelText + ">>");}
            else {openPanel = 0; toggle.setText(sd.cardPanelText + "<<");}
        }

        // 刷新时业务可能已替换或移除回调，旧面板仍需由原回调关闭。
        private method dismissPanel() {
            cardPanelEvent old = openPanel;
            openPanel = 0;
            if (old != 0) {NotifySelectPanel(old, toggle.hit.ui, false);}
        }

        // 0 是本地面板，其他按钮复用 Selector 的同步接收端。
        method action(integer index) {
            string opcode;
            if (!this.isExist() || token != sd.getSessionToken()) {return;}
            if (index == 0 && sd.cardPanel != 0) {
                setOpen(openPanel == 0);
                music[MUSIC_INDEX_BTN_CLICK].play();
                NotifySelectPanel(sd.cardPanel, getPanelButtonFrame(), openPanel != 0);
                return;
            }
            if (index == 1 && sd.trBtn1 != null) {opcode = "F";}
            else if (index == 2 && sd.trBtn2 != null) {opcode = "G";}
            else if (index == 3 && sd.trBtn3 != null) {opcode = "H";}
            else if (index == 4 && sd.trClose != null) {
                // AdaptiveFrame 会预先隐藏自身，保留原协议由业务决定是否关闭。
                panel.show(true);
                opcode = "C";
            } else {return;}
            syncBus.DzSyncDataEx("Select", opcode + "," + I2S(sd) + "," + I2S(token));
            music[MUSIC_INDEX_BTN_CLICK].play();
        }

        // 倒计时只写标题，不触碰视口、悬停和弹簧状态。
        method refreshTitle() {
            if (this.isExist()) {panel.setTitle(sd.title, 8);}
        }

        // 数据变更由调用方显式刷新，仅重新绑定视口内的数据。
        method refreshContent() {
            integer before;
            integer actions = 0;
            integer placed = 0;
            if (!this.isExist() || token != sd.getSessionToken()) {return;}
            revision += 1; before = revision;
            leave();
            if (revision != before) {return;}
            if (openPanel != 0 && sd.cardPanel != openPanel) {dismissPanel();}
            if (revision != before) {return;}
            if (sd.cardPanel != 0) {actions += 1;}
            if (sd.trBtn1 != null) {actions += 1;}
            if (sd.trBtn2 != null) {actions += 1;}
            if (sd.trBtn3 != null) {actions += 1;}
            layout(actions);
            toggle = place(toggle, 0, sd.cardPanel != 0, sd.cardPanelText, placed, actions);
            sd.localPanelBtnFrame = getPanelButtonFrame();
            if (sd.cardPanel != 0) {setOpen(openPanel != 0); placed += 1;}
            action1 = place(action1, 1, sd.trBtn1 != null, sd.btn1Text, placed, actions);
            if (sd.trBtn1 != null) {placed += 1;}
            action2 = place(action2, 2, sd.trBtn2 != null, sd.btn2Text, placed, actions);
            if (sd.trBtn2 != null) {placed += 1;}
            action3 = place(action3, 3, sd.trBtn3 != null, sd.btn3Text, placed, actions);
            if (!resizePool(IMaxBJ(0, IMinBJ(sd.count, (R2I(GRID_MAX_VISIBLE_ROWS) + 2) * GRID_ITEMS_PER_ROW)))) {
                syncBus.DzSyncDataEx("Select", "Z," + I2S(sd) + "," + I2S(token));
                this.destroy();
                return;
            }
            draw(true);
        }

        // 仅 owner 建立本地视图，返回值不得用于同步业务判断。
        static method create(player p, selectData sd) -> thistype {
            thistype this;
            integer root;
            integer parent;
            boolean claimed;
            if (GetLocalPlayer() != p || !sd.isExist() || sd.owner != p || sd.hasLocalView()) {return 0;}
            parent = DzGetGameUI();
            if (sd.claimCardPanel != 0) {
                // 换轮只重建底层子树，避免新网格盖住仍在显示的独立面板。
                if (sharedPanelLayer == 0) {
                    sharedPanelLayer = uiImage.create(parent);
                    if (sharedPanelLayer == 0 || sharedPanelLayer.ui == 0) {
                        if (sharedPanelLayer != 0) {sharedPanelLayer.destroy(); sharedPanelLayer = 0;}
                        syncBus.DzSyncDataEx("Select", "Z," + I2S(sd) + "," + I2S(sd.getSessionToken()));
                        return 0;
                    }
                    sharedPanelLayer.setTexture(UI_STRING_PATH_BLANK).setSize(0.001, 0.001).setAbsPoint(ANCHOR_CENTER, 0.4, 0.3);
                    DzFrameSetPriority(sharedPanelLayer.ui, 0);
                }
                parent = sharedPanelLayer.ui;
            }
            this = allocate();
            if (this == 0) {
                syncBus.DzSyncDataEx("Select", "Z," + I2S(sd) + "," + I2S(sd.getSessionToken()));
                return 0;
            }
            this.sd = sd; token = sd.getSessionToken();
            revision += 1;
            offset = 0; velocity = 0; target = 0; maximum = 0;
            openPanel = 0; entered = 0;
            panel = adaptiveFrame.create(parent, sd.title, 0.2, 0.12)
                .setPoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, 0, 0.045).setDraggable(true);
            root = getMainFrame();
            uiHashTable(root).eventdata.bind(this);
            panel.closed = uiEvent.GridClose;
            inset = frameInset.create(root, 0.1, 0.1).setPoint(ANCHOR_TOP, root, ANCHOR_TOP, 0, -GRID_TOP);
            DzFrameSetClip(inset.getContentRoot().ui, true);
            bar = frameScrollbar.create(inset.getRoot().ui, true, GRID_PITCH)
                .setPoint(ANCHOR_TOPRIGHT, inset.getRoot().ui, ANCHOR_TOPRIGHT, -0.005, -GRID_INSET_PAD);
            uiHashTable(bar.root.ui).eventdata.bind(this);
            prev = 0; next = first;
            if (next != 0) {next.prev = this;}
            first = this;
            if (root == 0 || inset.getContentRoot().ui == 0 || bar.root.ui == 0) {
                syncBus.DzSyncDataEx("Select", "Z," + I2S(sd) + "," + I2S(token));
                this.destroy();
                return 0;
            }
            #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            useTestMouse = false;
            #endif
            sd.bindLocalView(root, uiEvent.GridRelease, uiEvent.GridRefresh, uiEvent.GridTitle, true);
            refreshContent();
            if (!this.isExist()) {return 0;}
            if (sd.cardPanel != 0 && sd.claimCardPanel != 0) {
                claimed = ClaimSelectPanel(sd.claimCardPanel, getPanelButtonFrame());
                if (!this.isExist()) {return 0;}
                setOpen(claimed);
            }
            return this;
        }

        // 先退出输入和动画链，再平衡悬停、撤销借用并按从子到父的顺序释放。
        method onDestroy() {
            gridStrip strip;
            if (!this.isExist()) {return;}
            token = 0; revision += 1;
            if (prev != 0) {prev.next = next;} else {first = next;}
            if (next != 0) {next.prev = prev;}
            prev = 0; next = 0;
            if (first == 0) {ticker.unreg();}
            leave();
            dismissPanel();
            if (panel != 0 && sd.localViewFrame == panel.getRoot().ui) {sd.clearLocalView();}
            sd = 0;
            resizePool(0);
            while (strips != 0) {strip = strips; strips = strip.next; strip.destroy();}
            if (toggle != 0) {tipUI.hideByOwner(toggle.hit.ui); toggle.destroy(); toggle = 0;}
            if (action1 != 0) {tipUI.hideByOwner(action1.hit.ui); action1.destroy(); action1 = 0;}
            if (action2 != 0) {tipUI.hideByOwner(action2.hit.ui); action2.destroy(); action2 = 0;}
            if (action3 != 0) {tipUI.hideByOwner(action3.hit.ui); action3.destroy(); action3 = 0;}
            if (bar != 0) {bar.destroy(); bar = 0;}
            if (inset != 0) {inset.destroy(); inset = 0;}
            if (panel != 0) {panel.destroy(); panel = 0;}
        }

        // 同步预建唯一时钟和硬件监听，只有滚轮动画期间需要步进。
        static method onInit() {
            hardware.regResizeEvent(function() {
                thistype view = first;
                while (view != 0) {view.constrain(); view = view.next;}
            });
            hardware.regWheelEvent(function() {
                thistype view = first;
                while (view != 0) {
                    if (view.wheel(DzGetWheelDelta(), hardware.getMouseX(), hardware.getMouseY())) {return;}
                    view = view.next;
                }
            });
            ticker = uianim.create(function() {
                thistype view = first;
                thistype after;
                boolean moving = false;
                while (view != 0) {
                    after = view.next;
                    view.step();
                    if (view.isExist() && (view.target != view.offset || view.velocity != 0)) {moving = true;}
                    view = after;
                }
                if (!moving) {ticker.unreg();}
            });
        }

        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 单测复用原事件处理和引擎帧，不注入系统输入。
        method testPanel() -> adaptiveFrame {return panel;}
        method testViewport() -> integer {return inset.getContentRoot().ui;}
        method testBar() -> frameScrollbar {return bar;}
        method testSlotCount() -> integer {return slotCount;}
        static method testLiveSlots() -> integer {return gridSlot.live;}
        method testOffset() -> real {return offset;}
        method testTarget() -> real {return target;}
        method testVelocity() -> real {return velocity;}
        method testVeil() -> integer {
            gridStrip strip = strips;
            integer count = 0;
            while (strip != 0) {
                if (DzFrameIsVisible(strip.band.ui)) {count += 1;}
                strip = strip.next;
            }
            return count;
        }
        method testHit(integer pos) -> integer {
            gridSlot node = slots;
            while (node != 0) {
                if (node.index == pos) {return node.art.clickBtn.ui;}
                node = node.next;
            }
            return 0;
        }
        method testWheel(integer delta, real x, real y) {wheel(delta, x, y);}
        method testStep() {step();}
        method testRestPointer(real x, real y) {testMouseX = x; testMouseY = y; useTestMouse = true;}
        method testEnter(integer pos, real x, real y) {itemEvent(uiHashTable(testHit(pos)).eventdata.get2(), FRAME_MOUSE_ENTER, x, y);}
        method testClick(integer pos, real x, real y) {itemEvent(uiHashTable(testHit(pos)).eventdata.get2(), FRAME_MOUSE_DOWN, x, y);}
        method testAction(integer index) {action(index);}
        #endif
    }

    // 超过阈值使用网格，归属和重复视图由各自的创建入口校验。
    public function ShowSelectAuto(player p, selectData sd, integer gridThreshold) {
        if (GetLocalPlayer() != p || !sd.isExist()) {return;}
        if (sd.count > gridThreshold) {gridSelector.create(p, sd);}
        else {selector.create(p, sd);}
    }

    // 原生事件由固定命中帧找到槽位，再读取当前映射。
    private function GridItemEnter(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.itemEvent(uiHashTable(frame).eventdata.get2(), FRAME_MOUSE_ENTER, hardware.getMouseX(), hardware.getMouseY());
    }
    // spLeave 也可能来自控件析构。
    private function GridItemLeave(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.itemEvent(uiHashTable(frame).eventdata.get2(), FRAME_MOUSE_LEAVE, 0, 0);
    }
    // 裁剪区域之外的原生点击直接丢弃。
    private function GridItemClick(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.itemEvent(uiHashTable(frame).eventdata.get2(), FRAME_MOUSE_DOWN, hardware.getMouseX(), hardware.getMouseY());
    }
    // 底栏按钮以功能序号区分，不受收缩和重新排序影响。
    private function GridActionClick(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.action(uiHashTable(frame).eventdata.get2());
    }
    // 关闭请求仍要经过 Select/C 接收端校验。
    private function GridClose(integer id) {
        adaptiveFrame panel = id;
        gridSelector view = uiHashTable(panel.getRoot().ui).eventdata.get();
        view.action(4);
    }
    // 滑块变化回调参数为组件实例。
    private function GridBarChanged(integer id) {
        frameScrollbar bar = id;
        gridSelector view = uiHashTable(bar.root.ui).eventdata.get();
        view.dragTo(bar.value);
    }
    // selectData 生命周期内释放借用的网格。
    private function GridRelease(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        if (view.isExist()) {view.destroy();}
    }
    // 以根帧找回本地视图。
    private function GridTitle(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.refreshTitle();
    }
    // 移除底栏动作后重排当前窗口。
    private function GridRefresh(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.refreshContent();
    }
}
//! endzinc
#endif
