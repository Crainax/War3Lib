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
    private tooltipV2Group doubleGroup;
    private integer editFrames = -1;
    private boolean editedDuringWait = false;
    private tooltipV2Group cards;
    private timer clock;
    private integer stepIndex = 0;
    private integer checks = 0;
    private integer failures = 0;
    private integer stableRoot;
    private integer probe;
    private integer poolRoot;
    private integer gridBlock;
    private integer gridImage;
    private integer hubDraws;
    private integer oldVersion;
    private integer oldId;
    private integer oldEpoch;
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
    private function finishScene() {
        a = tooltipV2.create().layoutCard("ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp", "|cffffd580守护印记|r", "史诗装备 / 护符", "生命值  +800|n护甲  +12|n|n受到致命伤害时获得护盾。").setWidth(TIPV2_TEST_CARD_WIDTH);
        a.setSubtitle("史诗装备 / 护符","ReplaceableTextures\\CommandButtons\\BTNInvulnerable.blp").setFooter("|cff80d49a守护之力|r|n护盾持续 3 秒，冷却 60 秒。");
        b = tooltipV2.create().layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp", "|cff95c9f0闪烁  [D]|r", "主动技能 / 位移", "向指定方向闪烁一段距离。|n|n冷却时间  8 秒|n魔法消耗  50").setWidth(TIPV2_TEST_CARD_WIDTH);
        c = tooltipV2.create().layoutText("|cffbda5e8属性说明|r", "独立文本 / 无图标", "|cff80d49a攻击速度 +20%|r|n提高普通攻击的出手频率。|n|n标题与正文自动分隔。").setWidth(TIPV2_TEST_CARD_WIDTH);
        cards = tooltipV2Group.create(0.012); cards.add(a); cards.add(b); cards.add(c); cards.setPosition(0.74,0.48,true).show(true);
        d = tooltipV2.create().layoutCard("ReplaceableTextures\\CommandButtons\\BTNWolf.blp", "萨摩耶", "英雄 / 守护者", "生命值  2400|n移动速度  320").setFooter("伙伴天赋：附近友军获得护甲。").setWidth(TIPV2_TEST_CARD_WIDTH);
        e = tooltipV2.create().layoutTitleDesc("下一级效果", "伤害提高  25%|n冷却时间减少  1 秒").setWidth(TIPV2_TEST_CARD_WIDTH);
        doubleGroup = tooltipV2Group.create(0.012); doubleGroup.add(d); doubleGroup.add(e); doubleGroup.setPosition(0.74,0.28,true).show(true);
        title = tooltipV2.create().setWidth(0.36).layoutTitle("|cffffdf9eTooltip V2  /  图文信息卡与文本说明|r").setAbsPoint(ANCHOR_TOP,0.43,0.55).show(true);
    }
    private function pooledScene() {
        integer i;
            tipUI.begin(1005);
            a = tipUI.slot(0).layoutCard("ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","|cffffd580守护套装|r","已收集 5 / 10","两件：提高生命值。|n四件：获得护盾。").setFooter("灰色图标为尚未拥有的部件。");
            gridBlock = a.addGrid(4,0.025);
            for (0 <= i < 10) { a.addGridCell(gridBlock,"ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","部件"+I2S(i+1),ModuloInteger(i,2)==0); }
            b = tipUI.slot(1).layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp","|cff95c9f0闪烁  [D]|r","","向指定方向闪烁。").addMeta(TIPV2_ICON_MANA,"50").addMeta(TIPV2_ICON_COOLDOWN,"8秒").addMeta(TIPV2_ICON_RANGE,"600");
            c = tipUI.slot(2).layoutText("|cffbda5e8属性说明|r","窄卡 / 实测收缩","|cff80d49a攻击速度 +20%|r").setNarrowWidth(0.13,TIPV2_TEST_CARD_WIDTH);
            tipUI.commit();
    }
    private function step() {
        integer i;
        tooltipV2 temp;
        integer before;
        if (stepIndex == 0) {
            dimensions(a,"single"); check(a.isShown(),"first layout reveals");
            oldHeight = a.getHeight(); stableRoot = a.getRoot(); oldVersion = a.getCommittedVersion();
            a.setText(0,longText); a.setText(0,"中间版本"); a.setText(0,longText); editFrames = 0;
            check(a.getRoot() == stableRoot,"root stable during edit");
            check(a.getCommittedVersion() == oldVersion && a.isShown(),"previous bank retained while dirty");
            check(DzFrameGetText(a.getTextFrame(0)) == "智力 +30", "visible text remains old until commit");
        } else if (stepIndex == 1) {
            dimensions(a,"long"); check(a.getHeight()>oldHeight,"long text grows");
            check(editedDuringWait,"edit while measurement pending exercised");
            check(DzFrameGetText(a.getTextFrame(0)) == longText,"latest revision wins");
            check(a.getRoot()==stableRoot,"root survives content commit");
            oldHeight = a.getHeight(); a.setWidth(0.09);
        } else if (stepIndex == 2) {
            dimensions(a,"narrow"); check(a.getHeight()>oldHeight,"narrow width wraps taller");
            a.setWidth(TIPV2_TEST_CARD_WIDTH).setText(0,"智力 +30");
            b = tooltipV2.create().layoutTitleDesc("对比装备",longText).setWidth(TIPV2_TEST_CARD_WIDTH);
            cards = tooltipV2Group.create(0.012); check(cards.add(a),"add main"); check(cards.add(b),"add compare");
            check(!cards.add(a),"duplicate membership rejected"); cards.setPosition(0.75,0.52,true).show(true);
        } else if (stepIndex == 3) {
            dimensions(a,"double-main"); dimensions(b,"double-side");
            check(a.isShown() && b.isShown(),"double ready together");
            check(near(cards.getWidth(),a.getWidth()+b.getWidth()+0.012),"double exact outer gap");
            check(near(DzFrameGetPointX(b.getRoot(),ANCHOR_TOPRIGHT),-0.012),"double native offset");
            check(DzFrameGetPointRelativePoint(b.getRoot(),ANCHOR_TOPRIGHT)==ANCHOR_TOPLEFT,"double native target anchor");
            check(!a.alignToTooltip(ANCHOR_TOPLEFT,b,ANCHOR_TOPRIGHT,0,0),"cycle rejected");
            c = tooltipV2.create().layoutTitleDesc("套装效果","两件：增加技能伤害。|n四件：获得护盾。").setWidth(TIPV2_TEST_CARD_WIDTH);
            c.addIconLeft("套装收集", "ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp",0.020);
            check(cards.add(c),"add third"); oldVersion = a.getCommittedVersion();
            a.setText(0,longText); b.setText(0,"更短的对比说明"); cards.setPosition(0.20,0.56,true);
        } else if (stepIndex == 4) {
            dimensions(a,"triple-main"); dimensions(b,"triple-second"); dimensions(c,"triple-third");
            check(a.isShown() && b.isShown() && c.isShown(),"triple ready together");
            check(a.getCommittedVersion()>oldVersion,"cards updated revision");
            check(near(cards.getWidth(),a.getWidth()+b.getWidth()+c.getWidth()+0.024),"triple exact gaps");
            check(DzFrameGetPointX(a.getRoot(),ANCHOR_TOPRIGHT)-cards.getWidth() >= 0.0099,"cards clamps left bound");
            check(near(DzFrameGetPointX(c.getRoot(),ANCHOR_TOPRIGHT),-0.012),"third native offset");
            cards.show(false); check(!a.isShown() && !b.isShown() && !c.isShown(),"cards hide");
            a.setText(0,"隐藏期间更新的文本"); cards.show(true);
            title = tooltipV2.create().layoutTitle("短标题").setAbsPoint(ANCHOR_TOP,0.4,0.58).show(true);
        } else if (stepIndex == 5) {
            dimensions(title,"compact"); check(DzFrameGetText(a.getTextFrame(0))=="隐藏期间更新的文本","hidden update commits");
            oldHeight = title.getHeight(); title.setBlockFont(0,0.018).setText(0,"变大的标题");
            a.setScaleX(0.75); b.setScaleX(0.75); c.setScaleX(0.75);
        } else if (stepIndex == 6) {
            dimensions(title,"large-title"); check(title.getHeight()>oldHeight,"font growth");
            dimensions(a,"scale-main"); check(near(a.getWidth(),(TIPV2_TEST_CARD_WIDTH+0.016)*0.75),"explicit scale reflows width");
            cards.destroy(); cards = 0; a.destroy(); b.destroy(); c.destroy(); title.destroy();
            a = tooltipV2.create().layoutTitleDesc("旧对象","等待期间销毁").show(true);
            oldId = a; oldEpoch = a.getEpoch(); a.destroy();
            a = tooltipV2.create().layoutTitleDesc("新对象","新内容").show(true);
            check(a.getEpoch()!=oldEpoch,"instance generation changes on reuse");
            Trace("[TIPV2_REUSE] old="+I2S(oldId)+" new="+I2S(a));
            b = tooltipV2.create().layoutTitle("依赖对象").show(true);
            b.alignToTooltip(ANCHOR_TOPRIGHT,a,ANCHOR_TOPLEFT,-0.012,0);
        } else if (stepIndex == 7) {
            dimensions(a,"reused"); check(DzFrameGetText(a.getTextFrame(0))=="新内容","no stale recycled commit");
            check(b.isShown(),"dependent visible"); a.destroy(); a = 0;
            check(!b.isShown(),"target destruction immediately hides dependent");
            b.destroy(); b = 0;
            before = tooltipV2.liveCount();
            for (0 <= i < 20) { temp = tooltipV2.create().layoutTitle("反复创建销毁").show(true); temp.destroy(); }
            check(tooltipV2.liveCount()==before,"pending destruction removes all jobs");
            if (GetLocalPlayer()==Player(0)) { localTip = tooltipV2.create().layoutTitle("仅玩家一创建").show(true); }
            syncUnit = CreateUnit(Player(0),'hfoo',0,0,0);
            Trace("[TIPV2_SYNC_HANDLE] value="+I2S(GetHandleId(syncUnit)));
        } else if (stepIndex == 8) {
            if (GetLocalPlayer()==Player(0)) { dimensions(localTip,"local-only"); localTip.destroy(); localTip = 0; }
            RemoveUnit(syncUnit); syncUnit = null;
            check(tooltipV2.liveCount()==0 && tooltipV2Group.liveCount()==0,"all component ownership released");
            a = tooltipV2.create().layoutTitleDesc("空正文", "").show(true);
            b = tooltipV2.create().setWidth(0.06).layoutTitle("这是需要换行的非常长的标题").show(true);
        } else if (stepIndex == 9) {
            dimensions(a,"empty-body"); dimensions(b,"bounded-title");
            check(b.getWidth() < 0.078,"compact title respects maximum content width");
            oldHeight = b.getHeight(); b.layoutTitle("短");
            cards = tooltipV2Group.create(0.012); cards.add(a); cards.add(b); cards.setPosition(0.78,0.50,false).show(true);
        } else if (stepIndex == 10) {
            dimensions(b,"restored-compact"); check(b.getHeight()<oldHeight,"long title shrinks back");
            check(near(DzFrameGetPointX(b.getRoot(),ANCHOR_TOPLEFT),0.012),"right layout gap");
            check(DzFrameGetPointX(a.getRoot(),ANCHOR_TOPLEFT)+cards.getWidth()<=0.7901,"right cards clamps screen edge");
            oldEpoch = b.getEpoch(); b.destroy();
            b = tooltipV2.create().layoutTitle("新组外对象").show(true);
        } else if (stepIndex == 11) {
            check(cards.getError()==2,"cards detects destroyed member");
            check(b.getEpoch()!=oldEpoch && b.isShown(),"cards does not hide recycled outsider");
            cards.destroy(); cards = 0; a.destroy(); b.destroy();
            check(tooltipV2.liveCount()==0 && tooltipV2Group.liveCount()==0,"expanded lifecycle returns to baseline");
            a = tooltipV2.create().layoutCard("ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","完整图文卡","带小图标的副标题",longText).setWidth(0.12).show(true);
            a.setSubtitle("带小图标的副标题","ReplaceableTextures\\CommandButtons\\BTNInvulnerable.blp").setFooter("次级说明第一行。|n次级说明第二行。");
        } else if (stepIndex == 12) {
            dimensions(a,"full-card");
            check(a.getDividerCount()==2,"card footer adds second divider");
            Trace("[TIPV2_ALPHA] main="+I2S(DzFrameGetAlpha(a.getDivider(0)))+" minor="+I2S(DzFrameGetAlpha(a.getDivider(1))));
            check(DzFrameGetAlpha(a.getDivider(0))==173 && DzFrameGetAlpha(a.getDivider(1))==115,"main and footer separator alpha match theme");
            a.show(false).show(true);
            check(DzFrameGetAlpha(a.getDivider(0))==173 && DzFrameGetAlpha(a.getDivider(1))==115,"separator alpha survives hide and show");
            check(a.getHeaderIcon()!=0 && a.getSubtitleIcon()!=0,"header and subtitle icons present");
            check(DzFrameGetPointX(a.getTextFrame(1),ANCHOR_TOPLEFT)>DzFrameGetPointX(a.getHeaderIcon(),ANCHOR_TOPLEFT)+DzFrameGetRealWidth(a.getHeaderIcon()),"title right of header icon");
            check(DzFrameGetPointY(a.getDivider(0),ANCHOR_TOPLEFT)<DzFrameGetPointY(a.getHeaderIcon(),ANCHOR_TOPLEFT)-DzFrameGetRealHeight(a.getHeaderIcon()),"divider below entire header");
            check(DzFrameGetPointY(a.getDivider(0),ANCHOR_TOPLEFT)<DzFrameGetPointY(a.getTextFrame(2),ANCHOR_TOPLEFT)-DzFrameGetRealHeight(a.getTextFrame(2)),"divider below wrapped subtitle");
            check(DzFrameGetPointY(a.getTextFrame(3),ANCHOR_TOPLEFT)<DzFrameGetPointY(a.getDivider(1),ANCHOR_TOPLEFT),"footer follows minor divider");
            oldHeight=a.getHeight(); stableRoot=a.getRoot(); oldVersion=a.getCommittedVersion();
            a.setSubtitle("","").setFooter("");
            check(a.getDividerCount()==2 && a.getSubtitleIcon()!=0 && a.getCommittedVersion()==oldVersion,"pending edit preserves whole old card");
        } else if (stepIndex == 13) {
            dimensions(a,"reduced-card");
            check(a.getHeight()<oldHeight && a.getRoot()==stableRoot,"optional rows removed and root retained");
            check(a.getDividerCount()==1 && a.getDivider(1)==0 && a.getSubtitleIcon()==0,"removed footer and subtitle icon absent");
            a.layoutTitle("紧凑标题");
        } else if (stepIndex == 14) {
            dimensions(a,"card-to-title"); check(a.getDividerCount()==0 && a.getHeaderIcon()==0,"compact clears card decorations");
            a.layoutText("纯文字标题","可选副标题","功能说明正文");
        } else if (stepIndex == 15) {
            dimensions(a,"title-to-text");
            check(a.getDividerCount()==1 && a.getHeaderIcon()==0 && a.getSubtitleIcon()==0,"text has exactly one automatic divider");
            a.layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp","重新变为图文卡","","正文").setScaleX(0.75);
        } else if (stepIndex == 16) {
            dimensions(a,"text-to-card");
            check(a.getDividerCount()==1 && a.getHeaderIcon()!=0,"reused card without footer has one divider");
            check(near(DzFrameGetRealWidth(a.getDivider(0)),0.12*0.75),"divider follows scaled content width");
            a.setWidth(0.03);
        } else if (stepIndex == 17) {
            dimensions(a,"minimum-card");
            check(near(a.getWidth(),0.076*0.75),"header icon reserves minimum readable width");
            check(DzFrameGetPointX(a.getTextFrame(1),ANCHOR_TOPLEFT)+DzFrameGetRealWidth(a.getTextFrame(1))<=a.getWidth()-0.008*0.75+0.00002,"narrow header text stays within root");
            a.layoutTitle("短");
        } else if (stepIndex == 18) {
            dimensions(a,"minimum-card-to-title");
            check(a.getWidth()<0.076*0.75,"compact restores requested width after card minimum");
            a.layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp","待测销毁","","正文").setFooter("即将销毁的排版"); a.destroy();
            check(tooltipV2.liveCount()==0,"decorated pending card destroyed");
            finishScene();
        } else if (stepIndex == 19) {
            dimensions(a,"scene-main"); dimensions(b,"scene-second"); dimensions(c,"scene-third"); dimensions(title,"scene-title");
            dimensions(d,"scene-double-main"); dimensions(e,"scene-double-side");
            check(a.isShown() && b.isShown() && c.isShown() && title.isShown() && d.isShown() && e.isShown(),"final scene shown");
            check(a.getDividerCount()==2 && b.getDividerCount()==1 && c.getDividerCount()==1 && d.getDividerCount()==2 && e.getDividerCount()==1,"scene automatic separator counts");
            oldVersion = tooltipV2.getActiveDraws();
        } else if (stepIndex == 20) {
            check(tooltipV2.getActiveDraws()==oldVersion,"idle render callback performs zero work");
            a.show(false); check(!b.isShown() && !c.isShown(),"dependency visibility refreshes without render work");
            a.show(true); check(b.isShown() && c.isShown(),"dependency visibility restores without render work");
            cards.destroy(); doubleGroup.destroy();
            a.destroy(); b.destroy(); c.destroy(); d.destroy(); e.destroy(); title.destroy();
            check(tipUI.begin(1001),"hub begin owner A");
            a = tipUI.slot(0).layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp","托管主卡","主动技能","右侧主卡保持稳定根帧。");
            b = tipUI.slot(1).layoutText("上层副卡","","两列叠放，上层卡片。");
            c = tipUI.slot(2).layoutText("下层副卡","","两列叠放，下层卡片。");
            poolRoot = a.getRoot();
            check(tipUI.slot(3)==0,"pool rejects fourth slot");
            tipUI.commit();
        } else if (stepIndex == 21) {
            check(a.isReady() && b.isReady() && c.isReady(),"hub prepares all three slots");
            check(a.isShown() && b.isShown() && c.isShown(),"hub shows three slots");
            check(tipUI.getAllocatedCount()==3,"pool has exactly three instances");
            check(near(tipUI.getWidth(),a.getWidth()+RMaxBJ(b.getWidth(),c.getWidth())+0.012*a.getScaleX()),"three slots occupy two columns");
            check(near(DzFrameGetPointY(c.getRoot(),ANCHOR_BOTTOMRIGHT),DzFrameGetPointY(a.getRoot(),ANCHOR_BOTTOMRIGHT)),"main and lower side share bottom");
            check(near(DzFrameGetPointY(b.getRoot(),ANCHOR_BOTTOMRIGHT),DzFrameGetPointY(c.getRoot(),ANCHOR_BOTTOMRIGHT)+c.getHeight()+0.012),"upper side stacks above lower side");
            check(tipUI.isNativeHidden(),"default hub avoids native tooltip");
            check(near(DzFrameGetPointX(DzFrameGetTooltip(),ANCHOR_BOTTOMRIGHT),0),"native tooltip moved to origin");
            tipUI.begin(1002); a = tipUI.slot(0).layoutText("新的所有者","","旧离开事件不得隐藏本卡。"); tipUI.commit();
            tipUI.hideByOwner(1001);
            check(tipUI.getOwner()==1002,"late leave A preserves owner B");
        } else if (stepIndex == 22) {
            check(a.isShown() && !b.isShown() && !c.isShown(),"new one-card session hides unused slots");
            check(a.getRoot()==poolRoot && tipUI.getAllocatedCount()==3,"session reuses existing root");
            tipUI.hideByOwner(1002);
            check(!a.isShown() && !tipUI.isNativeHidden(),"matching owner hides and restores native");
            check(near(DzFrameGetPointX(DzFrameGetTooltip(),ANCHOR_BOTTOMRIGHT),0.8),"native horizontal home restored");
            check(near(DzFrameGetPointY(DzFrameGetTooltip(),ANCHOR_BOTTOMRIGHT),0.1625),"native vertical home restored");
            probe = DzCreateFrameByTagName("FRAME","TooltipHubProbe",DzGetGameUI(),"",0);
            DzFrameSetSize(probe,0.04,0.04); DzFrameSetAbsolutePoint(probe,ANCHOR_CENTER,0.03,0.55);
            tipUI.begin(1003); a = tipUI.slot(0).layoutText("左上角翻侧测试","","空间不足时自动移到图标右侧并防止出屏。");
            tipUI.placeNearFrame(probe,true); tipUI.commit();
        } else if (stepIndex == 23) {
            check(a.isShown(),"near-frame card shown");
            check(DzFrameGetPointX(a.getRoot(),ANCHOR_BOTTOMRIGHT)-a.getWidth() >= 0.0499,"near left edge flips card to right");
            check(DzFrameGetPointY(a.getRoot(),ANCHOR_BOTTOMRIGHT)+a.getHeight() <= 0.5901,"near top edge clamps card");
            check(!tipUI.isNativeHidden(),"near frame does not claim native corner");
            tipUI.begin(1004); a = tipUI.slot(0).layoutText("顶对齐","","第一张"); b = tipUI.slot(1).layoutText("对比","","第二张");
            a.setScaleX(0.75); b.setScaleX(0.75); tipUI.setPosition(0.78,0.55,true); tipUI.commit();
        } else if (stepIndex == 24) {
            check(near(DzFrameGetPointY(a.getRoot(),ANCHOR_TOPRIGHT),DzFrameGetPointY(b.getRoot(),ANCHOR_TOPRIGHT)),"hub top alignment");
            check(near(tipUI.getWidth(),a.getWidth()+b.getWidth()+0.012*0.75),"hub gap follows scale");
            tipUI.placeLeftOfNative();
        } else if (stepIndex == 25) {
            check(!tipUI.isNativeHidden() && a.isShown(),"native attachment keeps original visible");
            check(near(DzFrameGetPointY(a.getRoot(),ANCHOR_BOTTOMRIGHT),0.1625),"native attachment bottom aligned");
            oldVersion = tooltipV2.getActiveDraws(); hubDraws = tipUI.getActiveDraws();
        } else if (stepIndex == 26) {
            check(oldVersion==tooltipV2.getActiveDraws() && hubDraws==tipUI.getActiveDraws(),"core and hub idle callbacks do zero layout work");
            tipUI.hideAll(); DzDestroyFrame(probe); probe = 0;
            check(tooltipV2.liveCount()==3,"hidden pool permanently retains only three roots");
            tipUI.begin(1005);
            a = tipUI.slot(0).layoutCard("ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","|cffffd580守护印记|r","史诗装备 / 护符","生命值  +800|n护甲  +12|n|n受到致命伤害时获得护盾。").setFooter("已收集  /  点击查看套装");
            b = tipUI.slot(1).layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp","|cff95c9f0闪烁  [D]|r","主动技能 / 位移","向指定方向闪烁一段距离。|n冷却时间  8 秒").addMeta(TIPV2_ICON_MANA,"50").addMeta(TIPV2_ICON_COOLDOWN,"8秒").addMeta(TIPV2_ICON_RANGE,"600");
            c = tipUI.slot(2).layoutText("|cffbda5e8属性说明|r","窄卡 / 实测收缩","|cff80d49a攻击速度 +20%|r|n提高攻击频率。").setNarrowWidth(0.13,TIPV2_TEST_CARD_WIDTH);
            tipUI.commit();
        } else if (stepIndex == 27) {
            check(a.isShown() && b.isShown() && c.isShown(),"final pooled scene shown");
            check(near(a.getWidth(),0.2385*a.getScaleX()),"default outer width matches LuaLib 0.2385");
            check(near(DzFrameGetRealWidth(a.getRoot()),0.2385*a.getScaleX()),"native outer width matches LuaLib 0.2385");
            check(b.getMetaCount()==3,"metadata renders three groups");
            check(DzFrameGetRealHeight(b.getMetaText(2))>0.001,"metadata third label measured");
            check(near(DzFrameGetRealHeight(b.getMetaIcon(0)),15.0*0.18/312.0),"metadata icon uses 15 pixel geometry");
            check(DzFrameGetPointX(b.getMetaText(2),ANCHOR_TOPLEFT)+DzFrameGetRealWidth(b.getMetaText(2)) < b.getWidth(),"metadata stays inside header");
            check(c.getWidth() >= 0.1459*c.getScaleX() && c.getWidth() < a.getWidth(),"narrow card shrinks within measured limits");
            check(DzFrameGetRealHeight(c.getSlice(1))>0.0001,"narrow card middle remains positive");
            tipUI.begin(1005);
            a = tipUI.slot(0).layoutCard("ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","守护套装","已收集 5 / 10","两件：提高生命值。|n四件：获得护盾。").setFooter("灰色图标为尚未拥有的部件。");
            gridBlock = a.addGrid(4,0.025);
            for (0 <= i < 10) { check(a.addGridCell(gridBlock,"ReplaceableTextures\\CommandButtons\\BTNArcaniteMelee.blp","部件"+I2S(i+1),ModuloInteger(i,2)==0),"grid append cell"); }
            b = tipUI.slot(1).layoutCard("ReplaceableTextures\\CommandButtons\\BTNBlink.blp","闪烁  [D]","","向指定方向闪烁。").addMeta(TIPV2_ICON_MANA,"50");
            c = tipUI.slot(2).layoutText("属性说明","窄卡 / 实测收缩","攻击速度 +20%").setNarrowWidth(0.13,TIPV2_TEST_CARD_WIDTH);
            tipUI.commit();
        } else if (stepIndex == 28) {
            check(a.isReady() && a.getGridIcon(gridBlock,9)!=0,"grid ten cells committed");
            check(DzFrameGetRealHeight(a.getGridCaption(gridBlock,0))>0.001,"grid caption measured");
            check(DzFrameGetAlpha(a.getGridShadow(gridBlock,1))==255,"unowned grid shadow retains alpha after reveal");
            check(DzFrameGetPointY(a.getGridIcon(gridBlock,4),ANCHOR_TOPLEFT)<DzFrameGetPointY(a.getGridIcon(gridBlock,0),ANCHOR_TOPLEFT),"grid wraps into another row");
            check(b.getMetaCount()==1,"metadata switches from three groups to one");
            tipUI.begin(1005); a = tipUI.slot(0).layoutText("短网格","","只保留一个部件"); gridBlock = a.addGrid(4,0.025);
            a.addGridCell(gridBlock,"ReplaceableTextures\\CommandButtons\\BTNBlink.blp","新部件",true); tipUI.commit();
            check(a.getGridIcon(gridBlock,9)!=0,"previous grid remains until atomic commit");
        } else if (stepIndex == 29) {
            check(a.isReady() && a.getGridIcon(gridBlock,0)!=0 && a.getGridIcon(gridBlock,9)==0,"grid shrink removes stale cells");
            gridImage = a.getGridIcon(gridBlock,0);
            a.show(false); a.show(true);
            check(DzFrameGetAlpha(a.getGridShadow(gridBlock,0))==0,"owned shadow remains clear after reshow");
            tipUI.begin(1005); a = tipUI.slot(0).layoutText("普通文本","切换后没有图标残留","网格与元数据均已移除。"); tipUI.commit();
        } else if (stepIndex == 30) {
            check(a.isReady() && a.getGridIcon(gridBlock,0)==0,"text layout hides former grid bank");
            check(a.getMetaCount()==0,"plain subtitle has no stale metadata");
            check(tooltipV2Grid.liveCount()==1,"grid object retained for slot reuse");
            pooledScene();
        } else if (stepIndex == 31) {
            check(a.isReady() && a.getGridIcon(gridBlock,0)==gridImage,"grid native frames reused after text roundtrip");
            check(a.getRoot()==poolRoot && tooltipV2Grid.liveCount()==1,"grid roundtrip preserves root and allocation count");
            check(a.isShown() && b.isShown() && c.isShown(),"grid metadata narrow scene visible together");
            temp = tooltipV2.create().layoutText("临时网格","","销毁覆盖");
            i = temp.addGrid(2,0.025); temp.addGridCell(i,"ReplaceableTextures\\CommandButtons\\BTNBlink.blp","",false); temp.destroy();
            check(tooltipV2Grid.liveCount()==1,"pending grid ownership destroyed without leakage");
            d = tooltipV2.create().layoutText("容量与清理","","完整创建32个网格图标。");
            i = d.addGrid(8,0.012);
            for (0 <= before < 32) { d.addGridCell(i,"ReplaceableTextures\\CommandButtons\\BTNBlink.blp","",false); }
            check(!d.addGridCell(i,"", "第33格",true),"grid rejects overflow beyond 32 cells");
            d.show(true);
        } else if (stepIndex == 32) {
            check(d.isReady() && d.getGridIcon(4,31)!=0,"all 32 grid cells reach native frame stage");
            check(DzFrameGetParent(d.getGridShadow(4,0))==d.getGridIcon(4,0),"grid shadow is a child above its icon");
            d.destroy(); d = 0;
            check(tooltipV2Grid.liveCount()==1 && tooltipV2.liveCount()==3,"committed grid destruction releases owned frames");
            probe = DzCreateFrameByTagName("FRAME","TooltipHubProbe",DzGetGameUI(),"",0);
            DzFrameSetSize(probe,0.04,0.04); DzFrameSetAbsolutePoint(probe,ANCHOR_CENTER,0.4,0.3);
            tipUI.begin(1010); a = tipUI.slot(0).layoutText("上方居中","","有空间时优先放在控件上方。");
            tipUI.placeNearFrame(probe,true); tipUI.commit();
        } else if (stepIndex == 33) {
            check(a.isReady() && near(DzFrameGetPointX(a.getRoot(),ANCHOR_BOTTOMRIGHT)-a.getWidth()*0.5,0.4),"near frame centers card above control");
            check(near(DzFrameGetPointY(a.getRoot(),ANCHOR_BOTTOMRIGHT),0.332),"above placement preserves vertical gap");
            for (0 <= i < 100) { a = tipUI.showText(1011+ModuloInteger(i,2),"快速切换","","正文"+I2S(i)); }
            check(tipUI.getAllocatedCount()==3,"100 owner changes do not allocate extra roots");
        } else if (stepIndex == 34) {
            check(a.isReady() && DzFrameGetText(a.getTextFrame(0))=="正文99","rapid owner changes commit only the latest content");
            tipUI.hideByOwner(1011); check(a.isShown() && tipUI.getOwner()==1012,"stale owner cannot hide latest after rapid switching");
            DzFrameClearAllPoints(probe); DzFrameSetAbsolutePoint(probe,ANCHOR_CENTER,0.77,0.3);
            tipUI.begin(1013); a = tipUI.slot(0).layoutText("右边缘","","右边缘控件旁的提示应放到左侧。");
            tipUI.placeNearFrame(probe,false); tipUI.commit();
        } else if (stepIndex == 35) {
            check(a.isReady() && DzFrameGetPointX(a.getRoot(),ANCHOR_BOTTOMRIGHT)<0.7501,"right edge control places card on its left");
            check(DzFrameGetPointX(a.getRoot(),ANCHOR_BOTTOMRIGHT)-a.getWidth()>0.0099,"left placement stays on screen");
            DzDestroyFrame(probe); probe = 0;
            pooledScene();
        } else if (stepIndex == 36) {
            check(a.isShown() && b.isShown() && c.isShown() && tipUI.getAllocatedCount()==3,"complete gate scene visible with three reused roots");
            check(DzFrameGetAlpha(a.getGridShadow(gridBlock,1))==255,"final unowned shadow restored after all transitions");
            Trace("[TIPV2_SUMMARY] checks="+I2S(checks)+" failures="+I2S(failures));
            if (failures==0) { Trace("[TIPV2_READY] pooled-two-column"); Trace("[UT_DONE] tooltip_v2"); }
            DestroyTimer(clock); clock = null; return;
        }
        stepIndex += 1;
    }
    function onInit() {
        hardware.regUpdateEvent(function() -> boolean {
            if (editFrames >= 0) {
                editFrames += 1;
                if (editFrames == 2) {
                    check(!a.isReady(),"measurement still pending before superseding edit");
                    a.setText(0,"测量中的旧版本"); a.setText(0,longText);
                    editedDuringWait = true; editFrames = -1;
                }
            }
            return true;
        });
        UnitTestAutoTimer(1.0,0.0,function() {
            a = tooltipV2.create().layoutTitleDesc("属性说明","智力 +30").show(true);
            check(!a.isShown(),"first show waits for measured layout");
            clock = CreateTimer(); TimerStart(clock,0.8,true,function step);
        },null);
    }
}
//! endzinc
#endif
