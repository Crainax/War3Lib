#ifndef UTNativeMenuIncluded
#define UTNativeMenuIncluded
#undef OriginMapUnitTestMode
//! zinc
library UTNativeMenu {
    private string rootName[];
    private string closeName[];
    private integer slot = 0;
    private integer phase = 0;
    private integer ticksLeft = 36;
    private integer mode = 0;
    private integer misses = 0;
    private boolean moved = false;
    private boolean needMove = false;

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
                    if (misses == 0) Trace("[UT_DONE] native_menu"); else Trace("FAIL: missing panel transitions=" + I2S(misses));
                    return;
                }
            }
        }
        phase = ModuloInteger(phase + 1, 3);
    }

    function onInit() {
        quest q = CreateQuest();
        QuestSetTitle(q, "F9 test");
        QuestSetDiscovered(q, true);
        QuestSetEnabled(q, true);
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
            if (cmd == "-f9") openMenu(0);
            if (cmd == "-f10") openMenu(1);
            if (cmd == "-f11") openMenu(2);
            if (cmd == "-f12") openMenu(3);
        });
        BJDebugMsg("按钮栏 -hide / -move / -show；面板 -f9 至 -f12");
        if (GetPlayerSlotState(Player(1)) == PLAYER_SLOT_STATE_PLAYING && GetPlayerController(Player(1)) == MAP_CONTROL_USER) {
            TimerStart(CreateTimer(), 0.7, true, function() {
                if (phase < 3) tick();
                ticksLeft -= 1;
                if (ticksLeft == 0) DestroyTimer(GetExpiredTimer());
            });
        } else {
            TimerStart(CreateTimer(), 2.0, false, function() { if (layout(1)) Trace("PASS: four upper buttons resolved BAR_HIDDEN_READY"); DestroyTimer(GetExpiredTimer()); });
        }
    }
}
//! endzinc
#endif
