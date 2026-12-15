#ifndef UTGridSelectorIncluded
#define UTGridSelectorIncluded
#undef OriginMapUnitTestMode
#include "Crainax/ui/constants/GrowConstants.j"

//! zinc
// 双端验证网格虚拟槽、滚动和停稳悬停，核对选择回包与视图资源回收。
library UTGridSelector requires GridSelector {
    private selectData fixture;
    private gridSelector view;
    private integer phase = 0;
    private integer completed = 0;
    private integer failures = 0;
    private integer frames;
    private integer points;
    private integer sizes;
    private integer drags;
    private integer anims;
    private integer tickers;
    private integer icons;
    private integer names;
    private integer shadows;
    private integer grows;
    private integer highest;
    private real firstStep;
    private integer hoverFrame = 0;
    private integer leaves = 0;
    private integer restEnters = 0;
    private integer gapEnters = 0;
    private integer railEnters = 0; // 滑轨滚动期间及停稳后的悬停次数
    private integer railPos = 0;    // 滑轨停稳后命中的条目序号
    private integer titleLeaves = 0;
    private integer titleOwner = 0;
    private tooltipV2 titleTip;
    private boolean watchHover = false;
    private boolean panelOpen = false;
    private integer panelAnchor = 0;
    private integer clicks = 0;
    private integer choice = 0;
    private integer closes = 0;
    private integer failureReplies = 0;
    private integer btn1 = 0;
    private integer btn2 = 0;
    private integer btn3 = 0;
    private string art[];
    private string label[];

    // 本地断言只写日志，不参与同步时序。结尾再用框架断言检查总数。
    private function check(boolean ok, string message) {
        if (ok) {Trace("PASS: [GridSelector] " + message);}
        else {
            failures += 1;
            Trace("FAIL: [GridSelector] " + message);
        }
    }

    // 使用现有图标，预热 TooltipHub 永久保留的第一个槽后再记资源基线。
    private function prepare() {
        art[0] = "Blizzard";       label[0] = "暴风雪";
        art[1] = "Banish";         label[1] = "放逐术";
        art[2] = "BloodLustOn";    label[2] = "嗜血术";
        art[3] = "AnimateDead";    label[3] = "亡者归来";
        art[4] = "AntiMagicShell"; label[4] = "魔法护盾";
        art[5] = "CrushingWave";   label[5] = "冲击波";
        art[6] = "FrostBolt";      label[6] = "霜冻箭";
        art[7] = "CarrionSwarm";   label[7] = "腐臭蜂群";
        art[8] = "BreathOfFrost";  label[8] = "寒冰吐息";
        art[9] = "ChainLightning"; label[9] = "闪电链";
        art[10] = "HolyBolt";      label[10] = "圣光术";
        art[11] = "StarFall";      label[11] = "星辰陨落";
        art[12] = "Rejuvenation";  label[12] = "回春术";
        if (GetLocalPlayer() == Player(0)) {
            tipUI.showTitle(DzGetGameUI(), "法术");
            tipUI.hideByOwner(DzGetGameUI());
        }
    }

    // 统计四类本地映射，任何一类重复刷新都会被检查到。
    private function resetCounters() {
        icons = 0; names = 0; shadows = 0; grows = 0; highest = 0;
    }

    // 对所有客户端同步注册数据回调，只有 owner 创建本地帧。
    private function openGrid(integer count) {
        resetCounters();
        fixture = selectData.create(Player(0), count);
        fixture.title = "选择一项法术";
        fixture.reflectIcon(function() {
            integer pos = GetSelectPosAsync();
            icons += 1;
            if (GetSelectDataAsync() != fixture || pos < 1 || pos > fixture.count) {
                check(false, "映射上下文或序号错误");
                return;
            }
            highest = IMaxBJ(highest, pos);
            CallbackSelectContent("ReplaceableTextures\\CommandButtons\\BTN" + art[ModuloInteger(pos - 1, 13)] + ".blp");
        });
        fixture.reflectName(function() {
            names += 1;
            CallbackSelectContent(label[ModuloInteger(GetSelectPosAsync() - 1, 13)]);
        });
        fixture.reflectShadow(function() {
            shadows += 1;
            CallbackSelectShadow(GetSelectPosAsync() == 10);
        });
        fixture.reflectGrow(function() {
            grows += 1;
            // 显式引用预设，使编译器保留对应的序列帧资源。
            if (GetSelectPosAsync() == 1) {CallbackSelectContent(I2S(growdata[GIF_ICON_FLASH]));}
        });
        fixture.registerEnter(function() {
            if (phase >= 47 && phase <= 53 && GetSelectDataAsync() == fixture) {
                railEnters += 1;
                railPos = GetSelectPosAsync();
            }
            if (phase >= 38 && phase < 44) {gapEnters += 1;}
            if (phase >= 7 && phase < 24 && GetSelectDataAsync() == fixture) {
                if (GetSelectPosAsync() == 19 && phase >= 18) {restEnters += 1;}
                titleOwner = GetSelectIconFrameAsync();
                tipUI.begin(titleOwner);
                titleTip = tipUI.slot(0).setWidth(0.16).layoutCard("ReplaceableTextures\\CommandButtons\\BTNRejuvenation.blp",
                    "回春术", "第 " + I2S(GetSelectPosAsync()) + " 项", "倒计时期间保持当前提示。");
                PlaceSelectTooltipAsync();
                tipUI.commit();
            }
            if (watchHover && GetSelectDataAsync() == fixture && GetSelectPosAsync() == 60) {
                hoverFrame = GetSelectIconFrameAsync();
                tipUI.showTitle(hoverFrame, "法术");
                PlaceSelectTooltipAsync();
            }
        });
        fixture.registerLeave(function() {
            if (GetSelectIconFrameAsync() == titleOwner) {titleLeaves += 1;}
            if (watchHover && GetSelectDataAsync() == fixture && GetSelectPosAsync() == 60 && GetSelectIconFrameAsync() == hoverFrame) {
                leaves += 1;
            }
        });
        fixture.registerClick(function() {
            if (GetSelectData() == fixture) {clicks += 1; choice = GetSelectPos();}
        });
        fixture.registerClose(function() {if (GetSelectData() == fixture) {closes += 1;}});
        fixture.registerFail(function() {check(false, "意外收到创建失败通知");});
        view = gridSelector.create(Player(0), fixture);
        if (GetLocalPlayer() == Player(0)) {
            check(view.isExist() && fixture.hasLocalView() && view.getMainFrame() != 0 && fixture.getLocalViewFrame() == view.getMainFrame() && fixture.localPreferSideTip,
                "owner 获得唯一视图 count=" + I2S(count));
            check(gridSelector.create(Player(0), fixture) == 0 && !fixture.showCards(), "同一数据不能重复创建视图");
        } else {
            check(gridSelector.create(GetLocalPlayer(), fixture) == 0, "拒绝用本地玩家冒充数据 owner");
            check(view == 0 && !fixture.hasLocalView() && icons == 0 && gridSelector.testLiveSlots() == 0,
                "非 owner 无视图、槽位或映射 count=" + I2S(count));
        }
    }

    // 同一份会话改变数量，分开检验扩池和缩池。
    private function resizeGrid(integer count) {
        fixture.count = count;
        resetCounters();
        fixture.refreshLocalView();
    }

    // 同时核实逻辑尺寸、引擎帧宽高与当前视口的实际映射量。
    private function checkLayout(real width, real height, integer slots, integer visible) {
        integer root;
        frameScrollbar bar;
        boolean scrolling = fixture.count > 18;
        string scenario = I2S(fixture.count) + " 项 ";
        if (!view.isExist()) {return;}
        root = view.getMainFrame();
        bar = view.testBar();
        check(RAbsBJ(view.testPanel().getWidth() - width) < 0.0001 && RAbsBJ(view.testPanel().getHeight() - height) < 0.0001 &&
            RAbsBJ(DzFrameGetRealWidth(root) - width * GetResizeRate()) < 0.001 && RAbsBJ(DzFrameGetRealHeight(root) - height) < 0.001,
            scenario + "尺寸 " + R2S(width) + " x " + R2S(height));
        check(view.testSlotCount() == slots && gridSelector.testLiveSlots() == slots, scenario + "槽位 " + I2S(slots));
        check(icons == visible && names == visible && shadows == visible && grows == visible && highest == visible,
            scenario + "只映射可见的 " + I2S(visible) + " 项，实际 " + I2S(icons));
        if (scrolling) {
            check(bar != 0 && DzFrameIsVisible(bar.getRoot().ui) && view.testVeil() == 4, scenario + "滚动条与四条遮罩可见");
        } else {
            check((bar == 0 || !DzFrameIsVisible(bar.getRoot().ui)) && view.testVeil() == 0, scenario + "无滚动条与遮罩");
        }
    }

    // 用实际按钮锚链核实最后一行各项的水平中心距。
    private function checkLastRow(integer start, integer count) {
        integer i;
        integer hit;
        real center;
        real expected;
        boolean ok = true;
        if (!view.isExist()) {return;}
        center = frameCoordinates.centerCoordinate(view.testViewport(), true);
        for (0 <= i < count) {
            hit = view.testHit(start + i);
            expected = center + (i - 0.5 * (count - 1)) * 0.052 * GetResizeRate();
            if (hit == 0 || RAbsBJ(frameCoordinates.centerCoordinate(hit, true) - expected) > 0.0001) {ok = false;}
        }
        check(ok, I2S(fixture.count) + " 项末行 " + I2S(count) + " 个选项居中");
    }

    // 打开和销毁时都必须能借用原按钮，回调外归还上下文。
    private function panelChanged(boolean visible) {
        check(GetSelectPanelFrameAsync() != 0 && GetSelectPanelFrameAsync() == panelAnchor, "本地面板回调锚点");
        panelOpen = visible;
    }

    // 全端增加底栏，重用同一视图，以验证底栏动态变化与刷新。
    private function addActions() {
        fixture.cardPanelText = "图鉴";
        fixture.cardPanel = cardPanelEvent.panelChanged;
        fixture.btn1Text = "换一批";
        fixture.btn2Text = "随机";
        fixture.btn3Text = "稍后选择";
        fixture.registerBtn1(function() {if (GetSelectData() == fixture) {btn1 += 1;}});
        fixture.registerBtn2(function() {if (GetSelectData() == fixture) {btn2 += 1;}});
        fixture.registerBtn3(function() {if (GetSelectData() == fixture) {btn3 += 1;}});
        resetCounters();
        fixture.refreshLocalView();
    }

    // 用固定命中帧的中心触发悬停，不依赖主图缩放。
    private function hoverIcon(integer pos) {
        integer hit = view.testHit(pos);
        view.testEnter(pos, frameCoordinates.centerCoordinate(hit, true), frameCoordinates.centerCoordinate(hit, false));
    }

    // 同步改标题，pos 为第三行悬停项，0 表示正在滚动。
    private function countdown(string caption, integer pos) {
        real speed = 0;
        integer mapped = icons;
        integer oldLeaves = titleLeaves;
        integer hit;
        real cx;
        real margin;
        real right;
        if (view.isExist()) {speed = view.testVelocity();}
        fixture.setTitle(caption);
        fixture.refreshLocalTitle();
        check(fixture.title == caption, "各端标题一致 " + caption);
        if (!view.isExist()) {return;}
        check(DzFrameGetText(view.testPanel().getTitleFrame()) == caption && icons == mapped && titleLeaves == oldLeaves,
            "轻量刷新只改标题");
        if (pos > 0) {
            hit = view.testHit(pos);
            cx = frameCoordinates.centerRealCoordinate(hit, true);
            margin = DzFrameGetRealWidth(hit) * 0.5 + 0.012 * titleTip.getScaleX();
            right = DzFrameGetPointX(titleTip.getRoot(), ANCHOR_BOTTOMRIGHT);
            check(titleOwner == hit && tipUI.owns(hit) && titleTip.isShown(), "第三行提示持续归属悬停按钮");
            if (cx < 0.4) {check(RAbsBJ(right - (cx - margin)) < 0.0001, "提示停靠按钮左侧");}
            else {check(RAbsBJ(right - tipUI.getWidth() - (cx + margin)) < 0.0001, "提示停靠按钮右侧");}
            check(RAbsBJ(DzFrameGetPointY(titleTip.getRoot(), ANCHOR_BOTTOMRIGHT) + tipUI.getHeight() * 0.5
                - frameCoordinates.centerRealCoordinate(hit, false)) < 0.0001, "提示与悬停按钮垂直居中");
        } else {check(speed > 0 && speed == view.testVelocity(), "倒计时不改变滚轮速度");}
    }

    // 通过游戏内拖动入口更新中心点。旧区域和第 4 行被裁掉的部分都应拒绝输入。
    private function dragAndScroll() {
        integer port;
        adaptiveFrame panel;
        integer hit;
        real x;
        real y;
        real oldX;
        real oldY;
        real startY;
        real gripY;
        if (!view.isExist()) {return;}
        port = view.testViewport();
        oldX = frameCoordinates.centerCoordinate(port, true);
        oldY = frameCoordinates.centerCoordinate(port, false);
        panel = view.testPanel();
        hit = panel.testDragHit();
        startY = panel.getDragY();
        panel.setDragPosition(panel.getDragX(), 0);
        // 此夹具还带四个操作按钮。取第三行与半露第四行之间的空隙作为抓取点。
        gripY = frameCoordinates.centerCoordinate(port, false) - DzFrameGetHeight(port) * 0.5 + 0.029;
        check(gripY > 0 && gripY < 0.12, "网格行间空隙落在底栏 y=" + R2SW(gripY, 0, 4));
        // 只注入焦点和窗口状态，按下必须经扩展事件绑定进入拖动处理器。
        uiEventState.testLeft(hit, true, false);
        check(uiDragger.draggingFrame == 0, "非活动窗口不能抓取面板");
        uiEventState.testLeft(hit, true, true);
        check(uiDragger.draggingFrame == hit, "底栏按下取得面板抓取");
        uiDragger.moveMouse(hardware.getMouseX() + 0.047, hardware.getMouseY() + startY - panel.getDragY() - 0.04);
        uiDragger.releaseMouse();
        check(uiDragger.draggingFrame == 0, "跨出底栏后全局松手释放面板");
        x = frameCoordinates.centerCoordinate(port, true);
        y = frameCoordinates.centerCoordinate(port, false);
        check(RAbsBJ(x - oldX - 0.047) < 0.0001 && RAbsBJ(y - oldY + 0.04) < 0.0001, "视口跟随拖动");
        view.testWheel(-120, oldX, oldY + 0.085);
        view.testClick(19, frameCoordinates.centerCoordinate(view.testHit(19), true), y - 0.100);
        check(view.testTarget() == 0, "拖动前的旧区域不能触发滚轮");
        // 原第 13 项中心滚动一行后成为第 19 项，鼠标不移动。
        view.testRestPointer(frameCoordinates.centerCoordinate(view.testHit(13), true), frameCoordinates.centerCoordinate(view.testHit(13), false));
        view.testWheel(-120, x, y - 0.085);
        view.testStep();
        firstStep = view.testOffset();
        check(firstStep > 0 && firstStep < 0.058 && view.testVelocity() > 0 &&
            RAbsBJ(view.testTarget() - 0.058) < 0.00001 && RAbsBJ(view.testBar().value - firstStep) < 0.00001,
            "滚轮首步平滑且滑块同步");
        check(icons == 24 && names == 24 && shadows == 24 && grows == 24, "同槽同序号不重复映射");
    }

    // 跨多个真实渲染帧检查弹簧，然后在余速未消失时抓住滑块移动。
    private function dragThumb() {
        frameScrollbar bar;
        real mouse;
        real travel;
        if (!view.isExist()) {return;}
        view.testStep();
        view.testStep();
        check(restEnters == 1 && view.testVelocity() == 0 && view.testOffset() == view.testTarget() && tipUI.owns(titleOwner),
            "图标中心停稳仅补发一次第 19 项悬停，静止步进不重复");
        bar = view.testBar();
        Trace("[GRID_SCROLL] offset=" + R2SW(view.testOffset(), 0, 7) + " velocity=" + R2SW(view.testVelocity(), 0, 7)
            + " target=" + R2SW(view.testTarget(), 0, 7) + " bar=" + R2SW(bar.value, 0, 7));
        check(view.testOffset() > firstStep && RAbsBJ(view.testOffset() - 0.058) < 0.0001 &&
            RAbsBJ(view.testOffset() - bar.value) < 0.00001, "真实 uianim 推进至一行");
        bar.setValue(0.046);
        check(view.testHit(30) != 0 && view.testSlotCount() == 30, "同时露出五行时复用第 30 个槽");
        view.testWheel(-120, frameCoordinates.centerCoordinate(view.testViewport(), true), frameCoordinates.centerCoordinate(view.testViewport(), false));
        view.testStep();
        travel = 0.192 * (1.0 - bar.thumbRatio);
        mouse = -frameCoordinates.centerCoordinate(bar.getRoot().ui, false) + (bar.ratio - 0.5) * travel;
        bar.testPress(mouse);
        view.testStep();
        check(bar.isDragging() && view.testVelocity() == 0 && view.testTarget() == bar.value, "按住滑块立即停止惯性");
        bar.testMove(mouse + (0.5 - bar.ratio) * travel);
        frameScrollbar.testRelease();
        check(RAbsBJ(bar.ratio - 0.5) < 0.0001 && RAbsBJ(view.testOffset() - 0.190) < 0.0001 &&
            view.testVelocity() == 0 && view.testTarget() == bar.value, "滑块拖至一半立即跟手并清零速度");
    }

    // 最后一项通过覆盖位置后的真实事件入口发送，面板开关只在本地执行。
    private function selectLast() {
        integer hit;
        check(clicks == 0, "裁剪区域外点击未产生同步回调");
        if (!view.isExist()) {return;}
        view.testBar().setRatio(1);
        hit = view.testHit(60);
        check(hit != 0 && view.testHit(1) == 0 && baseanim.size == anims, "尾页第 60 项可见且首项流光已回收");
        if (hit != 0) {view.testClick(60, frameCoordinates.centerCoordinate(hit, true), frameCoordinates.centerCoordinate(hit, false));}
        panelAnchor = fixture.getLocalPanelButtonFrame();
        check(panelAnchor != 0 && panelAnchor == view.getPanelButtonFrame(), "网格附属按钮锚点");
        view.testAction(0);
        check(panelOpen && GetSelectPanelFrameAsync() == 0, "面板打开并归还锚点上下文");
    }

    // 先核实同步结果，再构造最后一次悬停，让 selectData 析构补齐离开通知。
    private function destroyData() {
        integer hit;
        real x;
        real y;
        check(clicks == 1 && choice == 60 && closes == 1 && btn1 == 1 && btn2 == 1 && btn3 == 1,
            "D/C/F/G/H 各回调一次，实际 " + I2S(clicks) + "/" + I2S(closes) + "/" + I2S(btn1) + "/" + I2S(btn2) + "/" + I2S(btn3));
        if (view.isExist()) {
            hit = view.testHit(60);
            if (hit != 0) {
                x = frameCoordinates.centerCoordinate(hit, true);
                y = frameCoordinates.centerCoordinate(hit, false);
                view.testEnter(59, x - 0.052 * GetResizeRate(), y);
                watchHover = true;
                view.testEnter(60, x, frameCoordinates.centerCoordinate(view.testViewport(), false) - 0.10);
                check(hoverFrame == 0, "裁剪区外悬停被拒绝");
                view.testEnter(60, x, y);
                check(tipUI.owns(hoverFrame), "悬停提示归属图标");
            }
        }
        fixture.destroy();
        if (GetLocalPlayer() == Player(0)) {
            check(hoverFrame != 0 && leaves == 1 && !tipUI.owns(hoverFrame) && !panelOpen, "数据销毁补发一次离开并释放提示和面板");
        } else {check(!panelOpen && hoverFrame == 0, "非 owner 无本地面板或悬停");}
        watchHover = false;
    }

    // 留出一帧供 BaseAnim 摘除空时钟，再对照创建前的资源快照。
    private function checkRelease() {
        check(!fixture.isExist() && !view.isExist() && gridSelector.testLiveSlots() == 0, "数据、视图与槽位全部回收");
        check(uiId.getActiveCount() == frames && rePointer.size == points && resizer.size == sizes && uiDragger.size == drags &&
            uianim.size == tickers && baseanim.size == anims, "帧、重排、拖动、动画数量恢复基线");
        view = 0;
        fixture = 0;
    }

    // 空轨指向第三行偏移，滚轮在移动途中再追加一行，固定指针应从第 1 项移到第 25 项。
    private function startRailScroll() {
        frameScrollbar bar = view.testBar();
        real center = -frameCoordinates.centerCoordinate(bar.getRoot().ui, false);
        real travel = 0.192 * (1.0 - bar.thumbRatio);
        real previous;
        real speed;
        integer i;
        boolean advances = true;
        view.testRestPointer(frameCoordinates.centerCoordinate(view.testHit(1), true), frameCoordinates.centerCoordinate(view.testHit(1), false));
        bar.testPress(center + (0.174 / 0.380 - 0.5) * travel);
        check(bar.isAnimating() && !bar.isDragging() && view.testOffset() == 0 && RAbsBJ(view.testTarget() - 0.174) < 0.00001,
            "空白滑轨首帧只设目标，不跳转或抓取");
        for (0 <= i < 3) {
            previous = view.testOffset();
            view.testStep();
            if (view.testOffset() <= previous || view.testOffset() >= view.testTarget() || view.testOffset() != bar.value) {advances = false;}
            hoverIcon(13);
        }
        check(advances && railEnters == 0 && bar.isAnimating(), "滑轨逐步推进并同步滑块，移动中不触发悬停");
        previous = view.testOffset();
        speed = view.testVelocity();
        view.testWheel(-120, frameCoordinates.centerCoordinate(view.testViewport(), true), frameCoordinates.centerCoordinate(view.testViewport(), false));
        check(bar.isAnimating() && view.testOffset() == previous && speed > 0 && view.testVelocity() == speed &&
            RAbsBJ(view.testTarget() - 0.232) < 0.00001, "滚轮接管滑轨目标，显示值和速度连续");
        ClearTextMessages();
        Trace("[GRID_RAIL_READY]");
    }

    // 由真实时钟推进至终点，再发起反向滚动，随后销毁视图并由 checkRelease 核对时钟基线。
    private function finishRailScroll() {
        frameScrollbar bar = view.testBar();
        check(!bar.isAnimating() && view.testOffset() == view.testTarget() && bar.velocity == 0 &&
            RAbsBJ(view.testOffset() - 0.232) < 0.00001, "滑轨接管后精确停稳且速度归零");
        check(railEnters == 1 && railPos == 25, "滑轨停稳仅补发一次第 25 项悬停");
        bar.testPress(-frameCoordinates.centerCoordinate(bar.getRoot().ui, false) - 0.09);
        check(bar.isAnimating() && !bar.isDragging(), "销毁前滑轨处于反向动画中");
    }

    // 路由边界只影响本地 UI，重复调用不接管已有视图。
    private function checkRoute(integer count) {
        selectData sample = selectData.create(Player(0), count);
        integer root;
        sample.title = "自动选择";
        ShowSelectAuto(Player(0), sample, 12);
        root = sample.getLocalViewFrame();
        if (GetLocalPlayer() != sample.owner) {
            ShowSelectAuto(GetLocalPlayer(), sample, 12);
            check(!sample.hasLocalView(), "自动路由拒绝冒充 owner " + I2S(count));
        }
        ShowSelectAuto(Player(0), sample, 0);
        if (GetLocalPlayer() == Player(0)) {
            check(root != 0 && sample.getLocalViewFrame() == root && sample.uiSelector.isExist() == (count <= 12)
                && sample.localPreferSideTip == (count > 12), "自动路由且拒绝重复绑定 " + I2S(count));
        } else {check(root == 0 && !sample.hasLocalView(), "路由不在其他端建帧");}
        sample.destroy();
    }

    // 单独验证原有 Z 路由。所有客户端发送同一载荷，仅 owner 的消息应进入回调。
    private function checkFailRoute() {
        fixture = selectData.create(Player(0), 1);
        fixture.registerFail(function() {
            if (GetSelectData() == fixture) {failureReplies += 1;}
        });
        syncBus.DzSyncDataEx("Select", "Z," + I2S(fixture) + "," + I2S(fixture.getSessionToken()));
    }

    // 0.25 秒一阶段，拆开建帧与重排。阶段 6 至 18 保留三秒完整面板。
    private function advance() {
        phase += 1;
        if (phase == 1) {checkLayout(0.206, 0.126, 3, 3);}
        else if (phase == 2) {resizeGrid(10);}
        else if (phase == 3) {checkLayout(0.362, 0.184, 10, 10); checkLastRow(7, 4);}
        else if (phase == 4) {resizeGrid(60);}
        else if (phase == 5) {checkLayout(0.378, 0.268, 30, 24); addActions();}
        else if (phase == 6) {
            checkLayout(0.378, 0.309, 30, 24);
            if (view.isExist()) {
                check(view.getPanelButtonFrame() != 0 && baseanim.size == anims + 1, "四按钮底栏与首项流光");
                Trace("[GRID_READY]");
                ClearTextMessages();
            }
        }
        else if (phase == 7 && view.isExist()) {hoverIcon(13);}
        else if (phase == 8) {
            countdown("选择一项法术（剩余 9 秒）", 13);
            if (view.isExist()) {ClearTextMessages(); Trace("[GRID_SIDE_READY]");}
        }
        else if (phase == 12) {countdown("选择一项法术（剩余 8 秒）", 13);}
        else if (phase == 14 && view.isExist()) {hoverIcon(18);}
        else if (phase == 16) {countdown("选择一项法术（剩余 7 秒）", 18);}
        else if (phase == 17 && view.isExist()) {hoverIcon(13);}
        else if (phase == 18) {dragAndScroll(); countdown("选择一项法术（剩余 6 秒）", 0);}
        else if (phase == 24) {dragThumb();}
        else if (phase == 25) {selectLast();}
        else if (phase >= 26 && phase <= 28 && view.isExist()) {view.testAction(phase - 25);}
        else if (phase == 29 && view.isExist()) {view.testPanel().testCloseClick();}
        else if (phase == 30) {
            fixture.cardPanel = 0;
            fixture.destroyBtn3();
            if (view.isExist()) {
                check(!panelOpen && view.getPanelButtonFrame() == 0 && fixture.getLocalPanelButtonFrame() == 0, "删除按钮重排时关闭原面板");
            }
        }
        else if (phase == 31) {
            fixture.cardPanel = cardPanelEvent.panelChanged;
            if (view.isExist()) {
                view.refreshContent();
                view.testAction(0);
                check(panelOpen, "刷新后可重新打开面板");
            }
        }
        else if (phase == 34) {destroyData();}
        else if (phase == 35) {checkRelease();}
        else if (phase == 36) {openGrid(5000);}
        else if (phase == 37) {
            checkLayout(0.378, 0.268, 30, 24);
            if (view.isExist()) {view.testBar().setRatio(1);}
        }
        else if (phase == 38 && view.isExist()) {
            check(highest == 5000 && icons <= 54 && view.testSlotCount() == 30, "直达第 5000 项仍只有 30 个槽");
            checkLastRow(4999, 2);
            // 反向滚一行后，原第 4993 项的中心高度对应满行，中线正好落在第 3、4 列之间。
            view.testRestPointer(frameCoordinates.centerCoordinate(view.testViewport(), true),
                frameCoordinates.centerCoordinate(view.testHit(4993), false));
            view.testWheel(120, frameCoordinates.centerCoordinate(view.testViewport(), true), frameCoordinates.centerCoordinate(view.testViewport(), false));
        }
        else if (phase == 44) {
            if (view.isExist()) {
                check(view.testOffset() == view.testTarget() && view.testVelocity() == 0 && view.testBar().ratio < 1,
                    "大偏移反向滚轮精确归位并停止动画");
                check(gapEnters == 0, "图标水平间隙停稳不补发悬停");
            }
            resizeGrid(3);
        }
        else if (phase == 45) {
            checkLayout(0.206, 0.126, 3, 3);
            if (view.isExist()) {view.destroy();}
            check(!fixture.hasLocalView() && !fixture.localPreferSideTip && fixture.getLocalViewFrame() == 0, "主动销毁解除绑定");
            fixture.destroy();
        }
        else if (phase == 46) {checkRelease(); openGrid(60);}
        else if (phase == 47 && view.isExist()) {startRailScroll();}
        else if (phase == 53) {
            if (view.isExist()) {finishRailScroll();}
            fixture.destroy();
        }
        else if (phase == 54) {checkRelease(); checkFailRoute();}
        else if (phase == 55) {checkRoute(12);}
        else if (phase == 56) {checkRoute(13);}
        else if (phase == 60) {
            PauseTimer(GetExpiredTimer());
            DestroyTimer(GetExpiredTimer());
            check(failureReplies == 1, "Z 只接受 owner 的失败通知");
            fixture.destroy();
            checkRelease();
            check(completed == phase - 1, "全部阶段正常返回");
            assert.Integer(failures, 0, "[GridSelector] 自动验收");
            Trace("[UT_DONE] GridSelector");
        }
        completed += 1;
    }

    // 各端以相同节奏创建测试计时器和 selectData，所有局部状态只用于 UI 与断言。
    private function begin() {
        frames = uiId.getActiveCount();
        points = rePointer.size;
        sizes = resizer.size;
        drags = uiDragger.size;
        anims = baseanim.size;
        tickers = uianim.size;
        TimerStart(CreateTimer(), 0.25, true, function advance);
        openGrid(3);
    }

    // 双端入场后自动运行，无需聊天指令或桌面操作。
    function onInit() {
        UnitTestAutoTimer(1.5, 0.4, function prepare, function begin);
    }
}
//! endzinc
#endif
