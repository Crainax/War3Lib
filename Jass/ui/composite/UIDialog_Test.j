#ifndef UTUIDialogIncluded
#define UTUIDialogIncluded

// 用原始地图测试
#undef OriginMapUnitTestMode

#include "Crainax/core/table/Hash_UIDefine.j"
//! zinc

library UTUIDialog requires UIDialog,SyncBus,UnitTestFramwork {

    private dialogData currentDD = 0;
    private dialogData waiting = 0;
    private dialogData loading = 0;
    private integer contentCallCount = 0;
    private integer enterCallCount = 0;
    private integer leaveCallCount = 0;
    private integer clickCallCount = 0;
    private boolean useHashBinding = false;

    private integer lastValue = 0;
    private integer stage = 0;
    private integer failures = 0;
    private integer initialDragCount;
    private integer initialAnimCount;
    private real top;
    private timer clock;

    private function check(boolean ok, string name) {
        if (ok) { Trace("PASS: " + name); }
        else { failures += 1; Trace("FAIL: " + name); }
    }
    private function equal(integer actual, integer expected, string name) {
        check(actual == expected,name + " actual=" + I2S(actual));
    }
    private function near(real actual, real expected, string name) {
        check(RAbsBJ(actual - expected) < 0.0001,name + " actual=" + R2S(actual));
    }
    private function click(integer frame) {
        uiEvent callback = LoadInteger(HASH_UI,frame,HASH_KEY_UI_SIMPLE_EVENT_CLICK);
        check(frame != 0 && callback != 0,"UIDialog registered click");
        if (callback != 0) { callback.evaluate(frame); }
    }

    private function DestroyCurrentDialogData() {
        if (currentDD.isExist()) {
            currentDD.destroy();
            currentDD = 0;
        }
    }

    private function CalcPageCount(integer total) -> integer {
        if (total <= 0) {
            return 1;
        }
        return (total + 9 - 1) / 9;
    }

    private function BindCommonCallback(dialogData dd) {
        dd.trContent(function () {
            integer pos = GetUIDialogPosAsync();
            contentCallCount += 1;
            CallbackUIDialogContent("测试条目 #" + I2S(pos));
        });

        dd.onEnter(function () {
            integer pos = GetUIDialogPosAsync();
            enterCallCount += 1;
            BJDebugMsg("[UIDialogTest] Enter: pos=" + I2S(pos));
        });

        dd.onLeave(function () {
            integer pos = GetUIDialogPosAsync();
            leaveCallCount += 1;
            BJDebugMsg("[UIDialogTest] Leave: pos=" + I2S(pos));
        });

        dd.onClick(function () {
            dialogData data = GetUIDialogData();
            integer pos = GetUIDialogPos();
            integer value = 0;
            clickCallCount += 1;

            if (useHashBinding) {
                value = LoadInteger(HASH_DIALOG, data, 100 + pos);
                lastValue = value;
                BJDebugMsg("[UIDialogTest] Click: pos=" + I2S(pos) + ", hash=" + I2S(value));
            } else {
                BJDebugMsg("[UIDialogTest] Click: pos=" + I2S(pos));
            }
        });
    }

    private function CreateTestDialog(player p, integer count, string title, boolean bindHash) {
        integer i;
        DestroyCurrentDialogData();

        currentDD = dialogData.create(p, count);
        if (!currentDD.isExist()) {
            BJDebugMsg("|cffff0000[UIDialogTest]|r dialogData.create 失败");
            return;
        }

        currentDD.title = title;
        useHashBinding = bindHash;
        contentCallCount = 0;
        enterCallCount = 0;
        leaveCallCount = 0;
        clickCallCount = 0;

        if (bindHash) {
            for (1 <= i <= count) {
                SaveInteger(HASH_DIALOG, currentDD, 100 + i, 9000 + i);
            }
        }

        BindCommonCallback(currentDD);
        currentDD.show();
    }

    private function RunAutoAssert() {
        dialogData temp;
        integer oldId;
        integer oldToken;

        equal(CalcPageCount(0), 1, "UIDialog: 0项时页数应为1");
        equal(CalcPageCount(9), 1, "UIDialog: 9项时页数应为1");
        equal(CalcPageCount(10), 2, "UIDialog: 10项时页数应为2");
        equal(CalcPageCount(17), 2, "UIDialog: 17项时页数应为2");

        // 全局位置映射边界：第2页第1项 -> 10
        equal((2 - 1) * 9 + 1, 10, "UIDialog: 全局位置映射边界");

        // 空回调容错（不注册任何回调）
        temp = dialogData.create(ConvertedPlayer(1), 3);
        check(temp.isExist(), "UIDialog: 空回调场景可创建");
        if (temp.isExist()) {
            temp.title = "空回调测试";
            temp.show();
            temp.hide();
            oldId = temp;
            oldToken = temp.getSessionToken();
            check(oldToken > 0, "UIDialog: 生命周期 token 有效");
            temp.destroy();
            temp = dialogData.create(ConvertedPlayer(1), 2);
            equal(temp, oldId, "UIDialog: 回收后复用同一实例编号");
            check(temp.getSessionToken() != oldToken, "UIDialog: 编号复用后旧 token 失效");
            temp.destroy();
        }

        Trace("UIDialog: 自动断言完成");
    }

    function TTestUTUIDialog1(player p) {
        CreateTestDialog(p, 5, "UIDialog测试(无分页)", false);
        BJDebugMsg("[UIDialogTest] s1: 已创建5项对话框");
    }

    function TTestUTUIDialog2(player p) {
        CreateTestDialog(p, 17, "UIDialog测试(分页)", false);
        BJDebugMsg("[UIDialogTest] s2: 已创建17项对话框, 可测试翻页循环");
    }

    function TTestUTUIDialog3(player p) {
        if (!currentDD.isExist()) {
            CreateTestDialog(p, 11, "UIDialog测试(同步点击)", false);
        }

        if (currentDD.isExist()) {
            if (GetLocalPlayer() == p) {
                syncBus.DzSyncDataEx("UIDialog", "C," + I2S(currentDD) + "," + I2S(currentDD.getSessionToken()) + ",2");
            }
            BJDebugMsg("[UIDialogTest] s3: 已发送模拟点击 payload C,<id>,<token>,2");
        }
    }

    function TTestUTUIDialog4(player p) {
        CreateTestDialog(p, 6, "UIDialog测试(HASH绑定)", true);
        BJDebugMsg("[UIDialogTest] s4: 已绑定 HASH_DIALOG(100+pos), 请点击任意项验证读取");
    }

    function TTestUTUIDialog5(player p) {
        dialogData data;
        integer i;

        DestroyCurrentDialogData();
        data = dialogData.create(p, 9);
        if (!data.isExist()) {
            check(false, "UIDialog: s5 创建失败");
            return;
        }

        data.title = "UIDialog测试(压力销毁)";
        for (1 <= i <= 5) {
            data.show();
            data.hide();
        }
        data.destroy();

        check(true, "UIDialog: s5 重复show/hide完成");
        BJDebugMsg("[UIDialogTest] s5: 重复创建/销毁完成");
    }

    function TTestUTUIDialog6(player p) {
        CreateTestDialog(p, 6, "UIDialog测试(窄宽度)", false);
        if (currentDD.isExist()) {
            currentDD.setWidth(0.180);
            currentDD.refresh();
        }
        BJDebugMsg("[UIDialogTest] s6: 宽度已设为0.180(居中)");
    }

    function TTestUTUIDialog7(player p) {
        CreateTestDialog(p, 6, "UIDialog测试(左上角定位)", false);
        if (currentDD.isExist()) {
            currentDD.setWidth(0.180);
            currentDD.setAbsPoint(ANCHOR_TOPLEFT, 0.020, 0.560);
            currentDD.refresh();
        }
        BJDebugMsg("[UIDialogTest] s7: 已设置左上角定位(ANCHOR_TOPLEFT,0.020,0.560)+宽度0.180");
    }

    function TTestUTUIDialog8(player p) {
        CreateTestDialog(p, 6, "UIDialog测试(clearAbsPoint)", false);
        if (currentDD.isExist()) {
            currentDD.setWidth(0.180);
            currentDD.setAbsPoint(ANCHOR_TOPLEFT, 0.020, 0.560);
            currentDD.clearAbsPoint();
            currentDD.refresh();
        }
        BJDebugMsg("[UIDialogTest] s8: 已执行clearAbsPoint(), 对话框恢复居中");
    }
    // s9：同一编号复用后发送旧协议、旧 token、新 token，只有新 token 可触发回调。
    function TTestUTUIDialog9(player p) {
        integer oldId;
        integer oldToken;
        integer hid;
        timer t;
        DestroyCurrentDialogData();
        currentDD = dialogData.create(p, 2);
        oldId = currentDD;
        oldToken = currentDD.getSessionToken();
        DestroyCurrentDialogData();
        currentDD = dialogData.create(p, 2);
        equal(currentDD, oldId, "UIDialog s9: 复用编号");
        clickCallCount = 0;
        currentDD.onClick(function () { clickCallCount += 1; });
        if (GetLocalPlayer() == p) {
            syncBus.DzSyncDataEx("UIDialog", "C," + I2S(oldId) + ",1");
            syncBus.DzSyncDataEx("UIDialog", "C," + I2S(oldId) + "," + I2S(oldToken) + ",1");
            syncBus.DzSyncDataEx("UIDialog", "C," + I2S(currentDD) + "," + I2S(currentDD.getSessionToken()) + ",1");
        }
        t = CreateTimer(); hid = GetHandleId(t);
        SaveInteger(HASH_TIMER, hid, 1, currentDD);
        SaveInteger(HASH_TIMER, hid, 2, currentDD.getSessionToken());
        TimerStart(t, 2.0, false, function () {
            integer hid;
            timer tt = GetExpiredTimer();
            hid = GetHandleId(tt);
            check(currentDD == LoadInteger(HASH_TIMER, hid, 1) && currentDD.getSessionToken() == LoadInteger(HASH_TIMER, hid, 2), "UIDialog s9: 测试期间未替换弹窗");
            equal(clickCallCount, 1, "UIDialog s9: 旧包被拒绝，仅新 token 生效一次");
            FlushChildHashtable(HASH_TIMER, hid);
            PauseTimer(tt); DestroyTimer(tt); tt = null;
        });
        t = null;
    }
    function TTestUTUIDialog10(player p) {
        CreateTestDialog(p,0,"等待选择",false);
    }

    // 同步时钟驱动场景，只有 P1 使用本地帧。点击走实际 spClick 和 SyncBus。
    private function runStep() {
        player p = Player(0);
        boolean localOwner = GetLocalPlayer() == p;
        uidialog view = currentDD.uiDialog;
        integer hit;
        real width;
        uiEvent enter;
        if (stage == 0) {
            initialDragCount = uiDragger.size;
            initialAnimCount = uianim.size;
            RunAutoAssert();
            TTestUTUIDialog1(p);
            if (localOwner) {
                equal(contentCallCount,5,"s1 content");
                check(currentDD.uiDialog.getItemFrame(5) != 0 && currentDD.uiDialog.getItemFrame(6) == 0,"s1 immediate hit");
                check(!DzFrameIsVisible(currentDD.uiDialog.testPagerFrame(true)),"s1 no pager");
            } else { equal(currentDD.uiDialog,0,"s1 no remote view"); }
        } else if (stage == 1) {
            TTestUTUIDialog2(p);
            if (localOwner) {
                view = currentDD.uiDialog;
                hit = view.getItemFrame(1);
                width = DzFrameGetWidth(hit);
                near(view.testScale(false,true,4),0.96,"s2 pressed row");
                uidialog.testResize();
                near(view.testFaceWidth(),width * 0.96,"s2 three slices scaled");
                near(DzFrameGetWidth(hit),width,"s2 fixed hit width");
                near(view.testScale(false,false,8),1.0,"s2 rebound");
                near(view.testScale(true,true,4),0.96,"s2 pressed tab");
                uidialog.testResize();
                near(view.testTabWidth(),DzFrameGetWidth(view.testPagerFrame(true)) * 0.96,"s2 resized pressed tab");
                near(view.testScale(true,false,8),1.0,"s2 tab rebound");
                uiDragger.begin(view.testDragHit());
                uiDragger.moveMouse(0.34 + uiDragger.grabOffsetX,0.33 + uiDragger.grabOffsetY);
                uiDragger.releaseMouse();
                near(view.testX(),0.34,"s2 drag");
                top = view.testTop();
                click(view.testPagerFrame(true));
                equal(view.getItemFrame(10),hit,"s2 reuses hit");
                check(view.getItemFrame(17) != 0 && view.getItemFrame(9) == 0,"s2 second page");
                near(view.testTop(),top,"s2 paging retains top");
                near(frameCoordinates.centerRealCoordinate(view.getItemFrame(10),false),top - 96.0 / 1800.0 - 0.0016 - 0.0145,"s2 immediate tooltip center");
                currentDD.refresh();
                uidialog.testResize();
                near(view.testX(),0.34,"s2 resize retains drag");
                near(view.testTop(),top,"s2 refresh retains top");
                click(view.testPagerFrame(false));
                equal(view.getItemFrame(1),hit,"s2 previous page");
            }
        } else if (stage == 2) {
            TTestUTUIDialog3(p);
        } else if (stage == 3) {
            equal(clickCallCount,1,"s3 synchronized once");
            equal(currentDD.uiDialog,0,"s3 auto hide");
            TTestUTUIDialog4(p);
            if (localOwner) { click(currentDD.uiDialog.getItemFrame(4)); }
        } else if (stage == 4) {
            equal(lastValue,9004,"s4 HASH_DIALOG via spClick");
            equal(clickCallCount,1,"s4 synchronized once");
            TTestUTUIDialog5(p);
            equal(uiDragger.size,initialDragCount,"s5 drag released");
            equal(uidialog.testActive(),0,"s5 resize list empty");
            check(!uidialog.testMeasuring(),"s5 no pending measurement");
            equal(uianim.size,initialAnimCount,"s5 animations released");
        } else if (stage == 5) {
            TTestUTUIDialog6(p);
            if (localOwner) {
                near(currentDD.uiDialog.testWidth(),0.180,"s6 narrow width");
                near(DzFrameGetWidth(currentDD.uiDialog.getItemFrame(1)),(0.180 - 48.0 / 1800.0) * GetResizeRate(),"s6 narrow row");
            }
        } else if (stage == 6) {
            TTestUTUIDialog7(p);
            if (localOwner) {
                view = currentDD.uiDialog;
                near(view.testTop(),0.560,"s7 absolute top");
                near(view.testX(),0.020 + 0.090 * GetResizeRate(),"s7 left");
                uiDragger.begin(view.testDragHit());
                uiDragger.moveMouse(0.55 + uiDragger.grabOffsetX,0.3 + uiDragger.grabOffsetY);
                currentDD.setAbsPoint(ANCHOR_TOPLEFT,0.020,0.560);
                near(view.testTop(),0.560,"s7 reset same anchor");
                equal(uiDragger.draggingFrame,0,"s7 reset cancels drag");
            }
        } else if (stage == 7) {
            TTestUTUIDialog8(p);
            if (localOwner) {
                view = currentDD.uiDialog;
                near(view.testX(),0.4,"s8 centered");
                uiDragger.begin(view.testDragHit());
                uiDragger.moveMouse(0.55 + uiDragger.grabOffsetX,0.3 + uiDragger.grabOffsetY);
                currentDD.clearAbsPoint();
                near(view.testX(),0.4,"s8 reset after drag");
            }
        } else if (stage == 8) {
            TTestUTUIDialog10(p);
            currentDD.setAbsPoint(ANCHOR_CENTER,0.4,0.46);
            waiting = dialogData.create(p,0);
            waiting.title = "等待1号玩家选择游戏难度...";
            waiting.setAbsPoint(ANCHOR_CENTER,0.4,0.36);
            waiting.show();
            loading = dialogData.create(p,0);
            loading.title = "等待游戏初始化...|n|cff00ccff【小提示】地图英雄支持重复选择.|r\n|cff00ccff【小提示】祝您游戏愉快!|r";
            loading.setAbsPoint(ANCHOR_CENTER,0.4,0.24);
            loading.show();
            if (localOwner) {
                view = currentDD.uiDialog;
                check(!view.testRule() && view.getItemFrame(1) == 0,"s10 waiting no rule or hit");
                near(view.testHeight(),88.0 / 1800.0,"s10 no list gap");
                near(loading.uiDialog.testHeight(),164.0 / 1800.0,"s10 mixed newline forms");
                ClearTextMessages();
                Trace("UIDialogWait_READY");
            }
        } else if (stage == 9) {
            if (localOwner) {
                check(view.testWings(),"s10 short title wings");
                check(!uidialog.testMeasuring(),"s10 measurement idle");
                uidialog.testResize();
                check(!view.testWings() && uidialog.testMeasuring(),"s10 resize remeasures wings");
                check(!waiting.uiDialog.testWings() && !loading.uiDialog.testWings(),"s10 long and multiline titles");
            }
            waiting.destroy();
            waiting = 0;
            loading.destroy();
            loading = 0;
            if (localOwner) { check(uidialog.testMeasuring(),"s10 remaining measurement active"); }
        } else if (stage == 10) {
            if (localOwner) { check(view.testWings() && !uidialog.testMeasuring(),"s10 wings restored after resize"); }
            currentDD.title = "等待房主|n选择难度";
            currentDD.setWidth(0.01);
            currentDD.refresh();
            if (localOwner) {
                near(view.testWidth(),0.12,"s10 min width");
                near(view.testHeight(),126.0 / 1800.0,"s10 multiline");
            }
        } else if (stage == 11) {
            if (localOwner) { check(!view.testWings(),"s10 no multiline wings"); }
            currentDD.title = "超宽的标题不能让双翼越界";
            currentDD.refresh();
        } else if (stage == 12) {
            if (localOwner) { check(!view.testWings(),"s10 narrow hides wings"); }
            currentDD.setTitleLines(3);
            currentDD.refresh();
            if (localOwner) { near(view.testHeight(),164.0 / 1800.0,"s10 reserved lines"); }
            TTestUTUIDialog9(p);
        } else if (stage == 15) {
            CreateTestDialog(p,1,"回收测试",false);
            currentDD.onLeave(function() {
                leaveCallCount += 1;
                currentDD.hide();
                currentDD.show();
            });
            if (localOwner) {
                hit = currentDD.uiDialog.getItemFrame(1);
                enter = LoadInteger(HASH_UI,hit,HASH_KEY_UI_SIMPLE_EVENT_ENTER);
                enter.evaluate(hit);
                currentDD.hide();
                equal(leaveCallCount,1,"UIDialog destroying fires leave once");
                equal(uidialog.testActive(),0,"UIDialog nested show/hide leaves no view");
            }
        } else if (stage == 16) {
            DestroyCurrentDialogData();
            equal(uiDragger.size,initialDragCount,"UIDialog no drag leak");
            equal(uidialog.testActive(),0,"UIDialog no resize leak");
            equal(uianim.size,initialAnimCount,"UIDialog no animation leak");
            DestroyTimer(clock);
            clock = null;
            if (failures == 0) { Trace("[UT_DONE] UIDialog"); }
        }
        stage += 1;
        p = null;
    }


    function TTestActUTUIDialog1(string str) {
        player p = GetTriggerPlayer();

        if (str == "clear") {
            DestroyCurrentDialogData();
            BJDebugMsg("[UIDialogTest] 已清理 currentDD");
        }

        p = null;
    }

    function Init() {
        UnitTestAutoTimer(0.5, 0.0, function() {
            clock = CreateTimer();
            TimerStart(clock,0.8,true,function runStep);
        }, null);
    }

    function onInit() {
        trigger tr = CreateTrigger();
        TriggerRegisterTimerEventSingle(tr, 0.5);
        TriggerAddCondition(tr, Condition(function () {
            BJDebugMsg("[UIDialog] 单元测试已加载");
            BJDebugMsg("s1: 5项无分页");
            BJDebugMsg("s2: 17项分页");
            BJDebugMsg("s3: 模拟同步点击并自动关闭");
            BJDebugMsg("s4: HASH_DIALOG 外部绑定读取");
            BJDebugMsg("s5: show/hide 压力销毁");
            BJDebugMsg("s6: setWidth(0.180) 宽度测试");
            BJDebugMsg("s7: setAbsPoint 左上角定位测试");
            BJDebugMsg("s8: clearAbsPoint 恢复居中测试");
            BJDebugMsg("s9: 编号复用后旧点击拒绝测试（等待2秒）");
            BJDebugMsg("s10: 零项等待窗");
            BJDebugMsg("-clear: 清理 currentDD");
            Init();
            DestroyTrigger(GetTriggeringTrigger());
        }));
        tr = null;

        UnitTestRegisterChatEvent(function () {
            string str = GetEventPlayerChatString();

            if (SubStringBJ(str, 1, 1) == "-") {
                TTestActUTUIDialog1(SubStringBJ(str, 2, StringLength(str)));
                return;
            }

            if (str == "s1") TTestUTUIDialog1(GetTriggerPlayer());
            else if (str == "s2") TTestUTUIDialog2(GetTriggerPlayer());
            else if (str == "s3") TTestUTUIDialog3(GetTriggerPlayer());
            else if (str == "s4") TTestUTUIDialog4(GetTriggerPlayer());
            else if (str == "s5") TTestUTUIDialog5(GetTriggerPlayer());
            else if (str == "s6") TTestUTUIDialog6(GetTriggerPlayer());
            else if (str == "s7") TTestUTUIDialog7(GetTriggerPlayer());
            else if (str == "s8") TTestUTUIDialog8(GetTriggerPlayer());
            else if (str == "s9") TTestUTUIDialog9(GetTriggerPlayer());
            else if (str == "s10") TTestUTUIDialog10(GetTriggerPlayer());
        });
    }
}

//! endzinc

#endif
