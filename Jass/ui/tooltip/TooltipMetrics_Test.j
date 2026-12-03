#ifndef UTTooltipMetricsIncluded
#define UTTooltipMetricsIncluded
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
// 仅本地 UI 探针：原生读回只写日志，不参与同步玩法；固定尺寸是读取通路对照。
library UTTooltipMetrics requires TooltipV2, UIText, UIBorder, ConversionUtils, UnitTestFramwork {
    private uiText sample;
    private uiBorder box;
    private integer control;
    private integer rawText = 0;
    private integer proxy;
    private tooltipV2 card;
    private tooltipV2 titleCard;
    private timer ticker;
    private integer scenario = 0;
    private integer roundIndex = 0;
    private integer stage = 0;
    private integer checks = 0;
    private integer failures = 0;
    private integer readings = 0;
    private real controlWidth;
    private real controlHeight;
    private string caseName;

    private function check(boolean condition, string message) {
        checks += 1;
        if (!condition) {
            failures += 1;
            Trace("FAIL: tooltip_metrics " + message);
        } else {
            Trace("PASS: tooltip_metrics " + message);
        }
    }
    private function closeEnough(real a, real b) -> boolean {
        return RAbsBJ(a-b) < 0.00001;
    }
    private function frameWidth(integer frame, boolean realSize) -> real {
        if (frame == 0) { return 0.0; }
        if (realSize) { return DzFrameGetRealWidth(frame); }
        return DzFrameGetWidth(frame);
    }
    private function frameHeight(integer frame, boolean realSize) -> real {
        if (frame == 0) { return 0.0; }
        if (realSize) { return DzFrameGetRealHeight(frame); }
        return DzFrameGetHeight(frame);
    }
    private function measure(string moment) {
        real tw = DzFrameGetWidth(sample.ui);
        real th = DzFrameGetHeight(sample.ui);
        real bw = DzFrameGetWidth(box.ui);
        real bh = DzFrameGetHeight(box.ui);
        readings += 1;
        Trace("[TIP_METRIC] round=" + I2S(roundIndex) + " case=" + caseName + " moment=" + moment
            + " text_w=" + R2SW(tw,0,8) + " text_h=" + R2SW(th,0,8)
            + " box_w=" + R2SW(bw,0,8) + " box_h=" + R2SW(bh,0,8)
            + " raw_w=" + R2SW(DzFrameGetWidth(rawText),0,8) + " raw_h=" + R2SW(DzFrameGetHeight(rawText),0,8)
            + " proxy_w=" + R2SW(DzFrameGetWidth(proxy),0,8) + " proxy_h=" + R2SW(DzFrameGetHeight(proxy),0,8)
            + " card_body_w=" + R2SW(frameWidth(card.getTextFrame(0),false),0,8)
            + " card_body_h=" + R2SW(frameHeight(card.getTextFrame(0),false),0,8)
            + " card_w=" + R2SW(DzFrameGetWidth(card.getRoot()),0,8)
            + " card_h=" + R2SW(DzFrameGetHeight(card.getRoot()),0,8));
        check(closeEnough(DzFrameGetWidth(control),controlWidth) && closeEnough(DzFrameGetHeight(control),controlHeight), "fixed FRAME dimensions " + caseName + " " + moment);
        Trace("[TIP_REAL] round=" + I2S(roundIndex) + " case=" + caseName + " moment=" + moment
            + " text_w=" + R2SW(DzFrameGetRealWidth(sample.ui),0,8) + " text_h=" + R2SW(DzFrameGetRealHeight(sample.ui),0,8)
            + " box_w=" + R2SW(DzFrameGetRealWidth(box.ui),0,8) + " box_h=" + R2SW(DzFrameGetRealHeight(box.ui),0,8)
            + " raw_w=" + R2SW(DzFrameGetRealWidth(rawText),0,8) + " raw_h=" + R2SW(DzFrameGetRealHeight(rawText),0,8)
            + " proxy_w=" + R2SW(DzFrameGetRealWidth(proxy),0,8) + " proxy_h=" + R2SW(DzFrameGetRealHeight(proxy),0,8)
            + " card_body_w=" + R2SW(frameWidth(card.getTextFrame(0),true),0,8) + " card_body_h=" + R2SW(frameHeight(card.getTextFrame(0),true),0,8)
            + " card_title_h=" + R2SW(frameHeight(card.getTextFrame(1),true),0,8)
            + " card_w=" + R2SW(DzFrameGetRealWidth(card.getRoot()),0,8) + " card_h=" + R2SW(DzFrameGetRealHeight(card.getRoot()),0,8)
            + " title_body_w=" + R2SW(frameWidth(titleCard.getTextFrame(0),true),0,8) + " title_body_h=" + R2SW(frameHeight(titleCard.getTextFrame(0),true),0,8)
            + " title_w=" + R2SW(DzFrameGetRealWidth(titleCard.getRoot()),0,8) + " title_h=" + R2SW(DzFrameGetRealHeight(titleCard.getRoot()),0,8)
            + " control_w=" + R2SW(DzFrameGetRealWidth(control),0,8) + " control_h=" + R2SW(DzFrameGetRealHeight(control),0,8)
            + " resize_rate=" + R2SW(GetResizeRate(),0,8));
        // Real getter 读布局结果；即时值可能尚未更新，保留日志并在延迟阶段校验。
        if (moment == "after_350ms") {
        check(closeEnough(DzFrameGetRealWidth(control),controlWidth) && closeEnough(DzFrameGetRealHeight(control),controlHeight), "real fixed FRAME dimensions " + caseName + " " + moment);
        }
        // 能力结果保留原始值，不把 getter 返回 0 伪装成探针执行失败或可靠高度。
        if (scenario == 10) {
            if (closeEnough(tw,0.2) && closeEnough(th,0.06)) { Trace("[TIP_CAPABILITY] fixed_text=SUPPORTED moment=" + moment); }
            else { Trace("[TIP_CAPABILITY] fixed_text=UNSUPPORTED moment=" + moment); }
        }
    }
    private function configure() {
        string value = "Agim";
        real width = 0.0;
        real height = 0.0;
        integer fontLevel = 4;
        boolean visible = true;
        caseName = "ascii_short";
        if (scenario == 1) { caseName = "ascii_long"; value = "Agim Agim Agim Agim Agim Agim"; }
        else if (scenario == 2) { caseName = "cjk_short"; value = "智力"; }
        else if (scenario == 3) { caseName = "cjk_long"; value = "智力智力智力智力智力智力智力智力"; }
        else if (scenario == 4) { caseName = "explicit_multiline"; value = "智力|n智力|n智力"; }
        else if (scenario == 5) { caseName = "wrap_wide"; width = 0.2; value = "智力增加三十点，攻击速度提高百分之二十。智力增加三十点，攻击速度提高百分之二十。"; }
        else if (scenario == 6) { caseName = "wrap_narrow"; width = 0.08; value = "智力增加三十点，攻击速度提高百分之二十。智力增加三十点，攻击速度提高百分之二十。"; }
        else if (scenario == 7) { caseName = "large_font"; fontLevel = 7; value = "智力智力智力智力智力智力智力智力"; }
        else if (scenario == 8) { caseName = "color_multiline"; width = 0.12; value = "|cffffcc00标题|r|n智力 +30|n攻击速度 +20%"; }
        else if (scenario == 9) { caseName = "hidden_wrap"; width = 0.08; visible = false; value = "智力增加三十点，攻击速度提高百分之二十。智力增加三十点，攻击速度提高百分之二十。"; }
        else if (scenario == 10) { caseName = "fixed_text_control"; width = 0.2; height = 0.06; }
        else if (scenario == 11) { caseName = "restored_short"; }
        Trace("[TIP_STEP] configuring sample " + caseName);
        check(sample.isExist(),"sample wrapper alive");
        DzFrameClearAllPoints(sample.ui);
        DzFrameSetAbsolutePoint(sample.ui,ANCHOR_TOPLEFT,0.12,0.50);
        if (fontLevel == 7) { DzFrameSetFont(sample.ui,"Fonts\\dfst-m3u.ttf",0.012,0); }
        else { DzFrameSetFont(sample.ui,"Fonts\\dfst-m3u.ttf",0.0095,0); }
        DzFrameSetText(sample.ui,value);
        DzFrameSetSize(sample.ui,width,height);
        DzFrameShow(sample.ui,visible);
        check(DzFrameGetText(sample.ui) == value,"native text roundtrip " + caseName);
        // BOX 只用两角包围文字，不显式设置宽高；检验是否能通过容器读回实际布局。
        if (rawText != 0) { DzDestroyFrame(rawText); }
        rawText = DzCreateFrameByTagName("TEXT","TooltipMetricsRaw",DzGetGameUI(),"",0);
        check(rawText != 0,"raw TEXT allocation");
        DzFrameSetAbsolutePoint(rawText,ANCHOR_TOPLEFT,0.4,0.5);
        if (fontLevel == 7) { DzFrameSetFont(rawText,"Fonts\\dfst-m3u.ttf",0.012,0); }
        else { DzFrameSetFont(rawText,"Fonts\\dfst-m3u.ttf",0.0095,0); }
        DzFrameSetText(rawText,value);
        if (width > 0 || height > 0) { DzFrameSetSize(rawText,width,height); }
        DzFrameShow(rawText,visible);
        check(DzFrameGetText(rawText) == value,"raw TEXT roundtrip");
        DzFrameClearAllPoints(proxy);
        DzFrameSetPoint(proxy,ANCHOR_TOPLEFT,rawText,ANCHOR_TOPLEFT,-0.01,0.01);
        DzFrameSetPoint(proxy,ANCHOR_BOTTOMRIGHT,rawText,ANCHOR_BOTTOMRIGHT,0.01,-0.01);
        Trace("[TIP_STEP] configuring box");
        DzFrameClearAllPoints(box.ui);
        DzFrameSetPoint(box.ui,ANCHOR_TOPLEFT,sample.ui,ANCHOR_TOPLEFT,-0.01,0.01);
        DzFrameSetPoint(box.ui,ANCHOR_BOTTOMRIGHT,sample.ui,ANCHOR_BOTTOMRIGHT,0.01,-0.01);
        DzFrameShow(box.ui,visible);
        Trace("[TIP_STEP] configuring card");
        check(card.isExist(),"tooltip wrapper alive");
        card.layoutText("TooltipV2 dimensions","",value).setWidth(0.2225).setAbsPoint(ANCHOR_BOTTOMRIGHT,0.78,0.16).show(visible);
        if (width > 0) { card.setWidth(width); }
        titleCard.setFontSize(R3(fontLevel == 7,0.012,0.0095)).layoutTitle(value).setAbsPoint(ANCHOR_TOPLEFT,0.02,0.25).show(visible);
        controlWidth = 0.13 + I2R(roundIndex)*0.01;
        controlHeight = 0.07 + I2R(scenario)*0.001;
        DzFrameSetSize(control,controlWidth,controlHeight);
        Trace("[TIP_STEP] before getters");
        measure("immediate");
    }
    private function step() {
        Trace("[TIP_STEP] timer stage=" + I2S(stage));
        if (stage == 0) {
            configure();
            stage = 1;
            TimerStart(ticker,0.05,false,function step);
        } else if (stage == 1) {
            measure("after_50ms");
            stage = 2;
            TimerStart(ticker,0.30,false,function step);
        } else {
            measure("after_350ms");
            scenario += 1;
            stage = 0;
            if (scenario == 12) { scenario = 0; roundIndex += 1; }
            if (roundIndex == 2) {
                check(readings == 72,"all 12 scenarios x 3 moments x 2 rounds recorded");
                titleCard.destroy(); card.destroy(); box.destroy(); sample.destroy(); DzDestroyFrame(proxy); DzDestroyFrame(rawText); DzDestroyFrame(control);
                DestroyTimer(ticker); ticker = null;
                Trace("[TIP_METRIC_SUMMARY] checks=" + I2S(checks) + " failures=" + I2S(failures) + " readings=" + I2S(readings));
                if (failures == 0) { Trace("PASS: tooltip_metrics probe completed; metric support must be assessed from TIP_METRIC records"); Trace("[UT_DONE] tooltip_metrics"); }
            } else { TimerStart(ticker,0.05,false,function step); }
        }
    }
    private function begin() {
        sample = uiText.create(DzGetGameUI());
        box = uiBorder.createToolTips(DzGetGameUI());
        control = DzCreateFrameByTagName("FRAME","TooltipMetricsControl",DzGetGameUI(),"",0);
        proxy = DzCreateFrameByTagName("FRAME","TooltipMetricsProxy",DzGetGameUI(),"",0);
        card = tooltipV2.create();
        titleCard = tooltipV2.create();
        check(sample.ui != 0 && box.ui != 0 && control != 0 && card.getRoot() != 0,"frame allocations");
        Trace("[TIP_HANDLES] text="+I2S(sample.ui)+" box="+I2S(box.ui)+" control="+I2S(control)+" tooltip="+I2S(card));
        DzFrameSetAbsolutePoint(control,ANCHOR_TOPLEFT,0.01,0.59);
        Trace("[TIP_METRIC_ENV] backend=DzAPI+KKAPI_Real font=Fonts/dfst-m3u.ttf font_levels=4,7 resize_rate=" + R2SW(GetResizeRate(),0,8));
        Trace("[TIP_STEP] before CreateTimer");
        ticker = CreateTimer();
        Trace("[TIP_STEP] after CreateTimer");
        TimerStart(ticker,0.05,false,function step);
    }
    function onInit() {
        UnitTestAutoTimer(1.0,0.0,function begin,null);
    }
}
//! endzinc
#endif
