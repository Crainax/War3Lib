/*
 * ResUI 管理顶部三个资源按钮、第四格文字和本地奖励飘字。
 * 地图在 0 秒初始化前同步调用 hideNativeBar 接管整栏，或用 hideNativeUpkeep
 * 仅移走维修费用文字。未接管整栏时保留原生栏，只遮盖已启用的自定义槽。
 * 0 秒创建按钮并应用预写文本。事件须全端同步注册，悬停、文本和动画仅用于本地展示。
 */
#ifndef ResUIIncluded
#define ResUIIncluded

#include "Crainax/config/SharedMethod.h"
#include "Crainax/ui/constants/UIConstants.j"

#define RES_ICON_SIZE 0.015 // 资源图标边长
#define RES_Y 0.581 // 按钮底边纵坐标
#define RES1_X 0.460 // 第一格左边界
#define RES2_X 0.547 // 第二格左边界
#define RES3_X 0.634 // 第三格左边界
#define RES_WIDTH 0.077 // 资源按钮宽度
#define RES_HEIGHT 0.0175 // 资源按钮高度

// 未接管原生栏的地图仍需遮住自定义槽位下的原生图标。
//# dependency:resource/ui/image/black.blp

//! zinc
library ResUI requires UIImage, UIText, UIButton, UIExtendEvent, UIExtendResize, BaseAnim {
    private trigger enterEvents[]; // 各资源格的进入监听
    private trigger leaveEvents[]; // 各资源格的离开监听

    // 按按钮绑定的槽号分发本地进入事件。
    private function ResourceEnter(integer frame) {
        integer pos = uiHashTable(frame).eventdata.get();
        if (enterEvents[pos] != null) { TriggerEvaluate(enterEvents[pos]); }
    }

    // 按按钮绑定的槽号分发本地离开事件。
    private function ResourceLeave(integer frame) {
        integer pos = uiHashTable(frame).eventdata.get();
        if (leaveEvents[pos] != null) { TriggerEvaluate(leaveEvents[pos]); }
    }

    public struct resUI [] {
        private static uiBtn buttons[]; // 第 1 至 3 格的透明命中按钮
        private static uiText labels[]; // 第 1 至 4 格的文字控件
        private static boolean barHidden = false; // 原生栏父框已移出屏幕
        private static boolean upkeepHidden = false; // 已单独移走维修费用文字
        private static string pendingText[]; // 各格创建前最后一次本地写入的文本
        #ifndef RES_UI_HIDE_1
        static uiText uiRes1Text = 0; // 兼容 PhantomOrbit 直接更新第一格
        #endif
        #ifndef RES_UI_HIDE_2
        static uiText uiRes2Text = 0; // 兼容 PhantomOrbit 直接更新第二格
        #endif
        #ifndef RES_UI_HIDE_3
        static uiText uiRes3Text = 0; // 兼容 PhantomOrbit 直接更新第三格
        #endif

        static uiText goldText = 0; // 复用的金币飘字
        static baseanim goldAnim = 0; // 金币位移与渐隐动画
        static uiText crystalText = 0; // 复用的结晶飘字
        static baseanim crystalAnim = 0; // 结晶位移与渐隐动画
        static uiText expText = 0; // 复用的经验飘字
        static baseanim expAnim = 0; // 经验位移与渐隐动画

        // 在 0 秒初始化前同步调用，移走原生整栏并保留控制台槽框。
        static method hideNativeBar() -> boolean {
            integer bar;
            if (barHidden) { return true; }
            bar = DzSimpleFrameFindByName("ResourceBarFrame", 0);
            if (bar == 0) { return false; }
            DzFrameClearAllPoints(bar);
            DzFrameSetPoint(bar, ANCHOR_TOPRIGHT, DzGetGameUI(), ANCHOR_TOPRIGHT, 0, 2);
            barHidden = true;
            return true;
        }

        // 在 0 秒初始化前同步调用，只移走第四格维修费用，保留原生前三格。
        static method hideNativeUpkeep() -> boolean {
            integer upkeep;
            if (barHidden || upkeepHidden) { return true; }
            upkeep = DzSimpleFontStringFindByName("ResourceBarUpkeepText", 0);
            if (upkeep == 0) { return false; }
            DzFrameClearAllPoints(upkeep);
            DzFrameSetPoint(upkeep, ANCHOR_TOPRIGHT, DzGetGameUI(), ANCHOR_TOPRIGHT, 0, 2);
            upkeepHidden = true;
            return true;
        }

        // 取指定槽位的按钮帧，第四格和未创建的按钮返回 0。
        static method getButtonFrame(integer pos) -> integer {
            if (pos < 1 || pos > 3 || buttons[pos] == 0) { return 0; }
            return buttons[pos].ui;
        }

        // 取指定槽位的文字帧，未创建时返回 0。
        static method getTextFrame(integer pos) -> integer {
            if (pos < 1 || pos > 4 || labels[pos] == 0) { return 0; }
            return labels[pos].ui;
        }

        // 同步注册指定槽位的进入回调，悬停时在本地执行。
        static method onEnter(integer pos, code func) {
            if (pos < 1 || pos > 3) { return; }
            if (enterEvents[pos] == null) { enterEvents[pos] = CreateTrigger(); }
            TriggerAddCondition(enterEvents[pos], Condition(func));
        }

        // 同步注册指定槽位的离开回调，移出时在本地执行。
        static method onLeave(integer pos, code func) {
            if (pos < 1 || pos > 3) { return; }
            if (leaveEvents[pos] == null) { leaveEvents[pos] = CreateTrigger(); }
            TriggerAddCondition(leaveEvents[pos], Condition(func));
        }

        // 更新指定玩家的本地文字，控件创建前的写入保留到 0 秒。
        static method setText(player p, integer pos, string text) {
            if (p != GetLocalPlayer() || pos < 1 || pos > 4) { return; }
            if (labels[pos] == 0) { pendingText[pos] = text; }
            else { labels[pos].setText(text); }
        }

        // 本地金币飘字从第一格底边下方 0.015 处上移 0.01 并渐隐，禁用该格时以屏幕中心为参照。
        static method showGoldText(player p, string content) {
            if (GetLocalPlayer() != p) {
                return;
            }

            if (goldText == 0) {
                goldText = uiText.create(DzGetGameUI())
                    .setPoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, 0.0, 0.0)
                    .setFontSize(2)
                    .setText("");
            }

            if (goldAnim == 0) {
                if (goldText == 0) { return; }
                goldAnim = baseanim.create(goldText.ui);
                if (goldAnim == 0) { return; }
            }

            goldText.setText(content);
            DzFrameShow(goldText.ui, true);

            #ifndef RES_UI_HIDE_1
            if (buttons[1] != 0) {
                goldAnim.addMove(buttons[1].ui, -0.015, 0.01, 40, 90.0, ANCHOR_BOTTOM, ANCHOR_BOTTOM);
            }
            #else
            goldAnim.addMove(DzGetGameUI(), -0.01, 0.01, 40, 90.0, ANCHOR_CENTER, ANCHOR_CENTER);
            #endif
            goldAnim.addAlpha(255, 0, 40);
        }

        // 本地结晶飘字从第三格下方向上渐隐，与金币和经验共用动画计时器。
        static method showCrystalText(player p, string content) {
            if (GetLocalPlayer() != p) { return; }
            if (crystalText == 0) {
                crystalText = uiText.create(DzGetGameUI()).setFontSize(2).setText("");
            }
            if (crystalAnim == 0) {
                if (crystalText == 0) { return; }
                crystalAnim = baseanim.create(crystalText.ui);
                if (crystalAnim == 0) { return; }
            }
            crystalText.setText(content);
            DzFrameShow(crystalText.ui, true);
            #ifndef RES_UI_HIDE_3
            if (buttons[3] != 0) {
                crystalAnim.addMove(buttons[3].ui, -0.015, 0.01, 40, 90.0, ANCHOR_BOTTOM, ANCHOR_BOTTOM);
            }
            #else
            crystalAnim.addAbsMove(ANCHOR_CENTER, RES3_X, RES_Y, RES3_X, RES_Y + 0.01, 40);
            #endif
            crystalAnim.addAlpha(255, 0, 40);
        }

        // 本地经验飘字从 (0.47, 0.105) 上移到 (0.47, 0.115)，40 帧内渐隐。
        static method showExpText(player p, string content) {
            if (GetLocalPlayer() != p) {
                return;
            }

            if (expText == 0) {
                expText = uiText.create(DzGetGameUI())
                    .setAbsPoint(ANCHOR_CENTER, 0.45, 0.15)
                    .setFontSize(2)
                    .setText("");
            }

            if (expAnim == 0) {
                if (expText == 0) { return; }
                expAnim = baseanim.create(expText.ui);
                if (expAnim == 0) { return; }
            }

            expText.setText(content);
            DzFrameShow(expText.ui, true);

            expAnim.addAbsMove(ANCHOR_CENTER, 0.47, 0.105, 0.47, 0.115, 40);
            expAnim.addAlpha(255, 0, 40);
        }

        // 创建透明按钮和资源图文，图标与数值均由按钮统一接收鼠标事件。
        private static method createSlot(integer pos, real x, string texture) {
            uiImage icon;
            integer frame;
            if (!barHidden) {
                uiImage.create(DzGetGameUI()).setSize(RES_WIDTH, RES_HEIGHT).setAbsPoint(ANCHOR_BOTTOMLEFT, x, RES_Y).setTexture("ui\\image\\black.blp");
            }
            buttons[pos] = uiBtn.createBlank(DzGetGameUI()).setSize(RES_WIDTH, RES_HEIGHT)
                .setAbsPoint(ANCHOR_BOTTOMLEFT, x, RES_Y);
            frame = buttons[pos].ui;
            uiHashTable(frame).eventdata.bind(pos);
            buttons[pos].spEnter(uiEvent.ResourceEnter).spLeave(uiEvent.ResourceLeave);
            icon = uiImage.create(frame).exReSize(RES_ICON_SIZE, RES_ICON_SIZE)
                .setPoint(ANCHOR_LEFT, frame, ANCHOR_LEFT, 0.002, 0).setTexture(texture);
            if (pendingText[pos] == null || pendingText[pos] == "") { pendingText[pos] = "0"; }
            labels[pos] = uiText.create(frame).setPoint(ANCHOR_RIGHT, frame, ANCHOR_RIGHT, -0.005, 0)
                .setFontSize(2).setText(pendingText[pos]);
            DzFrameSetIgnoreTrackEvents(icon.ui, true);
            DzFrameSetIgnoreTrackEvents(labels[pos].ui, true);
            pendingText[pos] = null;
        }

        // 0 秒创建启用的槽位，回填预写文本并释放一次性触发器。
        private static method initSlots() {
            #ifndef RES_UI_HIDE_1
            static if (LIBRARY_DIY_RES__DiyResUIGold) {
                createSlot(1, RES1_X, DIY_RES_UI_GOLD_STRING);
            } else {
                createSlot(1, RES1_X, "UI\\Feedback\\Resources\\ResourceGold.blp");
            }
            uiRes1Text = labels[1];
            #endif
            #ifndef RES_UI_HIDE_2
            static if (LIBRARY_DiyResUILumber) {
                createSlot(2, RES2_X, DIY_RES_UI_LUMBER_STRING);
            } else {
                createSlot(2, RES2_X, "UI\\Feedback\\Resources\\ResourceLumber.blp");
            }
            uiRes2Text = labels[2];
            #endif
            #ifndef RES_UI_HIDE_3
            static if (LIBRARY_DiyResUISupply) {
                createSlot(3, RES3_X, DIY_RES_UI_SUPPLY_STRING);
            } else {
                createSlot(3, RES3_X, "UI\\Feedback\\Resources\\ResourceSupply.blp");
            }
            uiRes3Text = labels[3];
            #endif
            if (barHidden || upkeepHidden) {
                if (pendingText[4] == null) { pendingText[4] = ""; }
                labels[4] = uiText.create(DzGetGameUI()).setAbsPoint(ANCHOR_CENTER, 0.759, RES_Y + RES_HEIGHT * 0.5)
                    .setFontSize(3).setText(pendingText[4]);
                pendingText[4] = null;
                DzFrameSetIgnoreTrackEvents(labels[4].ui, true);
            }
            DestroyTrigger(GetTriggeringTrigger());
        }

        // 同步注册一次性初始化，供地图在按钮创建前选择接管方式。
        static method onInit() {
            trigger tr = CreateTrigger();
            TriggerRegisterTimerEventSingle(tr, 0.0);
            TriggerAddCondition(tr, Condition(function thistype.initSlots));
            tr = null;
        }
    }
}
//! endzinc
#endif
