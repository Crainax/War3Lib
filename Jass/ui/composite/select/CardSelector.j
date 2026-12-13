#ifndef CardSelectorIncluded
#define CardSelectorIncluded
#include "Crainax/config/SharedMethod.h"
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/data/audio/MusicConstant.j"

#define CARD_SELECTOR_WIDTH 0.14 // 卡牌宽度
#define CARD_SELECTOR_HEIGHT 0.2634 // 完整卡面高度（含独立标题栏）

#define CARD_SELECTOR_GAP 0.018 // 五张牌时的边缘间距，整组居中
#define CARD_SELECTOR_ROW_WIDTH 0.8 // 一至四张牌在此宽度内均匀排列
#define CARD_SELECTOR_OFFSET_Y 0.075 // 整组相对屏幕中心的纵向偏移
#define CARD_SELECTOR_ENTER_TICKS 5 // 入场时长：5 个 0.02 秒动画周期
#define CARD_SELECTOR_EXIT_TICKS 5 // 离场时长：5 个 0.02 秒动画周期
#define CARD_SELECTOR_HOVER_SCALE 1.06 // 悬停放大倍率

#define CARD_SCROLL_MARGIN 0.008 // 显示滑条时预留的宽度
#define CARD_TEXT_TOP_INSET 0.004 // 正文首行与裁剪边界之间的留白

#define CARD_SCROLL_INK 0.003 // 轨道与滑块可见宽度

#define CARD_SELECTOR_PADDING_X 0.013 // 正文左右相对卡牌边缘的内边距

#define CARD_SELECTOR_BUTTON_GAP 0.01 // 相邻按钮未悬停时的边缘间距（左按钮右边到右按钮左边），整组居中
#define CARD_SELECTOR_BUTTON_WIDTH 0.10 // 按钮未悬停时的宽度，高度按10:3.8同步计算
#define CARD_SELECTOR_BUTTON_HEIGHT (CARD_SELECTOR_BUTTON_WIDTH * 3.8 / 10.0) // 按钮宽高比10:3.8
#define CARD_SELECTOR_BUTTON_OFFSET_Y 0.031 // 按钮中心距卡牌底边的距离，单位为 UI 坐标
#define CARD_SELECTOR_BUTTON_HOVER_WIDTH_SCALE 1.185 // 外光画布与按钮底图的宽度比
#define CARD_SELECTOR_BUTTON_HOVER_HEIGHT_SCALE 1.406 // 外光画布与按钮底图的高度比
#define CARD_SELECTOR_BUTTON_TEXTURE "ui\\cardselector_v2\\button.blp"
#define CARD_SELECTOR_BUTTON_HOVER_TEXTURE "ui\\cardselector_v2\\button-glow.blp"

//# dependency:resource/ui/cardselector_v2/blue-body-bottom.blp
//# dependency:resource/ui/cardselector_v2/blue-body-mid.blp
//# dependency:resource/ui/cardselector_v2/blue-body-top.blp
//# dependency:resource/ui/cardselector_v2/blue-glow-bottom.blp
//# dependency:resource/ui/cardselector_v2/blue-glow-mid.blp
//# dependency:resource/ui/cardselector_v2/blue-glow-plain.blp
//# dependency:resource/ui/cardselector_v2/blue-glow-top.blp
//# dependency:resource/ui/cardselector_v2/blue-title.blp
//# dependency:resource/ui/cardselector_v2/button-glow.blp
//# dependency:resource/ui/cardselector_v2/button.blp
//# dependency:resource/ui/cardselector_v2/green-body-bottom.blp
//# dependency:resource/ui/cardselector_v2/green-body-mid.blp
//# dependency:resource/ui/cardselector_v2/green-body-top.blp
//# dependency:resource/ui/cardselector_v2/green-glow-bottom.blp
//# dependency:resource/ui/cardselector_v2/green-glow-mid.blp
//# dependency:resource/ui/cardselector_v2/green-glow-plain.blp
//# dependency:resource/ui/cardselector_v2/green-glow-top.blp
//# dependency:resource/ui/cardselector_v2/green-title.blp
//# dependency:resource/ui/cardselector_v2/orange-body-bottom.blp
//# dependency:resource/ui/cardselector_v2/orange-body-mid.blp
//# dependency:resource/ui/cardselector_v2/orange-body-top.blp
//# dependency:resource/ui/cardselector_v2/orange-glow-bottom.blp
//# dependency:resource/ui/cardselector_v2/orange-glow-mid.blp
//# dependency:resource/ui/cardselector_v2/orange-glow-plain.blp
//# dependency:resource/ui/cardselector_v2/orange-glow-top.blp
//# dependency:resource/ui/cardselector_v2/orange-title.blp
//# dependency:resource/ui/cardselector_v2/purple-body-bottom.blp
//# dependency:resource/ui/cardselector_v2/purple-body-mid.blp
//# dependency:resource/ui/cardselector_v2/purple-body-top.blp
//# dependency:resource/ui/cardselector_v2/purple-glow-bottom.blp
//# dependency:resource/ui/cardselector_v2/purple-glow-mid.blp
//# dependency:resource/ui/cardselector_v2/purple-glow-plain.blp
//# dependency:resource/ui/cardselector_v2/purple-glow-top.blp
//# dependency:resource/ui/cardselector_v2/purple-title.blp
//# dependency:resource/ui/cardselector_v2/red-body-bottom.blp
//# dependency:resource/ui/cardselector_v2/red-body-mid.blp
//# dependency:resource/ui/cardselector_v2/red-body-top.blp
//# dependency:resource/ui/cardselector_v2/red-glow-bottom.blp
//# dependency:resource/ui/cardselector_v2/red-glow-mid.blp
//# dependency:resource/ui/cardselector_v2/red-glow-plain.blp
//# dependency:resource/ui/cardselector_v2/red-glow-top.blp
//# dependency:resource/ui/cardselector_v2/red-title.blp
//# dependency:resource/ui/cardselector_v2/thumb.blp
//# dependency:resource/ui/cardselector_v2/track.blp
//# dependency:map/fonts/YaHeiBold.ttf

