#ifndef GridSelectorIncluded
#define GridSelectorIncluded
#include "Crainax/config/SharedMethod.h"
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/data/audio/MusicConstant.j"
//# dependency:map/fonts/YaHeiBold.ttf

//! zinc
// 与 LuaLib selector/grid/config.lua 同一套逻辑尺寸，横向缩放只交给 UIExtendResize。
library GridSelector requires Selector, AdaptiveFrame, FrameInset, FrameScrollbar, FrameCoordinates, UISliceButton, Icon, UIButtonPressFx, UISmoothAnim, UIAnimTimer, TooltipHub, SyncBus, Music, UIExtendResize, UIExtendEvent, UIHashTable, Hardware {
    private constant integer GRID_ITEMS_PER_ROW = 6;
    private constant real GRID_MAX_VISIBLE_ROWS = 3.5;
    private constant integer GRID_MIN_COMPACT_COLS = 3;
    private constant real GRID_CELL = 0.052;
    private constant real GRID_ICON = 0.036;
    private constant real GRID_PITCH = 0.058;
    private constant real GRID_ROW_GAP = 0.008;
    private constant real GRID_GUTTER = 0.016;
    private constant real GRID_BUTTON = 0.065;
    private constant real GRID_BUTTON_GAP = 0.008;
    private constant real GRID_INSET_PAD = 0.011;
    private constant real GRID_TOP = 0.044;
    private constant real GRID_SIDE = 0.014;
    private constant real GRID_ITEM_NAME_SIZE = 0.0062;
    private constant real GRID_STRIP = 0.0015;
    private constant integer GRID_STRIPS = 4;

    // 每个节点持有一套固定命中帧和视觉帧，index 为 0 时不占用流光动画。
    private struct gridSlot {
        icon art;
        uiText label;
        integer index;
        thistype next;
        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        static integer live = 0;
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
            art = icon.create(parent).enableResize().setSize(GRID_ICON, GRID_ICON).enablePressFx().show(false);
            hit = art.getClickBtn();
            art.mainImage.exRePoint(ANCHOR_CENTER, hit.ui, ANCHOR_CENTER, 0, 0);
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
            tipUI.hideByOwner(art.mainImage.ui);
            art.unGrow().show(false);
            label.show(false);
        }

        method onDestroy() {
            #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
            live -= 1;
            #endif
            index = 0; next = 0;
            tipUI.hideByOwner(art.mainImage.ui);
            label.destroy(); label = 0;
            art.destroy(); art = 0;
        }
    }

    // 仅在出现滚动条时创建遮罩，禁用鼠标跟踪，避免遮住末行命中区。
    private struct gridStrip {
        uiImage band;
        thistype next;
        static method create(integer parent, integer i, thistype after) -> thistype {
            thistype this = allocate();
            next = after;
            band = uiImage.create(parent).setTexture("UI\\Widgets\\EscMenu\\Human\\editbox-background.blp")
                .setAlpha(64 - i * 12).setPoint(ANCHOR_BOTTOM, parent, ANCHOR_BOTTOM, 0, (i - 1) * GRID_STRIP);
            DzFrameSetPriority(band.ui, 5);
            DzFrameSetIgnoreTrackEvents(band.ui, true);
            return this;
        }
        method onDestroy() {band.destroy(); band = 0; next = 0;}
    }

    public struct gridSelector {
        private static thistype first = 0;
        private static uianim ticker;
        private thistype prev;
        private thistype next;
        private selectData sd;
        private integer token;
        private adaptiveFrame panel;
        private frameInset inset;
        private frameScrollbar bar;
        private gridStrip strips;
        private gridSlot slots;
        private integer slotCount;
        private gridSlot entered;
        private integer revision;
        private real viewWidth;
        private real viewHeight;
        private real maximum;
        private real offset;
        private real target;
        private real velocity;
        private uiSliceButton toggle;
        private uiSliceButton action1;
        private uiSliceButton action2;
        private uiSliceButton action3;
        private cardPanelEvent openPanel;
        private integer actionCount;
        private integer placed;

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
            tipUI.hideByOwner(old.art.mainImage.ui);
            sd.notifyHoverAsync(old.index, old.art.mainImage.ui, false);
        }

        // 回调只操作本地展示或发送带会话号的 Select 消息。
        method itemEvent(gridSlot slot, integer eventId, real x, real y) {
            integer before = revision;
            if (!this.isExist() || slot == 0 || token != sd.getSessionToken()) {return;}
            if (eventId == FRAME_MOUSE_LEAVE) {
                if (entered == slot) {leave();}
                return;
            }
            if (slot.index <= 0 || slot.index > sd.count || !inside(x, y)) {return;}
            if (eventId == FRAME_MOUSE_ENTER) {
                if (entered == slot) {return;}
                leave();
                if (revision != before || entered != 0) {return;}
                entered = slot;
                music[MUSIC_INDEX_BTN_OVER_1].play();
                sd.notifyHoverAsync(slot.index, slot.art.mainImage.ui, true);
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
            gridSlot node = slots;
            if (row < firstRow) {row += poolRows;}
            while (node != 0) {
                if (col == 0) {
                    n = IMinBJ(GRID_ITEMS_PER_ROW, sd.count - row * GRID_ITEMS_PER_ROW);
                    y = row * GRID_PITCH - offset;
                }
                if (col < n && y < viewHeight && y + GRID_PITCH - GRID_ROW_GAP > 0) {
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
        }

        // 自适应重排时收紧窗口边界并保留已拖动的位置。
        private method constrain() {
            real w = panel.getWidth() * GetResizeRate() * 0.5;
            real h = panel.getHeight() * 0.5;
            panel.setDragBounds(w, 0.8 - w, h, 0.6 - h);
        }

        // 按 Lua 布局保留半个图标，完整行末尾扣除行间距。
        private method layout() {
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
            width = RMaxBJ(inner, actionCount * GRID_BUTTON + IMaxBJ(0, actionCount - 1) * GRID_BUTTON_GAP) + 2 * GRID_SIDE;
            height = GRID_TOP + viewHeight + 2 * GRID_INSET_PAD;
            if (actionCount > 0) {height += 0.051;} else {height += 0.010;}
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
        private method place(uiSliceButton btn, integer index, boolean visible, string text) -> uiSliceButton {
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
                (placed + 0.5 - actionCount * 0.5) * (GRID_BUTTON + GRID_BUTTON_GAP), 0.014);
            placed += 1;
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

        // 数据变更由调用方显式刷新，仅重新绑定视口内的数据。
        method refreshContent() {
            integer before;
            if (!this.isExist() || token != sd.getSessionToken()) {return;}
            revision += 1; before = revision;
            leave();
            if (revision != before) {return;}
            if (openPanel != 0 && sd.cardPanel != openPanel) {dismissPanel();}
            if (revision != before) {return;}
            actionCount = 0; placed = 0;
            if (sd.cardPanel != 0) {actionCount += 1;}
            if (sd.trBtn1 != null) {actionCount += 1;}
            if (sd.trBtn2 != null) {actionCount += 1;}
            if (sd.trBtn3 != null) {actionCount += 1;}
            layout();
            toggle = place(toggle, 0, sd.cardPanel != 0, sd.cardPanelText);
            if (sd.cardPanel != 0) {setOpen(openPanel != 0);}
            action1 = place(action1, 1, sd.trBtn1 != null, sd.btn1Text);
            action2 = place(action2, 2, sd.trBtn2 != null, sd.btn2Text);
            action3 = place(action3, 3, sd.trBtn3 != null, sd.btn3Text);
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
            boolean claimed;
            if (GetLocalPlayer() != p || !sd.isExist() || sd.owner != p || sd.hasLocalView()) {return 0;}
            this = allocate();
            if (this == 0) {
                syncBus.DzSyncDataEx("Select", "Z," + I2S(sd) + "," + I2S(sd.getSessionToken()));
                return 0;
            }
            this.sd = sd; token = sd.getSessionToken();
            revision += 1;
            offset = 0; velocity = 0; target = 0; maximum = 0;
            openPanel = 0; entered = 0;
            panel = adaptiveFrame.create(DzGetGameUI(), sd.title, 0.2, 0.12)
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
            sd.bindLocalView(root, uiEvent.GridRelease, uiEvent.GridRefresh);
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
            if (sd.localViewFrame == panel.getRoot().ui) {sd.bindLocalView(0, 0, 0);}
            sd = 0;
            resizePool(0);
            while (strips != 0) {strip = strips; strips = strip.next; strip.destroy();}
            if (toggle != 0) {tipUI.hideByOwner(toggle.hit.ui); toggle.destroy(); toggle = 0;}
            if (action1 != 0) {tipUI.hideByOwner(action1.hit.ui); action1.destroy(); action1 = 0;}
            if (action2 != 0) {tipUI.hideByOwner(action2.hit.ui); action2.destroy(); action2 = 0;}
            if (action3 != 0) {tipUI.hideByOwner(action3.hit.ui); action3.destroy(); action3 = 0;}
            bar.destroy(); bar = 0;
            inset.destroy(); inset = 0;
            panel.destroy(); panel = 0;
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
        method testEnter(integer pos, real x, real y) {itemEvent(uiHashTable(testHit(pos)).eventdata.get2(), FRAME_MOUSE_ENTER, x, y);}
        method testClick(integer pos, real x, real y) {itemEvent(uiHashTable(testHit(pos)).eventdata.get2(), FRAME_MOUSE_DOWN, x, y);}
        method testAction(integer index) {action(index);}
        #endif
    }

    // 固定命中帧只借用槽编号，不能从屏幕坐标推断数据序号。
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
    // 移除底栏动作后重排当前窗口。
    private function GridRefresh(integer frame) {
        gridSelector view = uiHashTable(frame).eventdata.get();
        view.refreshContent();
    }
}
//! endzinc
#endif
