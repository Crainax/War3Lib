#ifndef UTNativeMenuIncluded
#define UTNativeMenuIncluded
#undef OriginMapUnitTestMode
//! zinc
library UTNativeMenu {
    // 虚拟键值 121、122、123 对应 F10、F11、F12。
    private string rootName[];
    private string closeName[];
    private integer slot = 0;
    private integer phase = 0;

    private function shown(string name) -> boolean {
        integer f = DzFrameFindByName(name, 0);
        return f != 0 && DzFrameIsVisible(f);
    }

    private function visible(integer i) -> boolean {
        return shown(rootName[i]) || (i == 2 && shown("LogDialog"));
    }

    private function openMenu(integer i) {
        DzForceUiKeyboard(GetLocalPlayer(), 121 + i, 1);
        DzForceUiKeyboard(GetLocalPlayer(), 121 + i, 0);
    }

    private function tick() {
        boolean target = GetLocalPlayer() == Player(0);
        string close = closeName[slot];
        integer buttonFrame;
        if (phase == 0) {
            if (visible(slot)) { Trace("FAIL: initially open " + rootName[slot]); return; }
            if (target) openMenu(slot);
        } else if (phase == 1) {
            if (visible(slot) != target) { Trace("FAIL: open state " + rootName[slot]); return; }
            if (target) {
                if (slot == 2 && shown("LogDialog")) close = "LogOkButton";
                buttonFrame = DzFrameFindByName(close, 0);
                if (buttonFrame == 0) { Trace("FAIL: missing " + close); return; }
                DzClickFrame(buttonFrame);
            }
        } else {
            if (visible(slot)) { Trace("FAIL: still open " + rootName[slot]); return; }
            Trace("PASS: native menu " + rootName[slot] + " player=" + I2S(GetPlayerId(GetLocalPlayer())));
            slot += 1;
            if (slot == 3) {
                DestroyTimer(GetExpiredTimer());
                Trace("[UT_DONE] native_menu");
                return;
            }
        }
        phase = ModuloInteger(phase + 1, 3);
    }

    function onInit() {
        rootName[0] = "EscMenuMainPanel"; closeName[0] = "ReturnButton";
        rootName[1] = "AllianceDialog"; closeName[1] = "AllianceCancelButton";
        rootName[2] = "ChatDialog"; closeName[2] = "ChatAcceptButton";
        UnitTestRegisterChatEvent(function() {
            string cmd = GetEventPlayerChatString();
            if (GetTriggerPlayer() != GetLocalPlayer()) return;
            if (cmd == "-f10") openMenu(0);
            if (cmd == "-f11") openMenu(1);
            if (cmd == "-f12") openMenu(2);
        });
        BJDebugMsg("输入 -f10 游戏菜单、-f11 盟友、-f12 消息记录");
        if (GetPlayerSlotState(Player(1)) == PLAYER_SLOT_STATE_PLAYING && GetPlayerController(Player(1)) == MAP_CONTROL_USER) {
            TimerStart(CreateTimer(), 1.0, true, function tick);
        }
    }
}
//! endzinc
#endif