//! zinc
library CardSelector requires TooltipHub, UIImage, UIText, UIButton, Icon, UIHashTable, UIExtendEvent, UIAnimTimer, Music, SyncBus, UIExtendResize, UIButtonPressFx {
    // 面板显隐只在当前玩家的本地界面执行。
    public type cardPanelEvent extends function(boolean);
    public type cardPanelClaim extends function() -> boolean;
    private constant integer ACTION_PANEL = -5;
    private constant integer ACTION_FOLD = -4;
    private integer panelFrameAsync = 0;

    // 只在当前 Selector / CardSelector 面板回调中借用，外部不得销毁。
    public function GetSelectPanelFrameAsync() -> integer {return panelFrameAsync;}

    // 为本地显隐回调提供实际触发按钮，嵌套调用后恢复外层上下文。
    public function NotifySelectPanel(cardPanelEvent callback, integer frame, boolean visible) {
        integer previous = panelFrameAsync;
        panelFrameAsync = frame;
        callback.evaluate(visible);
        panelFrameAsync = previous;
    }

    // 创建期间 sd.uiCards 可能尚未赋值，直接借用本轮视图的按钮。
    public function ClaimSelectPanel(cardPanelClaim claim, integer frame) -> boolean {
        integer previous = panelFrameAsync;
        boolean claimed;
        panelFrameAsync = frame;
        claimed = claim.evaluate();
        panelFrameAsync = previous;
        return claimed;
    }

    // 三段共用一个父框的透明度与中心；改变牌高时只伸展中段。
    private struct cardSlices {
        uiImage top;
        uiImage middle;
        uiImage bottom;
        static method create(integer frame) -> thistype {
            thistype this = allocate();
            top = uiImage.create(frame).exRePoint(ANCHOR_TOP, frame, ANCHOR_TOP, 0, 0);
            middle = uiImage.create(frame).exRePoint(ANCHOR_TOP, top.ui, ANCHOR_BOTTOM, 0, 0);
            bottom = uiImage.create(frame).exRePoint(ANCHOR_BOTTOM, frame, ANCHOR_BOTTOM, 0, 0);
            return this;
        }
        method size(real width, real height, real cap, real foot, real scale) {
            top.exReSize(width * scale, cap * scale);
            middle.exReSize(width * scale, (height - cap - foot) * scale);
            bottom.exReSize(width * scale, foot * scale);
        }
        method texture(string base) {
            top.setTexture(base + "-top.blp");
            middle.setTexture(base + "-mid.blp");
            bottom.setTexture(base + "-bottom.blp");
        }
        method onDestroy() {bottom.destroy(); middle.destroy(); top.destroy();}
    }
    private struct cardSelectorAction {
        thistype next;
        integer pos;
        boolean enabled;
        boolean hovered;
        real weight;
        real lastScale;
        uiButtonPressFx feedback;
        uiImage halo;
        uiImage image;
        uiText label;
        uiBtn button;
        method layoutHover(real value) {
            real scale;
            if (value == 0.0) {scale = 1.0;} else {scale = feedback.scale;}
            if (weight == value && lastScale == scale) {return;}
            lastScale = scale;
            weight = value;
            image.exReSize(CARD_SELECTOR_BUTTON_WIDTH * scale, CARD_SELECTOR_BUTTON_HEIGHT * scale);
            halo.exReSize(CARD_SELECTOR_BUTTON_WIDTH * CARD_SELECTOR_BUTTON_HOVER_WIDTH_SCALE * scale,
                CARD_SELECTOR_BUTTON_HEIGHT * CARD_SELECTOR_BUTTON_HOVER_HEIGHT_SCALE * scale).setAlpha(R2I(255.0 * value));
            DzFrameSetFont(label.ui, "fonts\\YaHeiBold.ttf", 0.011 * scale, 0);
            label.exReSize(CARD_SELECTOR_BUTTON_WIDTH * 0.72 * scale, CARD_SELECTOR_BUTTON_HEIGHT * 0.7 * scale);
        }
        method onDestroy() {
            tipUI.hideByOwner(button.ui); tipUI.hideByOwner(image.ui);
            feedback.destroy();
            button.destroy(); label.destroy(); image.destroy(); halo.destroy();
        }
    }

    // 每张卡独立分配；离场中的旧组与新组不会共用静态槽位。
    public struct cardSelectorItem {
        STRUCT_SHARED_METHODS(cardSelectorItem)
        thistype next;
        integer pos;
        real x;
        real weight;
        uiButtonPressFx feedback;
        cardSlices body;
        cardSlices glow;
        private string skin;
        private boolean hasBadge;
        uiImage faceTop;
        uiImage plaque;
        uiText badge;
        private string badgeColor;
        integer quality;
        uiImage haloTop;
        uiBtn button;
        icon artwork;
        uiText heading;
        uiText description;
        uiText footer;
        uiImage viewport;
        uiImage rail;
        uiImage thumb;
        real viewHeight;
        real textHeight;
        real offset;
        real targetOffset;
        private real velocity;
        private real thumbHeight;
        private boolean narrow;
        private integer measureAfter;
        private string content;
        private real lastScale;
        private real lastY;
        private integer lastAlpha;
        private integer lastLight;

        static method create() -> thistype {
            thistype this = allocate();
            quality = 0; hasBadge = false; targetOffset = 0; velocity = 0; feedback = 0;
            viewport = 0; description = 0; footer = 0; rail = 0; thumb = 0;
            viewHeight = 0; textHeight = 0; offset = 0; thumbHeight = 0;
            narrow = false; measureAfter = 0; content = null;
            lastScale = -1.0; lastY = -1.0; lastAlpha = -1; lastLight = -1;
            return this;
        }

        method setBadgeText(string value) {
            boolean visible = value != null && value != "";
            if (visible != hasBadge) {
                hasBadge = visible;
                if (visible) {glow.top.setTexture(skin + "-glow-top.blp");}
                else {glow.top.setTexture(skin + "-glow-plain.blp");}
            }
            plaque.show(visible); badge.show(visible);
            if (!visible) {badge.setText(""); return;}
            badge.setText(badgeColor + value + "|r");
        }

        // 非法品质回退绿色。1绿、2淡蓝、3紫、4橙、5红。
        method setQuality(integer value) {
            string color = "green";
            integer tint = 0xFF9BEF47;
            if (value < 1 || value > 5) {value = 1;}
            if (quality == value) {return;}
            quality = value;
            badgeColor = "|cff9bef47";
            if (value == 2) {color = "blue"; tint = 0xFF81D9FF; badgeColor = "|cff81d9ff";}
            else if (value == 3) {color = "purple"; tint = 0xFFC17BFF; badgeColor = "|cffc17bff";}
            else if (value == 4) {color = "orange"; tint = 0xFFFFA343; badgeColor = "|cffffa343";}
            else if (value == 5) {color = "red"; tint = 0xFFFF525C; badgeColor = "|cffff525c";}
            DzFrameSetTextColor(heading.ui, tint);
            skin = "ui\\cardselector_v2\\" + color;
            body.texture(skin + "-body");
            glow.texture(skin + "-glow");
            if (!hasBadge) {glow.top.setTexture(skin + "-glow-plain.blp");}
            plaque.setTexture(skin + "-title.blp");
        }

        method measured() -> boolean {return measureAfter == 0;}
        method hasScroll() -> boolean {return narrow && measured();}
        method scrollTo(real value) {
            real limit = RMaxBJ(0.0, textHeight - viewHeight);
            real travel = viewHeight - thumbHeight;
            offset = RMaxBJ(0.0, RMinBJ(value, limit));
            description.exRePoint(ANCHOR_TOPLEFT, viewport.ui, ANCHOR_TOPLEFT, 0, offset - CARD_TEXT_TOP_INSET);
            if (narrow && limit > 0.0) {
                thumb.exRePoint(ANCHOR_TOP, rail.ui, ANCHOR_TOP, 0, -travel * offset / limit);
            }
        }

        method overText() -> boolean {
            real top = 0.375 + CARD_SELECTOR_HEIGHT * 0.5 - 0.103;
            real y = hardware.getMouseY();
            return RAbsBJ(hardware.getMouseX() - (0.4 + x)) <= (CARD_SELECTOR_WIDTH - 2.0 * CARD_SELECTOR_PADDING_X) * GetResizeRate() * 0.5
                && y <= top && y >= top - viewHeight - CARD_TEXT_TOP_INSET;
        }
        // 平台滚轮每格 120，可在前一段回弹结束前继续输入。
        method scrollWheel(integer delta) {
            targetOffset = RMaxBJ(0.0, RMinBJ(textHeight - viewHeight, targetOffset - I2R(delta) / 120.0 * 0.023));
        }
        method advanceScroll() {
            real nextOffset;
            if (targetOffset == offset && velocity == 0.0) {return;}
            uiSmooth.dampStep(offset, targetOffset, velocity, 0.11, 0.02);
            nextOffset = uiSmooth.dampValue; velocity = uiSmooth.dampVelocity;
            if (RAbsBJ(nextOffset - targetOffset) <= 0.000001 && RAbsBJ(velocity) <= 0.00001) {
                nextOffset = targetOffset; velocity = 0;
            }
            scrollTo(nextOffset);
        }
        // 先用完整正文宽度测量。高度0交给原生TEXT自动排版。
        method remeasure() {
            real width = CARD_SELECTOR_WIDTH - 2.0 * CARD_SELECTOR_PADDING_X;
            narrow = false;
            rail.show(false); thumb.show(false);
            description.exReSize(width, 0);
            measureAfter = 2;
        }
        method setDescription(string value) {
            if (value == content) {return;}
            content = value;
            description.setText(value);
            remeasure();
            targetOffset = 0; velocity = 0;
            scrollTo(0);
        }
        // KK 要求改变自适应TEXT后至少过一个渲染帧才能读取实际高度。
        method measureFrame() {
            real width = CARD_SELECTOR_WIDTH - 2.0 * CARD_SELECTOR_PADDING_X;
            if (measureAfter <= 0) {return;}
            measureAfter -= 1;
            if (measureAfter > 0) {return;}
            textHeight = DzFrameGetRealHeight(description.ui);
            if (!narrow && textHeight > viewHeight + 0.0001) {
                narrow = true;
                description.exReSize(width - CARD_SCROLL_MARGIN, 0);
                measureAfter = 2;
                return;
            }
            if (narrow) {
                thumbHeight = viewHeight * viewHeight / RMaxBJ(viewHeight, textHeight);
                thumb.exReSize(CARD_SCROLL_INK, thumbHeight);
            }
            rail.show(narrow); thumb.show(narrow);
            targetOffset = RMinBJ(targetOffset, RMaxBJ(0, textHeight - viewHeight));
            scrollTo(offset);
        }
        method layout(real scale, real y, integer alpha, integer light) {
            real w = CARD_SELECTOR_WIDTH * scale;
            real h = CARD_SELECTOR_HEIGHT * scale;
            boolean resized = lastScale != scale;
            if (!resized && y == lastY && alpha == lastAlpha && light == lastLight) {return;}
            if (resized) {
                faceTop.exReSize(w, h);
                body.size(CARD_SELECTOR_WIDTH, CARD_SELECTOR_HEIGHT, 0.128, 0.052, scale);
                haloTop.exReSize((CARD_SELECTOR_WIDTH + 48.0/1800.0) * scale, (CARD_SELECTOR_HEIGHT + 69.0/1800.0) * scale);
                glow.size(CARD_SELECTOR_WIDTH + 48.0/1800.0, CARD_SELECTOR_HEIGHT + 69.0/1800.0, 0.146, 0.058, scale);
                haloTop.exRePoint(ANCHOR_TOP, faceTop.ui, ANCHOR_TOP, 0, 45.0/1800.0 * scale);
                plaque.exReSize(0.105 * scale, 0.029 * scale);
                badge.exReSize(0.105 * scale, 0.029 * scale);
                artwork.setSize(0.041 * scale, 0.041 * scale);
                artwork.mainImage.exRePoint(ANCHOR_TOP, faceTop.ui, ANCHOR_TOP, 0, -0.023 * scale);
                heading.exReSize(w, 0.025 * scale).exRePoint(ANCHOR_TOP, faceTop.ui, ANCHOR_TOP, 0, -0.072 * scale);
                footer.exReSize(w, 0.02 * scale).exRePoint(ANCHOR_BOTTOM, faceTop.ui, ANCHOR_BOTTOM, 0, 0.010 * scale);
                DzFrameSetFont(badge.ui, "fonts\\YaHeiBold.ttf", 0.010 * scale, 0);
                DzFrameSetFont(heading.ui, "fonts\\YaHeiBold.ttf", 0.013 * scale, 0);
                DzFrameSetFont(footer.ui, "fonts\\YaHeiBold.ttf", 0.010 * scale, 0);
            }
            if (y != lastY) {
                faceTop.setAbsPoint(ANCHOR_CENTER, 0.4 + x, 0.3 + y);
            }
            if (alpha != lastAlpha) {
                faceTop.setAlpha(alpha); plaque.setAlpha(alpha); badge.setAlpha(alpha);
                artwork.mainImage.setAlpha(alpha); heading.setAlpha(alpha);
                if (artwork.glowImage.isExist()) {artwork.glowImage.setAlpha(alpha);}
                description.setAlpha(alpha); footer.setAlpha(alpha); rail.setAlpha(alpha); thumb.setAlpha(alpha);
            }
            haloTop.setAlpha(light);
            lastScale = scale; lastY = y; lastAlpha = alpha; lastLight = light;
        }
        method onDestroy() {
            tipUI.hideByOwner(button.ui); tipUI.hideByOwner(artwork.mainImage.ui); tipUI.hideByOwner(faceTop.ui);
            button.destroy(); artwork.destroy(); heading.destroy();
            if (footer.isExist()) {footer.destroy();}
            if (thumb.isExist()) {thumb.destroy();}
            if (rail.isExist()) {rail.destroy();}
            if (description.isExist()) {description.destroy();}
            viewport.destroy(); content = null;
            if (feedback != 0) {feedback.destroy();}
            body.destroy(); glow.destroy(); skin = null;
            badge.destroy(); plaque.destroy(); haloTop.destroy(); faceTop.destroy();
            next = 0;
        }
    }

    public struct cardSelector {
        STRUCT_SHARED_METHODS(cardSelector)
        private static thistype first = 0;
        private static uianim ticker;
        private static uiImage sharedPanelCardLayer = 0;
        private thistype next;
        private thistype prev;
        private cardSelectorItem items;
        private string session; // Select 包共用的“数据 ID,生命周期 token”
        private integer state; // 0=入场，1=等待，2=等待收包，3=离场
        private integer elapsed;
        private integer hovered;
        private integer chosen;
        private cardSelectorAction actions;
        private uiImage cardRoot;
        boolean canFold;
        private boolean folded;
        private boolean refreshPending;
        private boolean panelOpen;
        cardPanelEvent onPanel;
        string panelText;
        string closeText;

        // 返回面板按钮的固定命中帧，仅供本地定位。
        method getPanelButtonFrame() -> integer {
            cardSelectorAction action = actions;
            if (!this.isExist()) {return 0;}
            while (action != 0) {
                if (action.pos == ACTION_PANEL) {return action.button.ui;}
                action = action.next;
            }
            return 0;
        }

        private method dismissPanel() {
            if (panelOpen && !folded && onPanel != 0) {NotifySelectPanel(onPanel, getPanelButtonFrame(), false);}
            panelOpen = false;
        }

        method getItem(integer pos) -> cardSelectorItem {
            cardSelectorItem card = items;
            while (card != 0) {
                if (card.pos == pos) {return card;}
                card = card.next;
            }
            return 0;
        }
        method leave() {
            cardSelectorItem card = getItem(hovered);
            if (card != 0) { tipUI.hideByOwner(card.button.ui); tipUI.hideByOwner(card.artwork.mainImage.ui); tipUI.hideByOwner(card.faceTop.ui); }
            hovered = 0;
        }
        method enter(integer pos) {
            if (state != 1 || pos == hovered) {return;}
            leave(); hovered = pos;
            music[MUSIC_INDEX_CARD_FLIP_HOVER].play();
        }
        private method enableButtons(boolean enabled) {
            cardSelectorItem card = items;
            cardSelectorAction action = actions;
            while (card != 0) {
                if (!enabled || folded) { card.feedback.reset(); tipUI.hideByOwner(card.button.ui); tipUI.hideByOwner(card.artwork.mainImage.ui); }
                card.button.show(enabled && !folded);
                if (folded) {
                    card.weight = 0.0;
                    card.layout(1.0, CARD_SELECTOR_OFFSET_Y, 255, 0);
                }
                card = card.next;
            }
            while (action != 0) {
                if (!enabled || !action.enabled || (folded && action.pos != ACTION_FOLD)) {
                    tipUI.hideByOwner(action.button.ui); tipUI.hideByOwner(action.image.ui);
                    action.feedback.reset(); action.hovered = false; action.layoutHover(0.0);
                    action.button.show(false);
                } else {action.button.show(true);}
                action = action.next;
            }
        }
        private method updateAction(cardSelectorAction action) {
            boolean visible = action.enabled && state != 3 && (!folded || action.pos == ACTION_FOLD);
            if (action.pos == ACTION_FOLD) {
                if (folded) {action.label.setText("显示");} else {action.label.setText("收起");}
            }
            action.image.show(visible);
            action.halo.show(visible);
            action.button.show(visible && state == 1);
            if (!visible || state != 1) {action.feedback.reset();}
            action.hovered = false;
            action.layoutHover(0.0);
        }

        // 仅展示层发送标准 Select 包；不在本地写入数据或执行奖励。
        method click(integer pos) {
            string payload;
            cardSelectorAction action;
            boolean expanded;
            if (state != 1) {return;}
            if (pos == ACTION_FOLD && canFold) {
                music[MUSIC_INDEX_BTN_CLICK].play();
                expanded = folded;
                folded = !expanded;
                leave();
                cardRoot.show(expanded);
                enableButtons(true);
                action = actions;
                while (action != 0) {updateAction(action); action = action.next;}
                if (panelOpen && onPanel != 0) {NotifySelectPanel(onPanel, getPanelButtonFrame(), expanded);}
                return;
            }
            if (folded) {return;}
            if (pos == ACTION_PANEL && onPanel != 0) {
                music[MUSIC_INDEX_BTN_CLICK].play();
                panelOpen = !panelOpen;
                NotifySelectPanel(onPanel, getPanelButtonFrame(), panelOpen);
                return;
            }
            if (pos < -3) {return;}
            state = 2;
            elapsed = 0;
            chosen = pos;
            leave();
            enableButtons(false);
            if (pos > 0) {payload = "D," + session + "," + I2S(pos);}
            else if (pos == 0) {payload = "C," + session;}
            else if (pos == -1) {payload = "F," + session;}
            else if (pos == -2) {payload = "G," + session;}
            else {payload = "H," + session;}
            syncBus.DzSyncDataEx("Select", payload);
            music[MUSIC_INDEX_BTN_CLICK].play();
        }
        // 业务回调未销毁数据：恢复选择。只由合法收包后的数据层调用。
        method resume() {
            if (refreshPending || state == 3) {return;}
            state = 1; chosen = 0; elapsed = 0;
            enableButtons(true);
        }
        // 换批期间保持输入锁，避免按旧画面提交新候选的槽位。
        method waitForRefresh(boolean waiting) {
            if (state == 3) {return;}
            refreshPending = waiting;
            if (waiting) {
                state = 2; chosen = 0;
                leave();
                enableButtons(false);
            } else {resume();}
        }

        // 与 selectData 解绑后，只持有 UI 快照，动画不再访问同步数据。
        method finish(integer pos) {
            cardSelectorAction action = actions;
            leave();
            dismissPanel();
            state = 3; chosen = pos; elapsed = 0;
            enableButtons(false);
            while (action != 0) {action.image.show(false); action.halo.show(false); action = action.next;}
        }
        // 保留旧接口的标题参数；卡牌只展示各自的铭牌，此处仅排列底部按钮。
        method setHeader(string value, boolean canClose, boolean can1, string name1, boolean can2, string name2, boolean can3, string name3) {
            cardSelectorAction action = actions;
            integer count = 0;
            integer index = 0;
            real x;
            while (action != 0) {
                if (action.pos == -1) {action.enabled = can1; action.label.setText(name1);}
                else if (action.pos == -2) {action.enabled = can2; action.label.setText(name2);}
                else if (action.pos == -3) {action.enabled = can3; action.label.setText(name3);}
                else if (action.pos == ACTION_PANEL) {action.enabled = onPanel != 0; action.label.setText(panelText);}
                else if (action.pos == ACTION_FOLD) {action.enabled = canFold;}
                else {action.enabled = canClose; action.label.setText(closeText);}
                if (action.enabled) {count += 1;}
                action = action.next;
            }
            action = actions;
            while (action != 0) {
                if (action.enabled) {
                    x = (index - (count - 1) * 0.5) * (CARD_SELECTOR_BUTTON_WIDTH + CARD_SELECTOR_BUTTON_GAP);
                    action.image.exRePoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, x,
                        CARD_SELECTOR_OFFSET_Y - CARD_SELECTOR_HEIGHT * 0.5 - CARD_SELECTOR_BUTTON_OFFSET_Y);
                    index += 1;
                }
                updateAction(action);
                action = action.next;
            }
        }
        private method tick() {
            real t; real e; real scale; real y; real a; real light; real target;
            integer focus = 0;
            integer focusPos = 0;
            cardSelectorItem card = items;
            cardSelectorAction action = actions;
            // 正文仅显示，鼠标输入交给整张卡的选牌按钮。
            // 不以子组件 enter/leave 切换触发音效，避免牌内移动时高亮闪烁。
            if (state == 1) {
                focus = DzGetMouseFocus();
                while (!folded && card != 0) {
                    if (focus == card.button.ui) {focusPos = card.pos;}
                    card = card.next;
                }
                if (focusPos > 0) {enter(focusPos);} else {leave();}
            }
            card = items;
            elapsed += 1;
            while (!folded && card != 0) {
                scale = 1.0; y = CARD_SELECTOR_OFFSET_Y; a = 255.0; light = 0.0;
                if (state == 0) {
                    t = RMinBJ(1.0, I2R(elapsed) / CARD_SELECTOR_ENTER_TICKS);
                    e = 1.0 - Pow(1.0 - t, 3.0);
                    scale = 0.92 + 0.08 * e; y -= 0.025 * (1.0 - e); a = 255.0 * e;
                } else if (state == 1 || state == 2) {
                    if (state == 2 && chosen == card.pos) {
                        card.weight = uiSmooth.follow(card.weight, 1.0, 0.02);
                        scale = 1.0 + (CARD_SELECTOR_HOVER_SCALE - 1.0) * card.weight;
                    } else {
                        card.weight = card.feedback.weight;
                        scale = card.feedback.scale;
                    }
                    light = 255.0 * card.weight;
                } else {
                    t = RMinBJ(1.0, I2R(elapsed) / CARD_SELECTOR_EXIT_TICKS);
                    if (card.pos == chosen) {
                        scale = 1.0 + (CARD_SELECTOR_HOVER_SCALE - 1.0) * card.weight + 0.07 * t;
                        y += 0.035 * t;
                        a = 255.0 * (1.0 - t);
                    } else {
                        e = 1.0 - Pow(1.0 - t, 3.0);
                        scale = 1.0 + (CARD_SELECTOR_HOVER_SCALE - 1.0) * card.weight * (1.0 - e) - 0.14 * e;
                        y -= 0.025 * e; a = 255.0 * (1.0 - t);
                    }
                }
                card.advanceScroll();
                card.layout(scale, y, R2I(a), R2I(light));
                card = card.next;
            }
            // 与卡牌共用本地动画周期和缓动；不触发业务hover，也不改变点击区域。
            while (action != 0) {
                target = 0.0;
                if (state == 1 && action.enabled && (!folded || action.pos == ACTION_FOLD) && focus == action.button.ui) {
                    target = 1.0;
                    if (!action.hovered) {music[MUSIC_INDEX_CARD_FLIP_HOVER].play();}
                }
                action.hovered = target == 1.0;
                action.layoutHover(action.feedback.weight);
                action = action.next;
            }
            if (state == 0 && elapsed >= CARD_SELECTOR_ENTER_TICKS) {resume();}
            if (state == 3 && elapsed >= CARD_SELECTOR_EXIT_TICKS) {destroy();}
        }
        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 在本地点击与同步回包之间推进真实动画一步，供等待态断言使用。
        method testTick() {tick();}
        #endif
        static method createWithPanelClaim(integer data, integer token, integer count, cardPanelClaim claim) -> thistype {
            integer i;
            real step;
            thistype this;
            cardSelectorItem card;
            cardSelectorAction action;
            integer parent = DzGetGameUI();
            if (count < 1 || count > 5 || CARD_SELECTOR_WIDTH <= 0.0) {return 0;}
            if (claim != 0) {
                // 连续轮次共用同一个本地父框，后创建的卡牌不会盖住玩家正在操作的独立面板。
                if (sharedPanelCardLayer == 0) {
                    sharedPanelCardLayer = uiImage.create(parent);
                    if (sharedPanelCardLayer.ui == 0) {
                        if (sharedPanelCardLayer.isExist()) {sharedPanelCardLayer.destroy();}
                        sharedPanelCardLayer = 0;
                        return 0;
                    }
                    sharedPanelCardLayer.setTexture(UI_STRING_PATH_BLANK).setSize(0.001, 0.001).setAbsPoint(ANCHOR_CENTER, 0.4, 0.3);
                    DzFrameSetPriority(sharedPanelCardLayer.ui, 0);
                }
                parent = sharedPanelCardLayer.ui;
            }

            this = allocate();
            if (this == 0) {return 0;}
            session = I2S(data) + "," + I2S(token);
            state = 0; elapsed = 0; hovered = 0; chosen = 0; items = 0;
            actions = 0;
            canFold = false; folded = false; refreshPending = false; panelOpen = false; onPanel = 0;
            panelText = ""; closeText = "取消选择";
            cardRoot = uiImage.create(parent).setTexture(UI_STRING_PATH_BLANK)
                .setSize(0.001, 0.001).setAbsPoint(ANCHOR_CENTER, 0.4, 0.3);
            prev = 0; next = first;
            if (first != 0) {first.prev = this;}
            first = this;
            step = CARD_SELECTOR_ROW_WIDTH / (count + 1);
            if (count == 5) {step = CARD_SELECTOR_WIDTH + CARD_SELECTOR_GAP;}
            for (1 <= i <= count) {

                card = cardSelectorItem.create();
                card.next = items; items = card; card.pos = i; card.weight = 0.0;
                card.x = (i - (count + 1) * 0.5) * step;
                // 外光先创建，卡面和独立标题栏遮住内部，光效不截获鼠标。
                card.haloTop = uiImage.create(cardRoot.ui).setTexture(UI_STRING_PATH_BLANK).setAlpha(0);
                card.glow = cardSlices.create(card.haloTop.ui);
                card.faceTop = uiImage.create(cardRoot.ui).setTexture(UI_STRING_PATH_BLANK);
                card.body = cardSlices.create(card.faceTop.ui);
                card.plaque = uiImage.create(cardRoot.ui).exRePoint(ANCHOR_CENTER, card.faceTop.ui, ANCHOR_TOP, 0, 0);
                card.badge = uiText.create(cardRoot.ui).setAlign(4).exRePoint(ANCHOR_CENTER, card.plaque.ui, ANCHOR_CENTER, 0, 0);
                DzFrameSetEnable(card.badge.ui, false);
                card.artwork = icon.create(cardRoot.ui).enableResize();
                card.heading = uiText.create(cardRoot.ui).setAlign(1);

                card.setQuality(1);

                card.button = uiBtn.createBlank(cardRoot.ui).exReSize(RMinBJ(CARD_SELECTOR_WIDTH, step), CARD_SELECTOR_HEIGHT)
                    .setAbsPoint(ANCHOR_CENTER, 0.4 + card.x, 0.375).show(false);
                uiHashTable(card.button.ui).eventdata.bind(this);
                uiHashTable(card.button.ui).eventdata.bind2(i);

                card.feedback = uiButtonPressFx.bind(card.button.ui, 0, CARD_SELECTOR_HOVER_SCALE, null, false);

                card.button.spClick(uiEvent.CardSelectorClick);
                // 普通TEXT只负责显示；禁用命中，点击正文仍由整张卡按钮发包。

                card.viewport = uiImage.create(cardRoot.ui);
                if (card.viewport.ui == 0) {this.destroy(); return 0;}
                card.viewport.setTexture(UI_STRING_PATH_BLANK).setClip(true);
                card.description = uiText.create(card.viewport.ui);
                if (card.description.ui == 0) {this.destroy(); return 0;}

                card.description.setAlign(0);

                DzFrameSetFont(card.description.ui, "fonts\\YaHeiBold.ttf", 0.009, 0);

                card.viewHeight = CARD_SELECTOR_HEIGHT - 0.14 - CARD_TEXT_TOP_INSET;
                card.viewport.exReSize(CARD_SELECTOR_WIDTH - 2.0 * CARD_SELECTOR_PADDING_X, CARD_SELECTOR_HEIGHT - 0.14)
                    .exRePoint(ANCHOR_TOP, card.faceTop.ui, ANCHOR_CENTER, 0, CARD_SELECTOR_HEIGHT * 0.5 - 0.103);

                card.footer = uiText.create(cardRoot.ui);
                if (card.footer.ui == 0) {this.destroy(); return 0;}
                card.footer.setAlign(TEXT_ALIGN_BOTTOMCENTER).show(false);
                DzFrameSetEnable(card.footer.ui, false);

                card.rail = uiImage.create(card.viewport.ui);
                card.thumb = uiImage.create(card.viewport.ui);
                if (card.rail.ui == 0 || card.thumb.ui == 0) {this.destroy(); return 0;}
                card.rail.exReSize(CARD_SCROLL_INK, card.viewHeight);
                card.rail.setTexture("ui\\cardselector_v2\\track.blp")
                    .exRePoint(ANCHOR_TOPRIGHT, card.viewport.ui, ANCHOR_TOPRIGHT, 0, -CARD_TEXT_TOP_INSET).show(false);
                card.thumb.setTexture("ui\\cardselector_v2\\thumb.blp").show(false);
                // viewport 是 BACKDROP；仅禁用正文 TEXT 的鼠标命中。
                DzFrameSetEnable(card.description.ui, false);

                card.layout(0.92, CARD_SELECTOR_OFFSET_Y - 0.025, 0, 0);
            }
            for (0 <= i <= 5) {

                action = cardSelectorAction.create();
                action.next = actions; actions = action; action.enabled = false; action.hovered = false;
                action.pos = i - 4;
                if (i == 0) {action.pos = 0;}
                else if (i == 4) {action.pos = ACTION_FOLD;}
                else if (i == 5) {action.pos = ACTION_PANEL;}
                action.weight = -1.0; action.lastScale = -1.0;
                action.halo = uiImage.create(parent).setTexture(CARD_SELECTOR_BUTTON_HOVER_TEXTURE).setAlpha(0).show(false);
                action.image = uiImage.create(parent).setTexture(CARD_SELECTOR_BUTTON_TEXTURE)
                    .show(false);
                action.halo.exRePoint(ANCHOR_CENTER, action.image.ui, ANCHOR_CENTER, 0, 0);
                action.label = uiText.create(action.image.ui).setAlign(4)
                    .exRePoint(ANCHOR_CENTER, action.image.ui, ANCHOR_CENTER, 0, 0);
                DzFrameSetEnable(action.label.ui, false);
                action.button = uiBtn.createBlank(parent).exReSize(CARD_SELECTOR_BUTTON_WIDTH, CARD_SELECTOR_BUTTON_HEIGHT)
                    .exRePoint(ANCHOR_CENTER, action.image.ui, ANCHOR_CENTER, 0, 0).show(false);
                uiHashTable(action.button.ui).eventdata.bind(this); uiHashTable(action.button.ui).eventdata.bind2(action.pos);
                action.feedback = uiButtonPressFx.bind(action.button.ui, 0, CARD_SELECTOR_HOVER_SCALE, null, false);
                DzFrameSetFont(action.label.ui, "fonts\\YaHeiBold.ttf", 0.011, 0);
                action.button.spClick(uiEvent.CardSelectorClick);
                action.layoutHover(0.0);
            }

            ticker.reg();
            if (claim != 0) {panelOpen = ClaimSelectPanel(claim, getPanelButtonFrame());}
            return this;
        }
        static method create(integer data, integer token, integer count) -> thistype {
            return thistype.createWithPanelClaim(data, token, count, 0);
        }
        method onDestroy() {
            cardSelectorItem card = items;
            cardSelectorItem after;
            cardSelectorAction action = actions;
            cardSelectorAction nextAction;
            dismissPanel();
            while (card != 0) {after = card.next; card.destroy(); card = after;}
            cardRoot.destroy(); cardRoot = 0;
            while (action != 0) {nextAction = action.next; action.destroy(); action = nextAction;}
            if (prev == 0) {first = next;} else {prev.next = next;}
            if (next != 0) {next.prev = prev;}
            if (first == 0) {ticker.unreg();}
            session = null;
        }
        static method onInit() {
            hardware.regUpdateEvent(function() {
                thistype view = first;
                cardSelectorItem card;
                while (view != 0) {
                    card = view.items;
                    if (!view.folded) {
                        while (card != 0) {card.measureFrame(); card = card.next;}
                    }
                    view = view.next;
                }
            });
            hardware.regResizeEvent(function() {
                thistype view = first;
                cardSelectorItem card;
                while (view != 0) {
                    card = view.items;
                    while (card != 0) {card.remeasure(); card = card.next;}
                    view = view.next;
                }
            });
            hardware.regWheelEvent(function() {
                thistype view = first;
                cardSelectorItem card;
                integer focus;
                if (view == 0) {return;}
                focus = DzGetMouseFocus();
                while (view != 0) {
                    if (view.state == 1 && !view.folded) {
                        card = view.items;
                        while (card != 0) {
                            if (focus == card.button.ui && card.hasScroll() && card.overText()) {
                                card.scrollWheel(DzGetWheelDelta());
                                return;
                            }
                            card = card.next;
                        }
                    }
                    view = view.next;
                }
            });
            ticker = uianim.create(function() {
                thistype current = first;
                thistype after;
                while (current != 0) {after = current.next; current.tick(); current = after;}
            });
        }
    }
    public function CardSelectorClick(integer frame) {
        cardSelector view = uiHashTable(frame).eventdata.get();
        if (view.isExist()) {view.click(uiHashTable(frame).eventdata.get2());}
    }
}
//! endzinc
#endif
