#ifndef UTNativeMenuIncluded
#define UTNativeMenuIncluded
#undef OriginMapUnitTestMode
//! zinc
library UTNativeMenu requires PlayerUtils {
    private string rootName[];
    private string closeName[];
    private integer slot = 0;
    private integer phase = 0;
    private integer ticksLeft = 36;
    private integer mode = 0;
    private integer misses = 0;
    private boolean moved = false;
    private boolean needMove = false;
    private boolean clockTested = false;
    private boolean clockOk = false;

    private function b2s(boolean v) -> string {
        if (v) return "true";
        return "false";
    }

    // DzFrameGetAlpha(addr) 读取 *(int*)(addr + 0xAC)，故 DzGetGameUI() + 0x34C 对应 CGameUI + 0x3F8（原生时钟模型帧）。
    private function resolveClockFrame() -> integer {
        integer gameUI = DzGetGameUI();
        if (gameUI == 0) return 0;
        return DzFrameGetAlpha(gameUI + 0x34C);
    }

    private function setClockVisible(boolean show) -> boolean {
        integer clockFrame = resolveClockFrame();
        boolean visibleAfter;
        if (clockFrame == 0) {
            Trace("FAIL: missing TimeOfDayIndicator via DzFrameGetAlpha(DzGetGameUI()+0x34C)");
            return false;
        }
        DzFrameShow(clockFrame, show);
        visibleAfter = DzFrameIsVisible(clockFrame);
        Trace("CLOCK frame=" + I2S(clockFrame) + " setShow=" + b2s(show) + " visible=" + b2s(visibleAfter));
        return true;
    }

    private function testClockHide() -> boolean {
        integer clockFrame = resolveClockFrame();
        boolean initVisible;
        boolean hiddenVisible;
        boolean restoredVisible;
        boolean finalVisible;
        if (clockFrame == 0) {
            Trace("FAIL: missing TimeOfDayIndicator via DzFrameGetAlpha(DzGetGameUI()+0x34C)");
            return false;
        }
        initVisible = DzFrameIsVisible(clockFrame);
        DzFrameShow(clockFrame, false);
        hiddenVisible = DzFrameIsVisible(clockFrame);
        DzFrameShow(clockFrame, true);
        restoredVisible = DzFrameIsVisible(clockFrame);
        DzFrameShow(clockFrame, false);
        finalVisible = DzFrameIsVisible(clockFrame);

        Trace("CLOCK_TEST frame=" + I2S(clockFrame)
            + " init=" + b2s(initVisible)
            + " afterHide=" + b2s(hiddenVisible)
            + " afterShow=" + b2s(restoredVisible)
            + " finalHide=" + b2s(finalVisible));

        if (hiddenVisible) {
            Trace("FAIL: clock still visible after DzFrameShow(clock, false)");
            return false;
        }
        if (!restoredVisible) {
            Trace("FAIL: clock not visible after DzFrameShow(clock, true)");
            return false;
        }
        if (finalVisible) {
            Trace("FAIL: clock still visible after final hide");
            return false;
        }
        Trace("PASS: TimeOfDayIndicator hidden via DzFrameGetAlpha(DzGetGameUI()+0x34C) frame=" + I2S(clockFrame));
        return true;
    }

    private function layout(integer value) -> boolean {
        integer bar = DzSimpleFrameFindByName("UpperButtonBarFrame", 0);
        integer i = 0;
        integer b;
        if (bar == 0) { Trace("FAIL: missing UpperButtonBarFrame"); return false; }
        DzSimpleFrameShow(bar, value != 1);
        while (i < 4) {
            b = DzFrameGetUpperButtonBarButton(i);
            if (b == 0) { Trace("FAIL: missing upper button " + I2S(i)); return false; }
            if (value == 2 || moved) {
                DzFrameClearAllPoints(b);
                if (value == 2) DzFrameSetPoint(b, 4, DzGetGameUI(), 4, 0, 2);
                else if (i == 0) DzFrameSetPoint(b, 0, bar, 0, 0.002, 0);
                else DzFrameSetPoint(b, 3, DzFrameGetUpperButtonBarButton(i-1), 5, 0, 0);
            }
            i += 1;
        }
        moved = value == 2;
        Trace("BAR layout=" + I2S(value));
        // SimpleFrame 的实际显示状态通过同场景渲染图核对。
        return true;
    }

    private function shown(string name) -> boolean {
        integer f = DzFrameFindByName(name, 0);
        return f != 0 && DzFrameIsVisible(f);
    }

    private function visible(integer i) -> boolean {
        return shown(rootName[i]) || (i == 3 && shown("LogDialog"));
    }

    private function openMenu(integer i) {
        DzForceUiKeyboard(GetLocalPlayer(), 120 + i, 1);
        DzForceUiKeyboard(GetLocalPlayer(), 120 + i, 0);
    }

    private function tick() {
        boolean target = GetLocalPlayer() == Player(0);
        string close = closeName[slot];
        integer buttonFrame;
        if (!clockTested) {
            clockTested = true;
            clockOk = testClockHide();
        }
        if (phase == 0) {
            if (slot == 0 && !layout(mode)) { Trace("FAIL: bar state"); return; }
            if (visible(slot)) { Trace("FAIL: initially open " + rootName[slot]); return; }
            if (target) openMenu(slot);
        } else if (phase == 1) {
            if (visible(slot) != target) {
                if (target && mode == 1) {
                    needMove = true;
                    Trace("HIDDEN_KEY_BLOCKED " + rootName[slot]);
                } else { Trace("MISSED mode=" + I2S(mode) + " " + rootName[slot]); misses += 1; }
            } else if (target) {
                Trace("PASS: opened mode=" + I2S(mode) + " " + rootName[slot]);
                if (slot == 3 && shown("LogDialog")) close = "LogOkButton";
                buttonFrame = DzFrameFindByName(close, 0);
                if (buttonFrame == 0) { Trace("FAIL: missing " + close); return; }
                DzClickFrame(buttonFrame);
            }
        } else {
            if (visible(slot)) { Trace("FAIL: still open " + rootName[slot]); return; }
            slot += 1;
            if (slot == 4) {
                slot = 0;
                mode += 1;
                if (mode == 3 || (mode == 2 && !needMove)) {
                    phase = 3;
                    Trace("PASS: native menu cycle local=" + I2S(GetPlayerId(GetLocalPlayer())));
                    if (misses == 0 && clockOk) Trace("[UT_DONE] native_menu");
                    else Trace("FAIL: missing panel transitions=" + I2S(misses) + " clockOk=" + b2s(clockOk));
                    return;
                }
            }
        }
        phase = ModuloInteger(phase + 1, 3);
    }

    function onInit() {
        integer resources = DzSimpleFrameFindByName("ResourceBarFrame", 0);
        quest q = CreateQuest();
        if (resources == 0) {
            Trace("FAIL: missing ResourceBarFrame");
            q = null;
            return;
        }
        DzFrameClearAllPoints(resources);
        DzFrameSetPoint(resources, 2, DzGetGameUI(), 2, 0, 2);
        Trace("PASS: ResourceBarFrame relocated");
        QuestSetTitle(q, "F9 test");
        QuestSetDiscovered(q, true);
        QuestSetEnabled(q, true);
        q = null;
        rootName[0] = "QuestDialog"; closeName[0] = "QuestAcceptButton";
        rootName[1] = "EscMenuMainPanel"; closeName[1] = "ReturnButton";
        rootName[2] = "AllianceDialog"; closeName[2] = "AllianceCancelButton";
        rootName[3] = "ChatDialog"; closeName[3] = "ChatAcceptButton";
        UnitTestRegisterChatEvent(function() {
            string cmd = GetEventPlayerChatString();
            if (GetTriggerPlayer() != GetLocalPlayer()) return;
            if (cmd == "-hide") layout(1);
            if (cmd == "-move") layout(2);
            if (cmd == "-show") layout(0);
            if (cmd == "-chide") setClockVisible(false);
            if (cmd == "-cshow") setClockVisible(true);
            if (cmd == "-ctest") testClockHide();
            if (cmd == "-f9") openMenu(0);
            if (cmd == "-f10") openMenu(1);
            if (cmd == "-f11") openMenu(2);
            if (cmd == "-f12") openMenu(3);
        });
        BJDebugMsg("按钮栏 -hide / -move / -show；时钟 -chide / -cshow / -ctest；面板 -f9 至 -f12");
        if (IsOnlineUser(Player(1))) {
            TimerStart(CreateTimer(), 0.7, true, function() {
                if (phase < 3) tick();
                ticksLeft -= 1;
                if (ticksLeft == 0) DestroyTimer(GetExpiredTimer());
            });
        } else {
            TimerStart(CreateTimer(), 2.0, false, function() {
                boolean barOk;
                clockTested = true;
                clockOk = testClockHide();
                barOk = layout(1);
                if (barOk && clockOk) {
                    Trace("PASS: four upper buttons & clock resolved CLOCK_HIDDEN_READY BAR_HIDDEN_READY");
                } else {
                    Trace("FAIL: ready check barOk=" + b2s(barOk) + " clockOk=" + b2s(clockOk));
                }
                DestroyTimer(GetExpiredTimer());
            });
        }
    }
}
//! endzinc
#endif
