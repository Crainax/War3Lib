#ifndef UTTooltipHubIncluded
#define UTTooltipHubIncluded
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/core/table/Hash_UIDefine.j"
//! zinc
library UTTooltipHub requires HeroSelector,UIDialog,TooltipHub,Selector,Museum,SevenDaySign,SpellUtils,UnitTestFramwork {
    private dialogData dialog;
    private uidialog dialogUI;
    private selectData data;
    private selector selection;
    private cardSelector cards;
    private tooltipV2 tip;
    private tooltipV2 side;
    private tooltipV2 lower;
    private uiBtn leftButton;
    private uiBtn rightButton;
    private integer coreIdle;
    private integer hubIdle;
    private timer clock;
    private integer stage = 0;
    private integer checks = 0;
    private integer failures = 0;
    private integer enteredFrame = 0;
    private integer enteredPos = 0;
    private integer leaveFrame = 0;
    private integer firstOwner = 0;
    private integer otherOwner = 987654;
    private string art = "ReplaceableTextures\\CommandButtons\\BTNBlink.blp";

    private function check(boolean value, string label) {
        checks += 1;
        if (value) { Trace("PASS: tooltip_components "+label); }
        else { failures += 1; Trace("FAIL: tooltip_components "+label); }
    }
    // 使用组件实际注册的回调；不模拟系统鼠标，也不重写原生事件上下文。
    private function invoke(integer frame, integer key) {
        uiEvent callback = LoadInteger(HASH_UI,frame,key);
        check(frame != 0 && callback != 0,"registered callback exists");
        if (frame != 0 && callback != 0) { callback.evaluate(frame); }
    }
    private function enter(integer frame) { invoke(frame,HASH_KEY_UI_SIMPLE_EVENT_ENTER); }
    private function leave(integer frame) { invoke(frame,HASH_KEY_UI_SIMPLE_EVENT_LEAVE); }
    private function click(integer frame) { invoke(frame,HASH_KEY_UI_SIMPLE_EVENT_CLICK); }
    private function ready(string label) {
        check(tip.isReady() && tip.isShown(),label+" shown after deferred layout");
        check(tip.getError()==0 && tipUI.getError()==0,label+" no layout error");
    }
    // 副卡刻意高于主卡，检查整组定位。固定非单位横向比例以验证间距。
    private function showButtonTip(integer frame, boolean pair) {
        tipUI.begin(frame);
        tip=tipUI.slot(0).setWidth(0.12).layoutText("主卡","","按钮侧边").setScaleX(0.75);
        if (pair) { side=tipUI.slot(1).setWidth(0.12).layoutText("副卡","","第一行|n第二行|n第三行").setScaleX(0.75); }
        tipUI.placeNearFrameSide(frame);
        tipUI.commit();
    }
    private function checkButtonTip(integer frame, boolean left, boolean pair, string label) {
        real cx=frameCoordinates.centerRealCoordinate(frame,true);
        real cy=frameCoordinates.centerRealCoordinate(frame,false);
        real margin=DzFrameGetRealWidth(frame)*0.5+0.012*tip.getScaleX();
        real right=DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT);
        real bottom=DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT);
        ready(label);
        check(tipUI.owns(frame) && (cx<0.4)==left && DzFrameGetRealWidth(frame)>0,label+" button owner and half");
        if (left) { check(RAbsBJ(right-(cx-margin))<0.0001,label+" exact gap on left"); }
        else { check(RAbsBJ(right-tipUI.getWidth()-(cx+margin))<0.0001,label+" exact gap on right"); }
        check(RAbsBJ(bottom+tipUI.getHeight()*0.5-cy)<0.0001,label+" group vertically centered");
        if (pair) {
            check(side.isReady() && side.isShown() && side.getHeight()>tip.getHeight() &&
                RAbsBJ(DzFrameGetPointY(side.getRoot(),ANCHOR_BOTTOMRIGHT)+side.getHeight()*0.5-cy)<0.0001 &&
                RAbsBJ(DzFrameGetPointX(side.getRoot(),ANCHOR_BOTTOMRIGHT)-side.getWidth()-(right-tipUI.getWidth()))<0.0001,
                label+" taller card defines group height and left edge");
        }
    }
    private function step() {
        integer frame;
        integer i;
        integer block;
        tooltipV2 upper;
        real edge;
        cardSelectorItem card;
        unit probe;
        if (GetLocalPlayer()==Player(0)) {
            if (stage==0) {
                selection = selector.create(Player(0),data);
                check(selection.isExist(),"selector created");
                enter(selection.testHoverFrame(1)); firstOwner=enteredFrame;
                check(firstOwner!=0 && tipUI.owns(firstOwner),"selector owner is hovered image");
                check(GetSelectIconFrameAsync()==0,"borrowed icon cleared after callback");
            } else if (stage==1) {
                ready("selector item");
                check(DzFrameGetText(tip.getTextFrame(1))=="选项1","selector item title");
                check(!tipUI.isNativeHidden(),"near selector preserves native tooltip");
                enter(selection.testHoverFrame(2));
                leave(selection.testHoverFrame(1));
                check(leaveFrame==firstOwner && tipUI.owns(enteredFrame),"late leave A preserves B");
            } else if (stage==2) {
                ready("selector second item");
                click(selection.testHoverFrame(-2));
                check(tipUI.getOwner()==0,"next page revokes current owner before render");
                enter(selection.testHoverFrame(1));
                check(enteredPos==13,"next page callback uses rebound item");
            } else if (stage==3) {
                ready("selector next page");
                enter(selection.testHoverFrame(-1));
                check(tipUI.owns(selection.testHoverFrame(-1)),"previous page title owner");
            } else if (stage==4) {
                ready("previous page title");
                check(DzFrameGetText(tip.getTextFrame(0))=="上一页","previous title copy");
                click(selection.testHoverFrame(-1));
                check(tipUI.getOwner()==0,"previous page clears title");
                enter(selection.testHoverFrame(-2));
            } else if (stage==5) {
                ready("next page title");
                check(DzFrameGetText(tip.getTextFrame(0))=="下一页","next title copy");
                leave(selection.testHoverFrame(-2));
                check(tipUI.getOwner()==0,"next title leave clears");
                enter(selection.testHoverFrame(0));
            } else if (stage==6) {
                ready("selector close title");
                check(DzFrameGetText(tip.getTextFrame(0))=="关闭选择","close title copy");
                selection.destroy(); data.uiSelector=0; selection=0;
                check(tipUI.getOwner()==0,"selector destroy clears close owner");
                selection=selector.create(Player(0),data); enter(selection.testHoverFrame(1)); enter(selection.testHoverFrame(2)); leave(selection.testHoverFrame(1));
                firstOwner=enteredFrame;
                tip=tipUI.showTitle(otherOwner,"另一面板");
                selection.destroy(); data.uiSelector=0; selection=0;
                check(leaveFrame==firstOwner && tipUI.owns(otherOwner),"destroy compensated leave preserves other owner");
                tipUI.hideAll();
                museumUI.show(Player(0)); enter(museumUI.testCloseFrame());
            } else if (stage==7) {
                ready("museum close");
                check(tipUI.owns(museumUI.testCloseFrame()),"museum close owns session");
                museumUI.hide(Player(0));
                check(tipUI.getOwner()==0,"museum hide clears close owner");
                museumUI.show(Player(0)); enter(museumUI.testCloseFrame());
                tip=tipUI.showTitle(otherOwner,"保留另一面板提示"); museumUI.hide(Player(0));
                check(tipUI.owns(otherOwner),"museum hide preserves foreign owner");
                tipUI.hideAll(); sevenDaySignUI.show(Player(0)); enter(sevenDaySignUI.testHoverFrame(1));
            } else if (stage==8) {
                ready("sign reward");
                check(tip.getHeaderIcon()!=0,"sign uses image card");
                check(DzFrameGetText(tip.getTextFrame(0))=="签到奖励正文","sign body from reward config");
                sevenDaySignUI.refreshForPlayer(Player(0));
                check(tipUI.owns(sevenDaySignUI.testHoverFrame(1)),"same day refresh keeps owner");
            } else if (stage==9) {
                ready("sign refreshed reward");
                enter(sevenDaySignUI.testHoverFrame(-1)); leave(sevenDaySignUI.testHoverFrame(1));
                check(tipUI.owns(sevenDaySignUI.testHoverFrame(-1)),"sign late reward leave preserves VIP");
            } else if (stage==10) {
                ready("sign VIP");
                check(DzFrameGetText(tip.getTextFrame(0))!="","VIP body exists");
                enter(sevenDaySignUI.testHoverFrame(0));
            } else if (stage==11) {
                ready("sign close");
                sevenDaySignUI.hide(Player(0));
                check(tipUI.getOwner()==0,"sign hide clears close owner");
                sevenDaySignUI.show(Player(0)); enter(sevenDaySignUI.testHoverFrame(1));
                tip=tipUI.showTitle(otherOwner,"外部会话"); sevenDaySignUI.hide(Player(0));
                check(tipUI.owns(otherOwner),"sign hide preserves foreign owner");
                tipUI.hideAll(); cards=cardSelector.create(777,1,2); cards.canFold=true;
                cards.setHeader("测试选择",true,false,"",false,"",false,"");
                for (1 <= i <= 2) {
                    card=cards.getItem(i); card.artwork.setTexture(art); card.heading.setText("卡牌"+I2S(i));
                    card.setDescription("用于验证悬停、收起与刷新期间的提示清理。");
                }
            } else if (stage==12) {
                check(cards.isExist(),"card selector created");
                cards.enter(1); frame=cards.getItem(1).button.ui;
                tip=tipUI.showTitle(frame,"卡牌1"); cards.leave();
                check(tipUI.getOwner()==0,"card leave clears button owner");
                cards.enter(1); frame=cards.getItem(1).artwork.mainImage.ui;
                tip=tipUI.showTitle(frame,"卡牌图标"); cards.enter(2);
                check(tipUI.getOwner()==0,"card change clears previous image owner");
                frame=cards.getItem(2).button.ui; tip=tipUI.showTitle(frame,"收起前"); cards.click(-4);
                check(tipUI.getOwner()==0,"fold clears card owner");
                cards.click(-4); cards.enter(1); frame=cards.getItem(1).button.ui;
                tip=tipUI.showTitle(frame,"等待刷新"); cards.waitForRefresh(true);
                check(tipUI.getOwner()==0,"refresh wait clears owner");
                cards.waitForRefresh(false); cards.enter(1);
                tip=tipUI.showTitle(otherOwner,"外部会话"); cards.destroy(); cards=0;
                check(tipUI.owns(otherOwner),"card destruction preserves other owner");
                tipUI.hideAll(); cards=cardSelector.create(778,1,2);
            } else if (stage==13) {
                frame=cards.getItem(1).faceTop.ui; tip=tipUI.showTitle(frame,"直接销毁");
                cards.destroy(); cards=0;
                check(tipUI.getOwner()==0,"card destruction clears face owner");
                // 保留实际大面板与重叠卡供独立视觉场次检查层级。
                museumUI.show(Player(0));
                tip=tipUI.showCard(otherOwner,art,"图鉴上层 Tooltip","实际 Museum 面板","这张卡覆盖图鉴内容区。|n标题、图标、正文和分隔线应完整显示。");
                tip.setFooter("组件生命周期与层级回归"); tipUI.setPosition(0.55,0.34,false);
            } else if (stage==14) {
                ready("museum overlapping card");
                check(tipUI.getAllocatedCount()==1,"all single cards reuse one root");
                if (failures==0) { Trace("[TIPCOMP_READY] museum-overlay"); }
            } else if (stage==15) {
                museumUI.hide(Player(0)); selection=selector.create(Player(0),data);
                enter(selection.testHoverFrame(1));
                tipUI.begin(enteredFrame);
                tip=tipUI.slot(0).setWidth(0.06).layoutText("主卡","","两卡侧排");
                tipUI.slot(1).setWidth(0.06).layoutText("副卡","","面板底对齐");
                tipUI.placeNearFrameInPanel(enteredFrame,selection.getMainFrame()); tipUI.commit();
            } else if (stage==16) {
                ready("selector panel fallback");
                check(RAbsBJ(DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-(frameCoordinates.centerRealCoordinate(selection.getMainFrame(),false)-DzFrameGetRealHeight(selection.getMainFrame())*0.5))<0.0001,"two cards align with panel bottom rather than icon bottom");
                check(DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)<frameCoordinates.centerRealCoordinate(selection.getMainFrame(),true)-DzFrameGetRealWidth(selection.getMainFrame())*0.5,"two cards fit left of full selector panel");
            } else if (stage==17) {
                selection.destroy(); data.uiSelector=0; selection=0;
                check(tipUI.getOwner()==0,"destroy clears panel-anchored pair");
            } else if (stage==18) {
                tipUI.begin(firstOwner); tip = tipUI.slot(0);
                tipUI.hideByOwner(firstOwner);
                check(tipUI.slot(1)==0,"cancelled build refuses further slots");
                tipUI.commit();
                check(tipUI.getOwner()==0,"cancelled build cannot commit");
                tipUI.begin(otherOwner);
                tip=tipUI.slot(0).layoutText("替换卡","","正文").setFormula("公式").setFooter("页脚").setSection(2,"短套装");
                tipUI.slot(1).layoutText("左上","","标准卡");
                tipUI.slot(2).setWidth(0.10).layoutText("左下","","窄卡");
                tipUI.commit();
            } else if (stage==19) {
                ready("card replaces cancelled build");
                check(tip.getDividerCount()==4,"three independent secondary sections");
                tip.show(false); tip.show(true);
                check(DzFrameGetAlpha(tip.getDivider(1))==115 && DzFrameGetAlpha(tip.getDivider(2))==115 && DzFrameGetAlpha(tip.getDivider(3))==115 && DzFrameGetAlpha(tip.getDivider(0))==173,"all divider alphas restored");
                upper=tipUI.testActiveSlot(1); lower=tipUI.testActiveSlot(2);
                edge=DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-tip.getWidth()-0.012*tip.getScaleX();
                check(upper.getWidth()>lower.getWidth() && RAbsBJ(DzFrameGetPointX(upper.getRoot(),ANCHOR_BOTTOMRIGHT)-edge)<0.0001 && RAbsBJ(DzFrameGetPointX(lower.getRoot(),ANCHOR_BOTTOMRIGHT)-edge)<0.0001,"unequal left cards align right");
                check(RAbsBJ(DzFrameGetPointY(upper.getRoot(),ANCHOR_BOTTOMRIGHT)-DzFrameGetPointY(lower.getRoot(),ANCHOR_BOTTOMRIGHT)-lower.getHeight()-0.012)<0.0001,"left cards vertically separated");
                check(RAbsBJ(tipUI.getWidth()-tip.getWidth()-upper.getWidth()-0.012*tip.getScaleX())<0.0001 && RAbsBJ(tipUI.getHeight()-RMaxBJ(tip.getHeight(),upper.getHeight()+0.012+lower.getHeight()))<0.0001,"unequal three-card bounds");
                tipUI.hideByOwner(firstOwner);
                check(tipUI.owns(otherOwner),"late reserved owner leave preserves replacement");
                tipUI.hideByOwner(otherOwner);
                check(tipUI.getOwner()==0,"leave revokes owner immediately, visual cleanup deferred to draw");
                dialogUI=uidialog.create(Player(0),dialog); dialog.uiDialog=dialogUI;
                enter(dialogUI.getItemFrame(1)); firstOwner=enteredFrame;
                check(GetUIDialogFrameAsync()==0,"dialog borrowed frame cleared after enter");
            } else if (stage==20) {
                ready("dialog first item");
                enter(dialogUI.getItemFrame(2)); leave(dialogUI.getItemFrame(1));
                check(tipUI.owns(enteredFrame),"dialog late A leave preserves B");
                firstOwner=enteredFrame;
                dialogUI.destroy(); dialog.uiDialog=0; dialogUI=0;
                check(leaveFrame==firstOwner && tipUI.getOwner()==0,"dialog destroy compensates B owner after late A leave");
                check(GetUIDialogFrameAsync()==0,"dialog borrowed frame cleared after destroy");
                dialogUI=uidialog.create(Player(0),dialog); dialog.uiDialog=dialogUI;
                enter(dialogUI.getItemFrame(1)); firstOwner=enteredFrame;
                click(dialogUI.testPagerFrame(true));
                check(leaveFrame==firstOwner && tipUI.getOwner()==0,"dialog paging clears old button owner before rebind");
                check(dialogUI.getItemFrame(1)==0,"dialog old page position is no longer borrowable");
                click(dialogUI.testPagerFrame(false));
                enter(dialogUI.getItemFrame(2)); firstOwner=enteredFrame;
                dialogUI.refresh();
                check(leaveFrame==firstOwner && tipUI.getOwner()==0,"dialog content refresh clears hover");
                enter(dialogUI.getItemFrame(2));
                tip=tipUI.showTitle(otherOwner,"另一面板");
                dialogUI.destroy(); dialog.uiDialog=0; dialogUI=0;
                check(tipUI.owns(otherOwner),"dialog destroy preserves foreign owner");
            } else if (stage==21) {
                museumUI.hide(Player(0)); tipUI.hideAll();
                heroSelectorUI.show(Player(0));
                click(heroSelectorUI.testFrame(0,1));
                enter(heroSelectorUI.testFrame(1,1)); firstOwner=enteredFrame;
                check(heroData.argsFrame==0 && tipUI.owns(firstOwner),"hero selector borrowed frame cleared after enter");
            } else if (stage==22) {
                ready("hero selector talent card");
                enter(heroSelectorUI.testFrame(3,1)); leave(heroSelectorUI.testFrame(1,1));
                check(heroData.argsFrame==0 && tipUI.owns(enteredFrame),"hero selector late talent leave preserves skill");
                click(heroSelectorUI.testFrame(0,2));
                check(tipUI.getOwner()==0,"hero rebind clears right icon session");
                enter(heroSelectorUI.testFrame(4,1));
            } else if (stage==23) {
                ready("hero selector equipment card");
                enter(heroSelectorUI.testFrame(5,0)); leave(heroSelectorUI.testFrame(4,1));
                check(heroData.argsFrame==0 && tipUI.owns(enteredFrame),"hero BP owner survives late equipment leave");
            } else if (stage==24) {
                ready("hero selector BP card");
                heroSelectorUI.hide(Player(0));
                check(tipUI.getOwner()==0,"hero selector hide clears BP owner");
            } else if (stage==25) {
                heroSelectorUI.show(Player(0)); click(heroSelectorUI.testFrame(0,1));
                enter(heroSelectorUI.testFrame(1,1));
            } else if (stage==26) {
                tip=tipUI.showTitle(otherOwner,"外部提示");
                heroSelectorUI.hide(Player(0));
                check(tipUI.owns(otherOwner),"hero selector hide preserves foreign owner");
            } else if (stage==27) {
                tipUI.begin(otherOwner);
                tip=tipUI.slot(0).layoutText("50格愿望单","容量回归","保留全部五十个目标图标。");
                check(tip.addGrid(5,0.022)==4,"single grid allocated");
            } else if (stage>=28 && stage<=37) {
                // 每次只填一行，避免测试日志及面板构造合计触及JASS执行上限。
                block=4;
                for (0 <= i < 5) { check(tip.addGridCell(block,art,"",ModuloInteger(i,2)==0),"50 grid cell added"); }
                if (stage==37) {
                    tip.setFooter("完整网格应保持在屏幕内，文本及三切片不得裁切。");
                    tipUI.commit();
                }
            } else if (stage==38) {
                ready("fifty cell grid");
                check(tipUI.getHeight()<0.58 && tip.getGridIcon(4,0)!=0 && tip.getGridIcon(4,49)!=0,"all fifty grid cells fit viewport");
                if (failures==0) { ClearTextMessages(); Trace("[TIPCOMP_READY] fifty-grid"); }
            } else if (stage==39) {
                tipUI.hideAll();
                check(!tip.isShown() && tipUI.getOwner()==0,"final cleanup hides pool");
                tipUI.begin(3001); tip=tipUI.slot(0).layoutCard(art,"双卡主卡","","定宽正文");
                side=tipUI.slot(1).layoutText("副卡","","两行说明|n第二行"); tipUI.commit();
                check(tipUI.isNativeHidden() && DzFrameGetPointX(DzFrameGetTooltip(),ANCHOR_BOTTOMRIGHT)==0,"native avoided in commit frame");
            } else if (stage==40) {
                ready("pair main"); check(side.isReady() && side.isShown(),"pair side ready together");
                check(RAbsBJ(tipUI.getWidth()-tip.getWidth()-side.getWidth()-0.012*tip.getScaleX())<0.0001,"pair width includes exact gap");
                check(RAbsBJ(DzFrameGetPointX(side.getRoot(),ANCHOR_BOTTOMRIGHT)-DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)+tip.getWidth()+0.012*tip.getScaleX())<0.0001,"pair uses stable absolute roots");
                tipUI.begin(3002); tip=tipUI.slot(0).layoutText("三卡主卡","","右侧");
                side=tipUI.slot(1).layoutText("上卡","","左上"); lower=tipUI.slot(2).layoutText("下卡","","左下"); tipUI.commit();
                check(tip.isShown() && side.isShown(),"same-region owner switch retains fronts");
            } else if (stage==41) {
                ready("triple main"); check(side.isReady() && lower.isReady() && lower.isShown(),"three-card barrier");
                check(RAbsBJ(tipUI.getWidth()-tip.getWidth()-RMaxBJ(side.getWidth(),lower.getWidth())-0.012*tip.getScaleX())<0.0001,"triple occupies two columns");
                check(RAbsBJ(DzFrameGetPointY(side.getRoot(),ANCHOR_BOTTOMRIGHT)-DzFrameGetPointY(lower.getRoot(),ANCHOR_BOTTOMRIGHT)-lower.getHeight()-0.012)<0.0001,"left cards stack without overlap");
                tip=tipUI.showText(3003,"单卡替换","","未借出的副卡应当关闭。");
                check(!side.isShown() && !lower.isShown(),"switch to single hides excess slots immediately");
                tipUI.hideByOwner(3002); check(tipUI.owns(3003),"late leave cannot revoke new owner");
            } else if (stage==42) {
                ready("single replacement"); tipUI.hideByOwner(3003);
                check(tipUI.getOwner()==0 && tip.isShown() && tipUI.isNativeHidden(),"leave waits one draw for successor");
                tip=tipUI.showText(3004,"同帧接管","","不恢复原生黑框，也不熄灭旧卡。");
                check(tip.isShown() && tipUI.isNativeHidden(),"same-frame enter cancels deferred leave");
            } else if (stage==43) {
                ready("leave-enter handoff"); tipUI.hideByOwner(3004);
            } else if (stage==44) {
                check(!tip.isShown() && !tipUI.isNativeHidden(),"true leave hides at next draw");
                check(RAbsBJ(DzFrameGetPointX(DzFrameGetTooltip(),ANCHOR_BOTTOMRIGHT)-0.8)<0.0001,"native home restored after true leave");
                tipUI.begin(3005); tip=tipUI.slot(0).layoutText("顶部主卡","","主卡正文");
                side=tipUI.slot(1).layoutText("顶部副卡","","上方"); lower=tipUI.slot(2).layoutText("下方副卡","","下方");
                tip.setScaleX(0.75); side.setScaleX(0.75); lower.setScaleX(0.75);
                tipUI.setPosition(0.78,0.55,true); tipUI.commit();
            } else if (stage==45) {
                ready("top aligned triple");
                check(RAbsBJ(DzFrameGetPointY(tip.getRoot(),ANCHOR_TOPRIGHT)-DzFrameGetPointY(side.getRoot(),ANCHOR_TOPRIGHT))<0.0001,"main and upper card share top");
                check(RAbsBJ(DzFrameGetPointY(side.getRoot(),ANCHOR_TOPRIGHT)-side.getHeight()-0.012-DzFrameGetPointY(lower.getRoot(),ANCHOR_TOPRIGHT))<0.0001,"lower card follows upper card");
                check(tipUI.getAllocatedCount()==3,"all scenes reuse exactly three roots");
                if (failures==0) { ClearTextMessages(); Trace("[TIPCOMP_READY] top-triple"); }
                coreIdle=tooltipV2.getActiveDraws(); hubIdle=tipUI.getActiveDraws();
            } else if (stage==46) {
                check(coreIdle==tooltipV2.getActiveDraws() && hubIdle==tipUI.getActiveDraws(),"idle frames perform zero core or hub traversals");
                tipUI.hideAll();
                leftButton=uiBtn.createBlank(DzGetGameUI()).setSize(0.036,0.036).setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,-0.12,-0.05);
                rightButton=uiBtn.createBlank(DzGetGameUI()).setSize(0.036,0.036).setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,0.12,0.05);
            } else if (stage==47) {
                showButtonTip(leftButton.ui,false);
            } else if (stage==48) {
                checkButtonTip(leftButton.ui,true,false,"left single");
                showButtonTip(rightButton.ui,false);
                check(!tip.isShown(),"switching buttons hides the previous front");
                leftButton.clearPoint().setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,-0.38,-0.28);
            } else if (stage==49) {
                checkButtonTip(rightButton.ui,false,false,"right single");
                showButtonTip(leftButton.ui,true);
                rightButton.clearPoint().setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,0.38,0.28);
            } else if (stage==50) {
                checkButtonTip(leftButton.ui,true,true,"lower left pair");
                check(DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-tipUI.getWidth()<0.01 &&
                    DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT)<0.01,"pair crosses left and bottom bounds");
                showButtonTip(rightButton.ui,true);
                leftButton.clearPoint().setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,0,0);
            } else if (stage==51) {
                checkButtonTip(rightButton.ui,false,true,"upper right pair");
                check(DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)>0.79 &&
                    DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT)+tipUI.getHeight()>0.59,"pair crosses right and top bounds");
                showButtonTip(leftButton.ui,false);
            } else if (stage==52) {
                checkButtonTip(leftButton.ui,false,false,"center line single");
                tipUI.begin(leftButton.ui);
                // 模拟 5:4 双列提示，左列超过屏幕时主卡仍保持指定边距。
                tip=tipUI.slot(0).layoutText("固定边距","","物品").setScaleX(16./15.);
                side=tipUI.slot(1).layoutText("副卡","","套装").setScaleX(16./15.);
                tipUI.placeNativeInset(0.28425);
                tipUI.commit();
                check(tipUI.isNativeHidden(),"inset hides native immediately");
            } else if (stage==53) {
                ready("native inset");
                check(RAbsBJ(DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-0.4968)<0.0001 &&
                    RAbsBJ(DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-0.1675)<0.0001 &&
                    tipUI.isNativeHidden(),"inset scales from right at default bottom");
                tipUI.begin(leftButton.ui);
                tip=tipUI.slot(0).layoutText("右侧","","一行").setScaleX(0.75);
                tipUI.placeRightOfFrameBottom(leftButton.ui);
                tipUI.commit();
                check(!tipUI.isNativeHidden(),"right side restores native immediately");
            } else if (stage==54 || stage==55) {
                ready("right bottom");
                check(RAbsBJ(DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-tipUI.getWidth()-0.4195)<0.0001 &&
                    RAbsBJ(DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-0.282)<0.0001,
                    "right bottom stays fixed across height changes");
                if (stage==54) {
                    tipUI.begin(leftButton.ui);
                    tip=tipUI.slot(0).layoutText("右侧","","第一行|n第二行|n第三行").setScaleX(0.75);
                    tipUI.placeRightOfFrameBottom(leftButton.ui);
                    tipUI.commit();
                } else {
                    tip=tipUI.showText(rightButton.ui,"默认","","切换来源");
                }
            } else if (stage==56) {
                ready("default after anchored tooltip");
                check(RAbsBJ(DzFrameGetPointX(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-0.786)<0.0001 &&
                    RAbsBJ(DzFrameGetPointY(tip.getRoot(),ANCHOR_BOTTOMRIGHT)-0.1675)<0.0001 &&
                    tipUI.isNativeHidden(),"default placement and native avoidance restored");
                tipUI.hideAll();
                leftButton.destroy(); leftButton=0;
                rightButton.destroy(); rightButton=0;
            }
        }
        if (stage==56) {
            probe=CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE),'hfoo',0,0,0);
            check(probe!=null,"synchronized unit remains available after local UI");
            Trace("[TIPCOMP_SYNC] unit="+I2S(GetHandleId(probe)));
            RemoveUnit(probe); probe=null;
            data.destroy(); data=0; dialog.destroy(); dialog=0;
            DestroyTrigger(heroData.trRightEnter); heroData.trRightEnter=null;
            DestroyTrigger(heroData.trRightLeave); heroData.trRightLeave=null;
            DestroyTrigger(heroData.trBpEnter); heroData.trBpEnter=null;
            DestroyTrigger(heroData.trBpLeave); heroData.trBpLeave=null;
            Trace("[TIPCOMP_SUMMARY] checks="+I2S(checks)+" failures="+I2S(failures));
            if (failures==0) { Trace("[UT_DONE] tooltip_components"); }
            DestroyTimer(clock); clock=null; return;
        }
        stage+=1;
    }
    function onInit() {
        integer i;
        // 全端同步配置fixture和经典trigger，P1本地只触发展示回调。
        heroData.size=2;
        for (1 <= i <= 2) {
            heroData[i].name="测试英雄"+I2S(i); heroData[i].icon=art;
            heroData[i].text2="Tooltip所有权回归";
            heroData[i].talentCount=1; heroData.talentIcon[i][1]=art;
            heroData[i].skillCount=1; heroData.skillIcon[i][1]=art;
            heroData[i].equitCount=1; heroData.equitIcon[i][1]=art;
        }
        heroData.trRightEnter=CreateTrigger();
        TriggerAddCondition(heroData.trRightEnter,Condition(function() -> boolean {
            enteredFrame=heroData.argsFrame;
            tip=tipUI.showCard(enteredFrame,art,"英雄推荐内容","实际回调","图标帧是本次会话owner。");
            tipUI.placeNearFrame(enteredFrame,false); return false;
        }));
        heroData.trRightLeave=CreateTrigger();
        TriggerAddCondition(heroData.trRightLeave,Condition(function() -> boolean {
            leaveFrame=heroData.argsFrame; tipUI.hideByOwner(leaveFrame); return false;
        }));
        heroData.trBpEnter=CreateTrigger();
        TriggerAddCondition(heroData.trBpEnter,Condition(function() -> boolean {
            enteredFrame=heroData.argsFrame;
            tip=tipUI.showText(enteredFrame,"BP提示","","借用实际BP按钮帧。");
            tipUI.placeNearFrame(enteredFrame,true); return false;
        }));
        heroData.trBpLeave=CreateTrigger();
        TriggerAddCondition(heroData.trBpLeave,Condition(function() -> boolean {
            leaveFrame=heroData.argsFrame; tipUI.hideByOwner(leaveFrame); return false;
        }));
        // 数据与经典触发器全端同步建立；下面只有P1创建和操作展示帧。
        dialog=dialogData.create(Player(0),15); dialog.title="对话框所有权回归";
        dialog.trContent(function() { CallbackUIDialogContent("按钮"+I2S(GetUIDialogPosAsync())); });
        dialog.onEnter(function() {
            enteredFrame=GetUIDialogFrameAsync();
            tip=tipUI.showText(enteredFrame,"对话框提示","","关闭、翻页、刷新与迟到离开保持所有权。");
            tipUI.placeNearFrame(enteredFrame,false);
        });
        dialog.onLeave(function() { leaveFrame=GetUIDialogFrameAsync(); tipUI.hideByOwner(leaveFrame); });
        data=selectData.create(Player(0),14); data.title="Tooltip 组件回归";
        data.reflectName(function() { CallbackSelectContent("选项"+I2S(GetSelectPosAsync())); });
        data.reflectIcon(function() { CallbackSelectContent(art); });
        data.registerEnter(function() {
            enteredFrame=GetSelectIconFrameAsync(); enteredPos=GetSelectPosAsync();
            tip=tipUI.showCard(enteredFrame,art,"选项"+I2S(enteredPos),"悬停回调","按当前图标定位。");
            PlaceSelectTooltipAsync();
        });
        data.registerLeave(function() { leaveFrame=GetSelectIconFrameAsync(); tipUI.hideByOwner(leaveFrame); });
        data.registerClose(function() {});
        museumData.registerAlbum("测试图鉴");
        sevenDaySignData.setReward(1,art,"签到奖励正文");
        sevenDaySignData.setReward(2,art,"第二天奖励");
        UnitTestAutoTimer(1.0,0.0,function() {
            check(data.isExist(),"synchronized fixture allocated");
            check(GetAbilityManaCostAtLevel('Atm1',1)==50,"metadata level one mana");
            check(GetAbilityManaCostAtLevel('Atm1',2)==0,"metadata zero mana remains zero at level two");
            check(GetAbilityManaCostAtLevel('Atm1',3)==125,"metadata level three mana");
            check(GetAbilityCooldownAtLevel('Atm1',1)==8.0,"metadata level one cooldown");
            check(GetAbilityCooldownAtLevel('Atm1',2)==4.0,"metadata level two cooldown");
            check(GetAbilityCooldownAtLevel('Atm1',3)==0.0,"metadata zero cooldown remains zero");
            check(GetAbilityRangeAtLevel('Atm1',1)==600.0,"metadata cast range level one");
            check(GetAbilityRangeAtLevel('Atm1',2)==350.0,"metadata area fallback level two");
            check(GetAbilityRangeAtLevel('Atm1',3)==900.0,"metadata cast range precedes area");
            check(GetAbilityManaCostAtLevel('Atm1',0)==50,"metadata lower level clamp");
            check(GetAbilityManaCostAtLevel('Atm1',20)==125,"metadata breakthrough clamps object level");
            check(GetAbilityCooldownAtLevel('Atm1',20)==0.0,"metadata breakthrough keeps last level zero");
            check(GetAbilityManaCost('Atm1')==50 && GetAbilityCool('Atm1',2)==8.0,"old gameplay helpers retain first-level semantics");

            clock=CreateTimer(); TimerStart(clock,0.8,true,function step);
        },null);
    }
}
//! endzinc
#endif
