/*
 * 顶部资源栏回归。验证原生栏接管、0 秒前后写入、按钮事件和提示定位。
 * 自动调用真实注册的帧回调，s2 至 s4 可手动查看三种奖励飘字。
 */
#ifndef UTResUIIncluded
#define UTResUIIncluded
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode
#include "Crainax/core/table/Hash_UIDefine.j"
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
library UTResUI requires ResUI, TooltipHub, UnitTestFramwork {
    private integer failures = 0; // 本端失败断言数
    private integer stage = 0; // 当前验证的资源格和收尾阶段
    private timer clock; // 等待提示布局稳定的分步计时器
    private tooltipV2 tip; // 当前会话借用的主提示卡

    // 记录本端断言，失败时阻止输出完成标记。
    private function check(boolean ok, string label) {
        if (ok) { Trace("PASS: resui " + label); }
        else { failures += 1; Trace("FAIL: resui " + label); }
    }

    // 调用按钮上已注册的悬停回调。
    private function invoke(integer pos, integer key) {
        integer frame = resUI.getButtonFrame(pos);
        uiEvent cb = LoadInteger(HASH_UI, frame, key);
        check(frame != 0 && cb != 0, "registered callback " + I2S(pos));
        if (frame != 0 && cb != 0) { cb.evaluate(frame); }
    }

    // 构造下方提示，第二格额外验证双卡间距。
    private function showTip(integer pos, string title) {
        integer frame = resUI.getButtonFrame(pos);
        if (tipUI.begin(frame)) {
            tip = tipUI.slot(0);
            if (tip != 0) { tip.layoutText(title, "", "资源提示在按钮下方展开。"); }
            if (pos == 2) { tipUI.slot(1).layoutTitle("副卡"); }
            tipUI.placeBelowFrame(frame);
            tipUI.commit();
        }
    }

    // 逐格检查位置、迟到的离开事件和最终归位。
    private function step() {
        integer frame;
        real right;
        stage += 1;
        if (stage <= 3) {
            frame = resUI.getButtonFrame(stage);
            check(tipUI.owns(frame) && tipUI.isNativeHidden(), "owner and native avoidance " + I2S(stage));
            check(tip != 0 && tip.isReady() && tip.isShown(), "deferred layout " + I2S(stage));
            if (tip != 0) {
                right = RMinBJ(0.79, frameCoordinates.centerRealCoordinate(frame,true) + tipUI.getWidth()*0.5);
                if (stage == 2) {
                    check(tipUI.testActiveSlot(1)!=0 && RAbsBJ(tipUI.getWidth()-tip.getWidth()-tipUI.testActiveSlot(1).getWidth()-0.012*tip.getScaleX())<0.0001,"preserve card gap");
                }
                check(RAbsBJ(DzFrameGetPointX(tip.getRoot(),ANCHOR_TOPRIGHT)-right) < 0.0001, "center or clamp");
                check(RAbsBJ(DzFrameGetPointY(tip.getRoot(),ANCHOR_TOPRIGHT)-0.576) < 0.0001, "below button");
            }
            if (stage < 3) {
                invoke(stage+1,HASH_KEY_UI_SIMPLE_EVENT_ENTER);
                invoke(stage,HASH_KEY_UI_SIMPLE_EVENT_LEAVE);
                check(tipUI.owns(resUI.getButtonFrame(stage+1)), "late leave ignored");
            } else {
                invoke(stage,HASH_KEY_UI_SIMPLE_EVENT_LEAVE);
            }
        } else {
            check(tipUI.getOwner()==0 && !tipUI.isNativeHidden(), "leave restores native");
            DestroyTimer(clock);
            clock = null;
            if (failures==0) { Trace("[UT_DONE] resui_bar"); }
        }
    }

    // 在控件创建前预写四格文字，再延时验证显示和事件。
    function onInit() {
        check(resUI.hideNativeUpkeep(), "hide standalone upkeep");
        check(resUI.hideNativeBar(), "move native bar");
        resUI.setText(GetLocalPlayer(),1,"11");
        resUI.setText(GetLocalPlayer(),2,"22");
        resUI.setText(GetLocalPlayer(),3,"33");
        resUI.setText(GetLocalPlayer(),4,"03分05秒");
        resUI.onEnter(1,function() { showTip(1,"金币"); });
        resUI.onEnter(2,function() { showTip(2,"木材"); });
        resUI.onEnter(3,function() { showTip(3,"结晶"); });
        resUI.onLeave(1,function() { tipUI.hideByOwner(resUI.getButtonFrame(1)); });
        resUI.onLeave(2,function() { tipUI.hideByOwner(resUI.getButtonFrame(2)); });
        resUI.onLeave(3,function() { tipUI.hideByOwner(resUI.getButtonFrame(3)); });
        UnitTestRegisterChatEvent(function() {
            string s = GetEventPlayerChatString();
            if (s=="s2") { resUI.showGoldText(GetTriggerPlayer(), "|cffffff00$+1000000"); }
            if (s=="s3") { resUI.showExpText(GetTriggerPlayer(), "|cff00a2ffExp+1000"); }
            if (s=="s4") { resUI.showCrystalText(GetTriggerPlayer(), "|cFF7DD3FC●+123.5|r"); }
        });
        UnitTestAutoTimer(1.0,0.0,function() {
            integer i;
            check(resUI.getButtonFrame(0)==0 && resUI.getButtonFrame(4)==0,"text-only fourth slot");
            for (1 <= i <= 3) {
                check(resUI.getTextFrame(i)!=0 && DzFrameGetText(resUI.getTextFrame(i))==I2S(i*11), "pre-init text "+I2S(i));
                resUI.setText(GetLocalPlayer(),i,I2S(i*100));
                check(resUI.getTextFrame(i)!=0 && DzFrameGetText(resUI.getTextFrame(i))==I2S(i*100), "text "+I2S(i));
            }
            check(resUI.getTextFrame(4)!=0 && DzFrameGetText(resUI.getTextFrame(4))=="03分05秒","fourth slot");
            if (tipUI.begin(resUI.getButtonFrame(1))) {
                tipUI.slot(0).layoutTitle("空参照帧");
                tipUI.placeBelowFrame(0);
                tipUI.commit();
                check(tipUI.getOwner()==0 && !tipUI.isNativeHidden(),"invalid target rejected immediately");
            }
            invoke(1,HASH_KEY_UI_SIMPLE_EVENT_ENTER);
            clock = CreateTimer();
            TimerStart(clock,0.7,true,function step);
        },null);
    }
}
//! endzinc
#endif
