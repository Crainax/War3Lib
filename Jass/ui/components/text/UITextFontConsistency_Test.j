#ifndef UTUITextFontConsistencyIncluded
#define UTUITextFontConsistencyIncluded
#undef OriginMapUnitTestMode
#undef DzWriteLog
// 独立 vJASS/DZ 对照；取消 Lua 启动，避免把混合引擎当作纯 JASS 证据。
library UTUITextFontConsistency initializer Init requires UITextFontUnlock, UITextFontDzMemory, UnitTestFramwork
    globals
        private integer phase = 0
        private integer count = 0
        private integer serial = 0
        private integer array frames
        private string array lines
        private integer assertions = 0
        private boolean failed = false
        private string font = "Fonts\\FontConsistency.ttf"
    endglobals
    private function Log takes string message returns nothing
        set lines[count] = message
        set count = count + 1
    endfunction
    private function Check takes boolean ok, string message returns nothing
        set assertions = assertions + 1
        if not ok then
            set failed = true
            call Log("FAIL: " + message)
        endif
    endfunction
    private function Flush takes nothing returns nothing
        local integer i = 0
        call PreloadGenClear()
        call PreloadGenStart()
        loop
            exitwhen i == count
            call Preload(lines[i])
            set i = i + 1
        endloop
        call PreloadGenEnd("War3Lib\\logs\\FontConsistency-P" + I2S(GetPlayerId(GetLocalPlayer()) + 1) + ".log")
    endfunction
    private function Row takes integer index, integer mode, real size returns integer
        local integer f = DzCreateFrameByTagName("TEXT", "FontConsistency" + I2S(serial), DzGetGameUI(), "FontConsistency" + I2S(index), serial)
        call Check(f != 0, "TEXT allocation")
        set frames[serial] = f
        set serial = serial + 1
        if mode == 1 then
            call DzFrameSetFont(f, font, size, 0)
        elseif mode == 2 then
            call DzFrameSetFont(f, font, size, 1)
        elseif mode == 3 then
            call Check(UITextFontUnlockSet(f, font, size), "scoped unlock setter accepted")
        endif
        call DzFrameSetText(f, "智智智智智智智智智智智智智智智智智智智智智智智智")
        call DzFrameSetAbsolutePoint(f, 0, 0.085 + I2R(index - 1) * 0.39, 0.51 - I2R(mode) * 0.06)
        call DzFrameShow(f, true)
        return f
    endfunction
    private function Label takes integer index, integer row, string text returns nothing
        local integer f = DzCreateFrameByTagName("TEXT", "FontLabel" + I2S(serial), DzGetGameUI(), "FontConsistency1", serial)
        set frames[serial] = f
        set serial = serial + 1
        call DzFrameSetFont(f, font, 0.006, 0)
        call DzFrameSetText(f, text)
        call DzFrameSetAbsolutePoint(f, 0, 0.005 + I2R(index - 1) * 0.39, 0.51 - I2R(row) * 0.06)
    endfunction
    private function Step takes nothing returns nothing
        local integer i = 1
        local integer mode
        local integer f
        local integer baseline
        local integer big
        local real size
        local integer baseline_font
        loop
            exitwhen serial == 0
            set serial = serial - 1
            call DzDestroyFrame(frames[serial])
        endloop
        loop
            exitwhen i > 2
            if i == 1 then
                set size = 9.9 / 1300.0
            else
                set size = 0.011
            endif
            set mode = 0
            loop
                exitwhen mode > 3
                set f = Row(i, mode, size)
                call Check(DzFontPpem(f) > 0 and DzFrameGetWidth(f) > 0, "nonempty glyph metrics")
                if mode == 0 then
                    set baseline = DzFontPpem(f)
                    set baseline_font = DzFontRead32(DzFontRead32(f + 0x30) + 0x20)
                elseif mode == 1 or mode == 3 then
                    call Check(DzFontPpem(f) == baseline and DzFontRead32(DzFontRead32(f + 0x30) + 0x20) == baseline_font, "DZ flags=0 matches FDF")
                endif
                call Log("DZ_FONT_MATRIX phase=" + I2S(phase) + " mode=" + I2S(mode) + " size=" + R2SW(size, 0, 8) + " ppem=" + I2S(DzFontPpem(f)) + " font_object=" + I2S(DzFontRead32(DzFontRead32(f + 0x30) + 0x20)))
                set mode = mode + 1
            endloop
            set i = i + 1
        endloop
        set big = Row(1, 1, 0.041 + I2R(phase) * 0.002)
        call Check(DzFontPpem(big) == 32, "ordinary DZ cap remains 32")
        call Check(UITextFontUnlockSet(big, font, 0.042 + I2R(phase) * 0.002), "large scoped unlock accepted")
        call Check(DzFontPpem(big) > 32, "large scoped unlock grows ppem")
        call Log("DZ_FONT_CLAMP phase=" + I2S(phase) + " ppem=" + I2S(DzFontPpem(big)))
        call DzFrameShow(big, false)
        call Label(1, 0, "FDF")
        call Label(1, 1, "DZ 0")
        call Label(1, 2, "DZ 1")
        call Label(1, 3, "Unlock")
        call Label(2, 0, "FDF")
        call Label(2, 1, "DZ 0")
        call Label(2, 2, "DZ 1")
        call Label(2, 3, "Unlock")
        set phase = phase + 1
        if phase == 3 then
            if not failed then
                call Log("PASS: DZ font matrix assertions=" + I2S(assertions))
                call Log("[UT_DONE] dz_font_consistency")
            endif
            call DestroyTimer(GetExpiredTimer())
        endif
        call Flush()
    endfunction
    private function Init takes nothing returns nothing
        call DzFontResearchIsolate()
        call DzLoadToc("ui\\FontConsistency.toc")
        call TimerStart(CreateTimer(), 2.0, true, function Step)
    endfunction
endlibrary
#endif
