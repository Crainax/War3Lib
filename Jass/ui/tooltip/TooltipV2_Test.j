#ifndef UTTooltipV2Included
#define UTTooltipV2Included
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode
#include "Crainax/ui/constants/UIConstants.j"
// LuaLib长卡外宽0.18*1.325，扣除V2左右内边距；短标题不随长卡扩宽。
#include "Crainax/ui/tooltip/TooltipV2Theme.h"
#define TIPV2_TEST_CARD_WIDTH TIPV2_CONTENT_WIDTH
//! zinc
library UTTooltipV2 requires TooltipHub, UnitTestFramwork {
    private tooltipV2 a;
    private tooltipV2 b;
    private tooltipV2 c;
    private tooltipV2 title;
    private tooltipV2 localTip;
    private tooltipV2 d;
    private tooltipV2 e;
    private integer editFrames = -1;
    private boolean editedDuringWait = false;
    private timer clock;
    private integer stepIndex = 0;
    private integer checks = 0;
    private integer failures = 0;
    private integer stableRoot;
    private integer probe;
    private integer poolRoot;
    private integer gridBlock;
    private integer gridImage;
    private integer gridShadow = 0; // 旧前台未收集格的遮罩
    private real longCaptionHeight;
    private integer hubDraws;
    private integer oldVersion;
    private integer oldId;
    private real oldHeight;
    private unit syncUnit;
    private string longText = "智力增加三十点，攻击速度提高百分之二十。|n击败敌人后恢复生命，并提高下一次技能伤害。|n效果持续十秒，可与装备属性叠加。";
    private function check(boolean ok, string label) {
        checks += 1;
        if (ok) { Trace("PASS: tooltip_v2 " + label); }
        else { failures += 1; Trace("FAIL: tooltip_v2 " + label); }
    }
    private function near(real x, real y) -> boolean { return RAbsBJ(x-y) < 0.00002; }
    private function dimensions(tooltipV2 tip, string name) {
        check(tip.isReady(),name+" ready");
        check(tip.getError() == 0,name+" no layout error");
        check(near(DzFrameGetRealWidth(tip.getRoot()),tip.getWidth()),name+" native root width");
        check(near(DzFrameGetRealHeight(tip.getRoot()),tip.getHeight()),name+" native root height");
        check(DzFrameGetText(tip.getTextFrame(0)) == "" || DzFrameGetRealHeight(tip.getTextFrame(0)) > 0.001,name+" real text height");
        check(DzFrameGetRealHeight(tip.getSlice(1)) > 0.0001,name+" positive middle slice");
        if (tip.getTextFrame(1) != 0) {
            check(DzFrameGetPointY(tip.getTextFrame(0),ANCHOR_TOPLEFT) <= DzFrameGetPointY(tip.getTextFrame(1),ANCHOR_TOPLEFT) - DzFrameGetRealHeight(tip.getTextFrame(1)) - 0.0039,name+" native text rows do not overlap");
        }
    }
    // 单卡核心：真实尺寸、双缓冲、装饰/网格复用和本地生命周期。
    private function step() {
        integer i;
        integer block;
        tooltipV2 temp;
        if (stepIndex == 0) {
            dimensions(a,"single"); check(a.isShown(),"first layout reveals");
            oldHeight=a.getHeight(); stableRoot=a.getRoot(); oldVersion=a.getCommittedVersion();
            a.setText(0,longText); editFrames=0;
            check(a.getCommittedVersion()==oldVersion && a.isShown(),"pending edit retains visible bank");
            check(DzFrameGetText(a.getTextFrame(0))=="智力 +30","old body retained before commit");
        } else if (stepIndex == 1) {
            dimensions(a,"long"); check(a.getHeight()>oldHeight && a.getRoot()==stableRoot,"long text grows stable root");
            check(editedDuringWait && DzFrameGetText(a.getTextFrame(0))==longText,"superseded preparation commits latest text");
            oldHeight=a.getHeight(); a.setWidth(0.09);
        } else if (stepIndex == 2) {
            dimensions(a,"narrow"); check(a.getHeight()>oldHeight,"narrow width wraps taller");
            a.layoutTitle("短标题");
        } else if (stepIndex == 3) {
            dimensions(a,"compact"); oldHeight=a.getHeight();
            a.layoutTitle("这是远远超过紧凑标题宽度的中文测试标题，必须正确换行，不能复用旧尺寸。");
        } else if (stepIndex == 4) {
            dimensions(a,"wrapped-title"); check(a.getHeight()>oldHeight && a.getWidth()<0.107,"compact constrains width and grows height");
            a.layoutCard("ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","完整图文卡","带小图标的副标题",longText).setWidth(0.12);
            a.setSubtitle("带小图标的副标题","ReplaceableTextures\\CommandButtons\\BTNInvulnerable.blp").setFooter("次级说明第一行。|n次级说明第二行。");
        } else if (stepIndex == 5) {
            dimensions(a,"full-card"); check(a.getDividerCount()==2,"footer has secondary divider");
            check(DzFrameGetAlpha(a.getDivider(0))==173 && DzFrameGetAlpha(a.getDivider(1))==115,"independent divider alpha");
            a.show(false).show(true);
            check(DzFrameGetAlpha(a.getDivider(0))==173 && DzFrameGetAlpha(a.getDivider(1))==115,"divider alpha restored after show");
            check(a.getHeaderIcon()!=0 && a.getSubtitleIcon()!=0,"both icon types visible");
            check(DzFrameGetPointY(a.getDivider(0),ANCHOR_TOPLEFT)<DzFrameGetPointY(a.getTextFrame(2),ANCHOR_TOPLEFT)-DzFrameGetRealHeight(a.getTextFrame(2)),"wrapped subtitle does not overlap divider");
            a.setWidth(TIPV2_CONTENT_WIDTH).addMeta(TIPV2_ICON_MANA,"50").addMeta(TIPV2_ICON_COOLDOWN,"8秒").addMeta(TIPV2_ICON_RANGE,"600");
        } else if (stepIndex == 6) {
            dimensions(a,"metadata"); check(a.getMetaCount()==3 && a.getSubtitleIcon()==0,"metadata replaces ordinary subtitle");
            check(DzFrameGetPointX(a.getMetaText(2),ANCHOR_TOPLEFT)+DzFrameGetRealWidth(a.getMetaText(2))<a.getWidth(),"metadata fits header");
            check(near(DzFrameGetRealHeight(a.getMetaIcon(0)),15.0*0.18/312.0),"metadata icon geometry");
            oldHeight=a.getHeight(); oldVersion=a.getCommittedVersion(); a.setSubtitle("","").setFooter("");
            check(a.getDividerCount()==2 && a.getCommittedVersion()==oldVersion,"pending optional rows preserve old image");
        } else if (stepIndex == 7) {
            dimensions(a,"reduced-card"); check(a.getMetaCount()==0 && a.getDividerCount()==1,"optional rows removed cleanly");
            check(a.getHeight()<oldHeight,"footer removal shrinks card");
            a.layoutText("五十格网格","容量覆盖","每张卡只拥有一个网格，保留全部愿望单内容。");
            gridBlock=a.addGrid(5,0.022);
            for (0 <= i < 50) { check(a.addGridCell(gridBlock,"ReplaceableTextures\\CommandButtons\\BTNBlink.blp",S3(i==0,"长名字需要折成多行用于测试高度缓存",""),ModuloInteger(i,2)==0),"grid cell "+I2S(i)); }
            check(!a.addGridCell(gridBlock,"","",true),"grid rejects fifty-first cell");
            check(a.addGrid(2,0.02)==-1,"card rejects duplicate grid block");
        } else if (stepIndex == 8) {
            dimensions(a,"fifty-grid"); check(a.getGridIcon(4,49)!=0,"last of fifty icons rendered");
            check(a.getHeight()<0.58,"fifty cell grid fits screen");
            gridImage=a.getGridIcon(4,0);
            longCaptionHeight=DzFrameGetRealHeight(a.getGridCaption(4,0));
            check(DzFrameGetAlpha(a.getGridShadow(4,1))==255 && DzFrameGetAlpha(a.getGridShadow(4,0))==0,"grid ownership shadows");
            check(DzFrameGetParent(a.getGridShadow(4,1))==a.getGridIcon(4,1),"shadow belongs to icon");
            gridShadow=a.getGridShadow(4,1);
            a.show(false);
            check(!DzFrameIsVisible(gridShadow),"hide clears unowned grid shadow");
            a.show(true);
            check(DzFrameIsVisible(gridShadow) && !DzFrameIsVisible(a.getGridShadow(4,0)),"show restores only unowned grid shadows");
            a.layoutText("纯文本","","切换后不应残留网格。");
        } else if (stepIndex == 9) {
            dimensions(a,"grid-to-text"); check(DzFrameGetAlpha(gridImage)==0,"old grid transparent in inactive bank");
            check(!DzFrameIsVisible(gridShadow),"retired grid shadow hidden on text swap");
            // 复用原组的同一格，模拟刚开始测量就移出，不能点亮旧位置的遮罩。
            a.layoutText("取消套装","","待测量"); gridBlock=a.addGrid(5,0.022);
            a.addGridCell(gridBlock,"","",true);
            a.addGridCell(gridBlock,"","",false);
            tooltipV2.advance();
            check(!DzFrameIsVisible(gridShadow),"pending bank shadow stays hidden");
            a.cancelPending();
            check(!DzFrameIsVisible(gridShadow),"cancelled bank leaves no shadow");
            check(tooltipV2Grid.liveCount()==1,"one grid object retained for reuse");
            a.layoutText("网格复用","","回到网格"); gridBlock=a.addGrid(5,0.022);
            a.addGridCell(gridBlock,"ReplaceableTextures\\CommandButtons\\BTNBlink.blp","短说明",false);
        } else if (stepIndex == 10) {
            dimensions(a,"grid-reuse"); check(a.getGridIcon(4,0)==gridImage && a.getRoot()==stableRoot,"grid and root reused");
            check(DzFrameGetRealHeight(a.getGridCaption(4,0))>0.001 && DzFrameGetRealHeight(a.getGridCaption(4,0))<longCaptionHeight,"short caption shrinks reused frame");
            a.destroy(); a=0;
            check(tooltipV2Grid.liveCount()==0 && tooltipV2.liveCount()==0,"single-card destruction releases grid");
            for (0 <= i < 20) { temp=tooltipV2.create().layoutTitle("待测销毁").show(true); temp.destroy(); }
            check(tooltipV2.liveCount()==0,"pending destroy removes all jobs");
            if (GetLocalPlayer()==Player(0)) { localTip=tooltipV2.create().layoutTitle("仅玩家一创建").show(true); }
            syncUnit=CreateUnit(Player(0),'hfoo',0,0,0);
            Trace("[TIPV2_SYNC_HANDLE] value="+I2S(GetHandleId(syncUnit)));
            a=tooltipV2.create().layoutText("空正文","","").setScaleX(0.75).show(true);
        } else if (stepIndex == 11) {
            if (GetLocalPlayer()==Player(0)) { dimensions(localTip,"local-only"); localTip.destroy(); localTip=0; }
            RemoveUnit(syncUnit); syncUnit=null;
            dimensions(a,"empty-body"); check(near(a.getWidth(),0.2385*0.75),"width scales independently from height");
            a.setFontSize(0.018).layoutTitle("大字标题");
        } else if (stepIndex == 12) {
            dimensions(a,"large-title"); check(DzFrameGetRealHeight(a.getTextFrame(0))>0.016,"default font applies to new content");
            a.clear();
            for (0 <= i < 8) { check(a.addText("段落"+I2S(i))==i,"eight-block capacity "+I2S(i)); }
            check(a.addText("溢出")==-1,"block limit rejects ninth");
        } else if (stepIndex == 13) {
            dimensions(a,"eight-blocks"); oldVersion=tooltipV2.getActiveDraws();
        } else if (stepIndex == 14) {
            check(oldVersion==tooltipV2.getActiveDraws(),"idle frames perform zero pending traversals");
            a.destroy(); a=0; check(tooltipV2.liveCount()==0,"final ownership baseline");
            Trace("[TIPV2_SUMMARY] checks="+I2S(checks)+" failures="+I2S(failures));
            if (failures==0) { Trace("[UT_DONE] tooltip_v2"); }
            DestroyTimer(clock); clock=null; return;
        }
        stepIndex+=1;
    }
    function onInit() {
        hardware.regUpdateEvent(function() -> boolean {
            if (editFrames>=0) {
                editFrames+=1;
                if (editFrames==1) {
                    check(!a.isReady(),"supersede while preparation pending");
                    a.setText(0,"测量中的旧版本"); a.setText(0,longText);
                    editedDuringWait=true; editFrames=-1;
                }
            }
            return true;
        });
        UnitTestAutoTimer(1.0,0.0,function() {
            tipUI.hideAll();
            a=tooltipV2.create().layoutText("属性说明","","智力 +30").show(true);
            check(!a.isShown(),"initial show waits for measured layout");
            clock=CreateTimer(); TimerStart(clock,0.8,true,function step);
        },null);
    }
}
//! endzinc
#endif
