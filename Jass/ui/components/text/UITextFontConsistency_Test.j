// 本地字体对照夹具：只读字形指标，不影响同步玩法；帧由 Step 回收，完成后销毁本用例定时器。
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
    // 缓存本端诊断文本；message 为当前断言或度量输出。
    private function Log takes string message returns nothing
        set lines[count] = message
        set count = count + 1
    endfunction
    // 累计 ok 断言并记录 message，失败标记只用于本地验收。
    private function Check takes boolean ok, string message returns nothing
        set assertions = assertions + 1
        if not ok then
            set failed = true
            call Log("FAIL: " + message)
        endif
    endfunction
    // index 选择字号，mode 选择 FDF/DZ0/DZ1/Unlock；返回本用例拥有的 TEXT。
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
    // index/row 定位本地说明文字，text 为标签内容；帧登记到统一清理表。
    private function Label takes integer index, integer row, string text returns nothing
        local integer f = DzCreateFrameByTagName("TEXT", "FontLabel" + I2S(serial), DzGetGameUI(), "FontConsistency1", serial)
        set frames[serial] = f
        set serial = serial + 1
        call DzFrameSetFont(f, font, 0.006, 0)
        call DzFrameSetText(f, text)
        call DzFrameSetAbsolutePoint(f, 0, 0.005 + I2R(index - 1) * 0.39, 0.51 - I2R(row) * 0.06)
    endfunction
    // 定时执行一轮字体比较；上一轮帧先回收，第三轮完成后停表。
    private function Step takes nothing returns nothing
        local integer i = 1
        local integer mode
        local integer f
        local integer baseline
        local integer big
        local real size
        local integer current_ppem
        local integer current_font
        local integer log_index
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
                // 1.27 TEXT +0x30 为字体引用，引用 +0x20 为字体对象；同轮只读取一次。
                set current_ppem = DzFontPpem(f)
                set current_font = DzFontRead32(DzFontRead32(f + 0x30) + 0x20)
                call Check(current_ppem > 0 and DzFrameGetWidth(f) > 0, "nonempty glyph metrics")
                if mode == 0 then
                    set baseline = current_ppem
                    set baseline_font = current_font
                elseif mode == 1 or mode == 3 then
                    call Check(current_ppem == baseline and current_font == baseline_font, "DZ flags=0 matches FDF")
                endif
                call Log("DZ_FONT_MATRIX phase=" + I2S(phase) + " mode=" + I2S(mode) + " size=" + R2SW(size, 0, 8) + " ppem=" + I2S(current_ppem) + " font_object=" + I2S(current_font))
                set mode = mode + 1
            endloop
            call Label(i, 0, "FDF")
            call Label(i, 1, "DZ 0")
            call Label(i, 2, "DZ 1")
            call Label(i, 3, "Unlock")
            set i = i + 1
        endloop
        set big = Row(1, 1, 0.041 + I2R(phase) * 0.002)
        call Check(DzFontPpem(big) == 32, "ordinary DZ cap remains 32")
        call Check(UITextFontUnlockSet(big, font, 0.042 + I2R(phase) * 0.002), "large scoped unlock accepted")
        call Check(DzFontPpem(big) > 32, "large scoped unlock grows ppem")
        call Log("DZ_FONT_CLAMP phase=" + I2S(phase) + " ppem=" + I2S(DzFontPpem(big)))
        call DzFrameShow(big, false)
        set phase = phase + 1
        if phase == 3 then
            if not failed then
                call Log("PASS: DZ font matrix assertions=" + I2S(assertions))
                call Log("[UT_DONE] dz_font_consistency")
            endif
            call DestroyTimer(GetExpiredTimer())
        endif
        // 按本地玩家单独写日志，避免双客户端竞争；缓冲由当前用例持有。
        set log_index = 0
        call PreloadGenClear()
        call PreloadGenStart()
        loop
            exitwhen log_index == count
            call Preload(lines[log_index])
            set log_index = log_index + 1
        endloop
        call PreloadGenEnd("War3Lib\\logs\\FontConsistency-P" + I2S(GetPlayerId(GetLocalPlayer()) + 1) + ".log")
    endfunction
    // 隔离 Lua 引擎，加载固定 FDF 并创建本用例定时器。
    private function Init takes nothing returns nothing
        call DzFontResearchIsolate()
        call DzLoadToc("ui\\FontConsistency.toc")
        call TimerStart(CreateTimer(), 2.0, true, function Step)
    endfunction
endlibrary
#endif
