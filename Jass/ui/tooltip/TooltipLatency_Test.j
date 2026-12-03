#ifndef UTTooltipLatencyIncluded
#define UTTooltipLatencyIncluded
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
library UTTooltipLatency requires TooltipHub,UnitTestFramwork {
    private unit commandProbe = null;
    private boolean running = false;
    private boolean externalPhase = false;
    private boolean sweepCompleted = false;
    private integer tick = 0;
    private integer issued = 0;
    private integer scenario = -1;
    private integer firstReady = -1;
    private integer blankFrames = 0;
    private integer checks = 0;
    private integer failures = 0;
    private tooltipV2 card;
    private string expected;
    private real firstTextHeight;
    private real settledHeight[];
    private real settledWidth[];
    private boolean sampled[];
    private string art = "ReplaceableTextures\\CommandButtons\\BTNBlink.blp";
    private string paragraph = "连续切换时必须读到当前文字的真实高度。窄卡应当准确换行，长文不能复用短文尺寸。|n第二段覆盖多行排版与较长中文内容。|n第三段用于确认长短切换后边框仍完整包住文字。";
    private function check(boolean value, string label) {
        checks += 1;
        if (value) { Trace("PASS: tooltip_latency "+label); }
        else { failures += 1; Trace("FAIL: tooltip_latency "+label); }
    }
    private function showCase(integer index) {
        integer kind = ModuloInteger(index,6);
        if (scenario >= 0) { tipUI.hideByOwner(2000+scenario); }
        scenario = index; issued = tick; firstReady = -1;
        tipUI.begin(2000+index);
        card = tipUI.slot(0);
        expected = "短文";
        if (kind == 1 || kind == 4) { expected = paragraph; }
        else if (kind == 2) { expected = "第一行|n第二行|n第三行"; }
        else if (kind == 5) { expected = "长标题折行测量：这是远远超过紧凑标题默认宽度的测试内容，必须正确换行并且不能复用上一个标题尺寸。"; }
        if (kind == 5) { card.layoutTitle(expected); }
        else { card.layoutCard(art,"延迟测绘 "+I2S(index),"固定场景",expected); }
        if (kind == 3 || kind == 4) { card.setNarrowWidth(0.13,0.2225); }
        tipUI.commit();
        check(tipUI.isNativeHidden() && DzFrameGetPointX(DzFrameGetTooltip(),ANCHOR_BOTTOMRIGHT)==0,"zero-frame native avoidance "+I2S(index));
        if (index>0) { check(card.isShown(),"handoff retains front "+I2S(index)); }
        Trace("[LATENCY_ISSUE] case="+I2S(index)+" frame="+I2S(tick)+" native="+B2S(tipUI.isNativeHidden())+" retained="+B2S(card.isShown()));
    }
    // 与 Tooltip 同步注册，所有本地测量只影响本地测试状态，不创建同步句柄。
    private function draw() -> boolean {
        integer kind;
        real h;
        real w;
        if (!running) { return true; }
        tick += 1;
        if (tick <= 177 && ModuloInteger(tick-1,16)==0) { showCase((tick-1)/16); }
        // 四个 owner 每格只停两帧，最后一项停驻；下一个循环覆盖短/长/窄/折行。
        else if (tick==193 || tick==195 || tick==197 || tick==199) { showCase(12+(tick-193)/2); }
        else if (tick==217 || tick==218 || tick==219 || tick==220) { showCase(16+tick-217); }
        if (card != 0 && !card.isShown()) { blankFrames += 1; }
        if (card != 0 && card.isReady() && card.isShown() && firstReady < 0) {
            firstReady = tick-issued;
            kind=ModuloInteger(scenario,6);
            check(firstReady<=2 && (externalPhase || kind>=3 || firstReady==1),"minimum safe latency "+I2S(scenario));
            firstTextHeight = DzFrameGetRealHeight(card.getTextFrame(0));
            check(DzFrameGetText(card.getTextFrame(0))==expected,"latest content case "+I2S(scenario));
            Trace("[LATENCY_READY] case="+I2S(scenario)+" frames="+I2S(firstReady)+" width="+R2S(card.getWidth())+" height="+R2S(card.getHeight())+" textHeight="+R2S(firstTextHeight));
        }
        if (scenario >= 0 && tick-issued==14) {
            kind=ModuloInteger(scenario,6);
            check(firstReady>=0,"settled case "+I2S(scenario));
            h=DzFrameGetRealHeight(card.getTextFrame(0)); w=card.getWidth();
            check(RAbsBJ(h-firstTextHeight)<0.0001,"first measurement equals settled text height "+I2S(scenario));
            if (kind==5) { check(card.getHeight()+0.0001>=h+0.010,"compact root contains real text"); }
            else { check(card.getHeight()+0.0001>=h+RMaxBJ(TIPV2_HEADER_ICON,DzFrameGetRealHeight(card.getTextFrame(1))+TIPV2_SUBTITLE_GAP+DzFrameGetRealHeight(card.getTextFrame(2)))+TIPV2_RULE_SPAN+0.015,"root contains actual header and body "+I2S(scenario)); }
            if (sampled[kind] && kind != 5) {
                check(RAbsBJ(card.getHeight()-settledHeight[kind])<0.0001 && RAbsBJ(w-settledWidth[kind])<0.0001,"repeated profile has no stale dimensions "+I2S(scenario));
            }
            settledHeight[kind]=card.getHeight(); settledWidth[kind]=w; sampled[kind]=true;
        }
        if (tick==240) {
            sweepCompleted=true;
            check(card.isReady() && DzFrameGetText(card.getTextFrame(0))==expected,"fast sweep final owner committed");
            check(blankFrames==1,"only first-ever preparation has one blank frame");
            Trace("[LATENCY_SUMMARY] checks="+I2S(checks)+" failures="+I2S(failures)+" blankFrames="+I2S(blankFrames));
            running=false;
        }
        return true;
    }
    function onInit() {
        hardware.regUpdateEvent(function draw);
        // 单位创建/删除同步执行；命令栏读数只用于本地诊断。
        UnitTestAutoTimer(0.5,0.0,function() {
            commandProbe=CreateUnit(Player(0),'hfoo',0,0,0);
            SelectUnitForPlayerSingle(commandProbe,Player(0));
        },null);
        UnitTestAutoTimer(2.0,0.0,function() {
            integer row; integer col; integer order; integer abilityID;
            integer found=0;
            if (GetLocalPlayer()==Player(0)) {
                for (0 <= row < 3) {
                    for (0 <= col < 4) {
                        order=KKCommandButtonGetOrderId(DzFrameGetCommandBarButton(row,col));
                        abilityID=GetCurrentXYAbility(col,row);
                        Trace("[BASE_COMMAND_PROBE] id="+I2S(abilityID)+" order="+I2S(order)+" command="+OrderId2String(order));
                        if (order==OrderId("move") || order==OrderId("stop") || order==OrderId("holdposition") || order==OrderId("attack") || order==OrderId("patrol")) {
                            found+=1; check(abilityID==0,"basic command has no ability "+OrderId2String(order));
                        }
                    }
                }
                check(found==5,"all five basic commands observed");
            }
        },null);
        UnitTestAutoTimer(1.0,0.0,function() { running=true; },null);
        // 业务事件/计时器发生在绘制回调外，覆盖不同于 draw 内切换的引擎时序。
        UnitTestAutoTimer(20.0,0.0,function() { check(sweepCompleted,"draw sweep completed before external phase"); externalPhase=true; tick=500; running=true; showCase(24); },null);
        UnitTestAutoTimer(22.0,0.0,function() { showCase(25); },null);
        UnitTestAutoTimer(24.0,0.0,function() { showCase(26); },null);
        UnitTestAutoTimer(26.0,0.0,function() { showCase(27); },null);
        UnitTestAutoTimer(28.0,0.0,function() { showCase(28); },null);
        UnitTestAutoTimer(30.0,0.0,function() { showCase(29); },null);
        UnitTestAutoTimer(34.0,0.0,function() {
            check(firstReady>=0,"external events completed"); running=false;
            Trace("[LATENCY_EXTERNAL_SUMMARY] checks="+I2S(checks)+" failures="+I2S(failures));
        },null);
        UnitTestAutoTimer(36.0,0.0,function() {
            unit probe=CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE),'hfoo',0,0,0);
            check(tick>=240 && !running,"render probe completed before synchronized deadline");
            Trace("[LATENCY_SYNC] unit="+I2S(GetHandleId(probe)));
            RemoveUnit(probe); probe=null;
            RemoveUnit(commandProbe); commandProbe=null;
            if (failures==0) { Trace("[UT_DONE] tooltip_latency"); }
        },null);
    }
}
//! endzinc
#endif
