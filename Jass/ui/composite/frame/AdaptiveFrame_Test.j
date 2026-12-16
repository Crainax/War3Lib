#ifndef UTAdaptiveFrameIncluded
#define UTAdaptiveFrameIncluded
#include "Crainax/ui/composite/frame/AdaptiveFrameConfig.h"
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode
//! zinc
//# dependency:resource/ui/frame/task-stripes.blp
//# dependency:resource/ui/frame/title-daily.blp
//# dependency:resource/ui/frame/title-daily-long.blp
// 验证自适应控件的交互、重建与释放，滚动条同时覆盖平滑和即时两种输入模式。
library UTAdaptiveFrame requires AdaptiveFrame, FrameInset, FrameButton, FrameProgress, FrameCheckbox, FrameTabButton, FrameEditBox, FrameScrollbar {
    private adaptiveFrame panel;
    private frameInset taskRow;
    private frameProgress progress;
    private frameCheckbox longTitle;
    private frameCheckbox locked;
    private frameButton buttons[4];
    private uiImage rewardIcon;
    private uiImage taskStripes;
    private uiText taskName;
    private uiText dimensions;

    private adaptiveFrame controls;
    private frameTabButton tabs[4];
    private frameEditBox edit;
    private frameScrollbar horizontal;
    private frameScrollbar vertical;
    private boolean stoppedAtTarget; // 末次通知时已停稳且目标与显示一致
    private frameStateOutline border;
    private uiImage sample;
    private uiText page;
    private uiText values;
    private uiImage directions[4];

    private function changePage(integer id) {
        integer i;
        for (0 <= i <= 3) {
            tabs[i].setSelected(tabs[i].baseButton == id);
            if (tabs[i].selected) { page.setText("当前方案 " + I2S(i+1)); }
        }
    }
    private function updateValues(integer source) {
        values.setText("横 " + I2S(R2I(horizontal.value)) + "   纵 " + I2S(R2I(vertical.value)));
    }
    // 记录末次通知内读到的状态，避免步进结束后再停表掩盖顺序错误。
    private function observeScroll(integer id) {
        frameScrollbar bar = id;
        stoppedAtTarget = !bar.isAnimating() && bar.velocity == 0 && bar.value == bar.targetValue && bar.ratio == bar.getTargetRatio();
    }

    // 横轨从 0.1 起，滑块半宽 0.01875，可移动 0.1125。
    private function checkSmoothScroll() {
        integer steps = 0;
        real previous;
        real speed;
        boolean advances = true;
        boolean bounded = true;
        stoppedAtTarget = false;
        horizontal.changed = uiEvent.observeScroll;
        horizontal.testPress(0.22);
        assert.Boolean(horizontal.smooth && horizontal.isAnimating() && !horizontal.isDragging() && horizontal.value == 0,
            "[scroll] smooth rail press defers movement without dragging");
        assert.Real(horizontal.getTargetRatio(),0.9,"[scroll] rail aims at thumb center");
        while (horizontal.isAnimating() && steps < 64) {
            previous = horizontal.value;
            horizontal.testStep();
            if (horizontal.value <= previous || horizontal.value > horizontal.targetValue) { advances = false; }
            steps += 1;
        }
        assert.Boolean(steps > 1 && advances && stoppedAtTarget && !horizontal.isAnimating(),
            "[scroll] monotone steps stop before final notification");
        assert.Real(horizontal.ratio,0.9,"[scroll] smooth rail reaches target");

        horizontal.changed = 0;
        horizontal.testPress(0.13);
        horizontal.testStep();
        speed = horizontal.velocity;
        horizontal.setRange(0,0.8).setLength(0.15);
        assert.Boolean(horizontal.isAnimating() && speed < 0 && horizontal.velocity == speed && horizontal.value == 0.8,
            "[scroll] range and length retain valid animation");
        assert.Real(horizontal.getTargetRatio(),0.125,"[scroll] range recomputes target ratio");
        horizontal.testPress(0.1 + 0.01875 + 0.1125*horizontal.ratio);
        assert.Boolean(horizontal.isDragging() && !horizontal.isAnimating() && horizontal.velocity == 0 && horizontal.targetValue == horizontal.value,
            "[scroll] grab cancels animation in place");
        frameScrollbar.testRelease();
        horizontal.setRange(0,1).scrollTo(0.2).show(false).scrollBy(-0.1);
        assert.Boolean(!horizontal.isAnimating() && horizontal.velocity == 0,"[scroll] hidden bar stays idle");
        assert.Real(horizontal.value,0.7,"[scroll] hidden scroll applies immediately");
        horizontal.show(true).scrollTo(1).setThumbRatio(1);
        assert.Boolean(!horizontal.isAnimating() && horizontal.targetValue == horizontal.value,"[scroll] zero travel stops animation");
        horizontal.setThumbRatio(0.25).scrollTo(0).setSmooth(false,0);
        assert.Boolean(!horizontal.isAnimating() && horizontal.targetValue == horizontal.value,"[scroll] disabling smooth stops in place");
        horizontal.setSmooth(true,0.11);

        // 接近上界时小幅反向，逐步核对显示值和滑块比例。
        horizontal.setValue(0).scrollTo(1);
        for (0 <= steps < 8) { horizontal.testStep(); }
        assert.Boolean(horizontal.value > 0.75 && horizontal.velocity > 2,"[scroll] approaching upper bound at speed");
        horizontal.scrollTo(0.75);
        steps = 0;
        while (horizontal.isAnimating() && steps < 64) {
            horizontal.testStep();
            if (horizontal.value < 0 || horizontal.value > 1 || horizontal.ratio < 0 || horizontal.ratio > 1) { bounded = false; }
            steps += 1;
        }
        assert.Boolean(bounded && steps > 1 && !horizontal.isAnimating() && horizontal.value == 0.75 && horizontal.velocity == 0,
            "[scroll] short reversal stays in range and settles");

        // 高速折返，首步保留距离。临时延长响应时间，构造单精度下位置不变的一帧。
        horizontal.setValue(0).scrollTo(1);
        for (0 <= steps < 4) { horizontal.testStep(); }
        speed = horizontal.velocity;
        horizontal.scrollTo(0);
        horizontal.testStep();
        assert.Boolean(speed > 5 && horizontal.value > 0.3 && horizontal.isAnimating(),"[scroll] fast reversal does not snap to zero");
        previous = horizontal.value;
        horizontal.setSmooth(true,10000000.0);
        horizontal.testStep();
        horizontal.setSmooth(true,0.11);
        assert.Boolean(horizontal.value == previous && horizontal.isAnimating(),"[scroll] stationary step far from target keeps moving");
        steps = 0;
        while (horizontal.isAnimating() && steps < 64) {
            horizontal.testStep();
            steps += 1;
        }
        assert.Boolean(steps > 1 && !horizontal.isAnimating() && horizontal.value == 0 && horizontal.velocity == 0,
            "[scroll] long reversal settles at zero over multiple steps");
    }

    // 构建交互示例并验证两种滑轨模式。
    private function buildControls() {
        integer parent;
        integer i;
        frameButton key;
        controls = adaptiveFrame.create(DzGetGameUI(),"方案设置",0.30,0.240);
        controls.setPoint(ANCHOR_RIGHT,DzGetGameUI(),ANCHOR_RIGHT,-0.012,0.03);
        parent = controls.getContentRoot().ui;
        edit = frameEditBox.create(parent,"输入方案名称…",0.224,0.022);
        edit.setPoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.006,-0.010);
        horizontal = frameScrollbar.create(parent,false,0.15);
        horizontal.setPoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.006,-0.040);
        vertical = frameScrollbar.create(parent,true,0.136);
        vertical.root.exRePoint(ANCHOR_TOPRIGHT,parent,ANCHOR_TOPRIGHT,-0.001,-0.008);
        values = uiText.create(parent).setFontSize(4).exRePoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.006,-0.056);
        vertical.changed = uiEvent.updateValues;
        horizontal.setPoint(ANCHOR_LEFT,DzGetGameUI(),ANCHOR_LEFT,0.1,0);
        checkSmoothScroll();
        horizontal.changed = uiEvent.updateValues;
        horizontal.setRatio(0.5);
        horizontal.testPress(0.17);
        assert.Real(horizontal.ratio,0.5,"[scroll] thumb press keeps ratio");
        horizontal.testMove(0.18125);
        assert.Real(horizontal.ratio,0.6,"[scroll] thumb drag retains grab offset");
        horizontal.setSmooth(false,0.11);
        horizontal.testPress(0.22);
        assert.Boolean(horizontal.isDragging() && !horizontal.isAnimating(),"[scroll] immediate jump starts dragging");
        assert.Real(horizontal.ratio,0.9,"[scroll] rail jump centers thumb");
        frameScrollbar.testRelease();
        horizontal.testMove(0.12);
        assert.Real(horizontal.ratio,0.9,"[scroll] rail click release stops tracking");
        horizontal.testPress(0.22);
        horizontal.testMove(0.20875);
        assert.Real(horizontal.ratio,0.8,"[scroll] jump continues dragging");
        horizontal.show(false).show(true);
        horizontal.testMove(0.12);
        assert.Real(horizontal.ratio,0.8,"[scroll] hide cancels drag");
        horizontal.setThumbRatio(-1);
        assert.Real(horizontal.thumbRatio,0.1,"[scroll] minimum thumb fraction");
        horizontal.setThumbRatio(2);
        horizontal.testPress(0.12);
        horizontal.testMove(0.22);
        assert.Real(horizontal.ratio,0.8,"[scroll] full thumb stays put");
        horizontal.setThumbRatio(0.25).setSmooth(true,0.11);
        horizontal.setPoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.006,-0.040);
        horizontal.setRange(0,100).setRatio(0.35);
        vertical.setRange(0,100).setRatio(0.65);
        tabs[0] = frameTabButton.create(parent,"一",0.027,0.027,"left");
        tabs[1] = frameTabButton.create(parent,"方案二",0.063,0.027,"top");
        tabs[2] = frameTabButton.create(parent,"三",0.027,0.027,"bottom");
        tabs[3] = frameTabButton.create(parent,"方案四",0.073,0.027,"right");
        for (0 <= i <= 3) {
            key = tabs[i].baseButton;
            key.clicked = uiEvent.changePage;
            directions[i] = uiImage.create(parent).setTexture(FrameTexture("arrow-" + tabs[i].indicatorSide)).exReSize(FRAME_ARROW_SIZE,FRAME_ARROW_SIZE)
                .exRePoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.174 + i*0.022,-0.139);
            if (i == 0) { tabs[i].baseButton.setPoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.019,-0.086); }
            else { tabs[i].baseButton.setPoint(ANCHOR_LEFT,tabs[i-1].baseButton.getRoot().ui,ANCHOR_RIGHT,0.010,0); }
        }
        sample = uiImage.create(parent).setTexture(UI_STRING_PATH_BLANK).exReSize(0.158,0.027)
            .exRePoint(ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,0.008,-0.137);
        border = frameStateOutline.create(sample.ui,0.179,0.027);
        assert.Boolean(!DzFrameIsVisible(border.getRoot().ui),"[controls] standalone outline starts hidden");
        border.setState("hover");
        page = uiText.create(sample.ui).setFontSize(5).exRePoint(ANCHOR_CENTER,sample.ui,ANCHOR_CENTER,0,0);
        assert.Boolean(tabs[0].baseButton != 0 && tabs[0].baseButton != tabs[1].baseButton,"[controls] distinct live button instances");
        for (0 <= i <= 3) {
            tabs[i].baseButton.testPointerEvent(FRAME_MOUSE_DOWN);
            tabs[i].baseButton.testPointerEvent(FRAME_MOUSE_UP);
            assert.Boolean(tabs[i].selected && DzFrameIsVisible(tabs[i].arrow.ui),"[controls] click selects direction " + I2S(i));
        }
        changePage(tabs[0].baseButton);
        tabs[1].baseButton.testPointerEvent(FRAME_MOUSE_ENTER);
        assert.Boolean(tabs[0].selected && DzFrameIsVisible(tabs[0].arrow.ui),"[controls] selected survives neighbor hover");
        tabs[1].baseButton.testPointerEvent(FRAME_MOUSE_LEAVE);
        assert.Real(horizontal.value,35,"[controls] horizontal range");
        assert.Real(vertical.value,65,"[controls] vertical range");
        edit.setFocus(true);
        assert.Boolean(edit.focused && !edit.testHint() && edit.testLine(),"[controls] empty focused input hides hint and shows line");
        edit.show(false).show(true);
        assert.Boolean(!edit.focused && edit.testHit(),"[controls] hiding restores focus hit");
        edit.setFocus(true);
        frameEditBox.testEndEditing();
        assert.Boolean(!edit.focused && edit.testHit(),"[controls] keyboard blur restores hit");
        assert.Boolean(edit.testHint() && !edit.testLine(),"[controls] empty blurred input restores hint");
        edit.setText("test");
        assert.String(edit.getText(),"test","[controls] edit round trip");
        edit.setText("");
    }
    private function destroyControls() {
        integer i;
        for (0 <= i <= 3) { directions[i].destroy(); tabs[i].destroy(); }
        page.destroy();
        border.destroy();
        sample.destroy();
        values.destroy();
        vertical.destroy();
        horizontal.destroy();
        edit.destroy();
        controls.destroy();
    }
    private function resizePanel(real w, real h) {
        integer i;
        real buttonWidth;
        panel.setSize(RMaxBJ(0.34,RMinBJ(w,0.54)),RMaxBJ(0.19,RMinBJ(h,0.32)));
        w = panel.getWidth();
        h = panel.getHeight();
        dimensions.setText("宽 " + R2SW(w,1,3) + "   高 " + R2SW(h,1,3));
        taskRow.setSize(w - 0.032,h - 0.146);
        progress.setSize(w - 0.109,0.014);
        buttonWidth = (w - 0.050) / 4;
        for (0 <= i <= 3) {
            buttons[i].setWidth(buttonWidth);
            buttons[i].getRoot().exRePoint(ANCHOR_BOTTOMLEFT,panel.getRoot().ui,ANCHOR_BOTTOMLEFT,
                0.016 + i * (buttonWidth + 0.006),0.013);
        }
        buttons[0].setEnabled(w < 0.5399);
        buttons[1].setEnabled(w > 0.3401);
        buttons[2].setEnabled(h < 0.3199);
        buttons[3].setEnabled(h > 0.1901);
    }
    private function adjust(integer control) {
        real w = panel.getWidth();
        real h = panel.getHeight();
        if (control == buttons[0]) { w += 0.020; }
        else if (control == buttons[1]) { w -= 0.020; }
        else if (control == buttons[2]) { h += 0.015; }
        else if (control == buttons[3]) { h -= 0.015; }
        resizePanel(w,h);
    }
    private function addControl(integer index, string caption) {
        buttons[index] = frameButton.create(panel.getRoot().ui,caption,0.08);
        buttons[index].clicked = uiEvent.adjust;
    }
    private function changeTitle(integer id) {
        if (longTitle.checked) {
            panel.setTitle("每日任务与活跃度奖励",8).setTitleArt("ui\\frame\\title-daily-long.blp",9.06,ADAPTIVE_FRAME_TITLE_HEIGHT);
        } else {
            panel.setTitle("每日任务",8).setTitleArt("ui\\frame\\title-daily.blp",4.28,ADAPTIVE_FRAME_TITLE_HEIGHT);
        }
    }
    private real normalWidth;
    private real normalHeight;

    private real shortWidth;
    private function checkTitleHeight(string state) {
        real actual = DzFrameGetRealHeight(panel.getTitleFrame());
        real reserved = DzFrameGetHeight(panel.testTitleViewport());
        Trace("[AdaptiveFrame] title height " + state + " actual=" + R2SW(actual,1,5) + " reserved=" + R2SW(reserved,1,5));
        assert.Boolean(actual > 0 && actual <= reserved,"[AdaptiveFrame] " + state + " title fits reserved height");
    }
    private function checkDecorations() {
        integer l = panel.testLeftDecoration();
        integer r = panel.testRightDecoration();
        rePointer lp = LoadInteger(HASH_UI,l,HASH_KEY_UI_EXTEND_REPOINTER);
        rePointer rp = LoadInteger(HASH_UI,r,HASH_KEY_UI_EXTEND_REPOINTER);
        assert.Integer(lp.relative,panel.getTitleFrame(),"[AdaptiveFrame] left follows active title");
        assert.Integer(rp.relative,panel.getTitleFrame(),"[AdaptiveFrame] right follows active title");
        assert.Integer(DzFrameGetPointRelativePoint(l,ANCHOR_RIGHT),ANCHOR_LEFT,"[AdaptiveFrame] left targets leading edge");
        assert.Integer(DzFrameGetPointRelativePoint(r,ANCHOR_LEFT),ANCHOR_RIGHT,"[AdaptiveFrame] right targets trailing edge");
    }
    private function finishPreview() {
        edit.setFocus(false);
        tabs[1].baseButton.testPointerEvent(FRAME_MOUSE_LEAVE);
        Trace("[UT_DONE] AdaptiveFrame");
    }
    private function focusPreview() {
        edit.setFocus(true);
        Trace("[AdaptiveSkinFocus] ready");
        UnitTestAutoTimer(5.0,0.0,function finishPreview,null);
    }
    private function centerDemo() {
        if (panel != 0) { panel.setLargeTitle(true).setDragPosition(0.238,0.34); tabs[1].baseButton.testPointerEvent(FRAME_MOUSE_ENTER); Trace("[AdaptiveControls] ready"); Trace("[AdaptiveSkinIdle] ready"); UnitTestAutoTimer(5.0,0.0,function focusPreview,null); }
    }
    private function leftTextDemo() {
        if (panel == 0) { return; }
        panel.setLargeTitle(false);
        Trace("[AdaptiveFrame] left text ready");
        UnitTestAutoTimer(3.0,0.0,function centerDemo,null);
    }
    private function checkRestored() {
        checkTitleHeight("restored short");
        assert.Real(DzFrameGetRealWidth(panel.getTitleFrame()),shortWidth,"[AdaptiveFrame] short title width restored");
        checkDecorations();
        panel.setDragPosition(0.055,0.35);
        Trace("[AdaptiveFrame] left edge ready");
        UnitTestAutoTimer(3.0,0.0,function leftTextDemo,null);
        Trace("[AdaptiveFrame] 自动断言结束，可点击四个按钮和长标题复选框。");
    }
    private function restoreShort() {
        longTitle.setState(false,true);
        changeTitle(longTitle);
        UnitTestAutoTimer(0.4,0.0,function checkRestored,null);
    }
    private function checkLong() {
        checkTitleHeight("long");
        assert.Boolean(DzFrameGetRealWidth(panel.getTitleFrame()) > shortWidth,"[AdaptiveFrame] long title grows");
        checkDecorations();
        Trace("[AdaptiveFrame] long title ready");
        UnitTestAutoTimer(4.0,0.0,function restoreShort,null);
    }
    private function checkTitle() {
        checkTitleHeight("short");
        shortWidth = DzFrameGetRealWidth(panel.getTitleFrame());
        Trace("[AdaptiveFrame] native normal width=" + R2SW(normalWidth,1,5) + " large=" + R2SW(shortWidth,1,5));
        assert.Boolean(shortWidth > normalWidth && DzFrameGetRealHeight(panel.getTitleFrame()) > normalHeight,"[AdaptiveFrame] art title grows");
        checkDecorations();
        longTitle.setState(true,true);
        changeTitle(longTitle);
        UnitTestAutoTimer(0.4,0.0,function checkLong,null);
    }
    private function measureNormal() {
        normalWidth = DzFrameGetRealWidth(panel.getTitleFrame());
        normalHeight = DzFrameGetRealHeight(panel.getTitleFrame());
        checkTitleHeight("normal");
        panel.setLargeTitle(true);
        UnitTestAutoTimer(0.4,0.0,function checkTitle,null);
    }
    private function buildDemo() {
        integer parent;
        integer beforeInset;
        panel = adaptiveFrame.create(DzGetGameUI(),"每日任务",0.40,0.22);
        parent = panel.getRoot().ui;
        panel.getRoot().setAbsPoint(ANCHOR_CENTER,0.4,0.34);
        panel.setDraggable(true);
        beforeInset = uiId.getActiveCount();
        taskRow = frameInset.create(parent,0.36,0.08);
        assert.Integer(uiId.getActiveCount()-beforeInset,11,"[inset] root, content and nine tiles");
        taskRow.getRoot().setPoint(ANCHOR_TOP,parent,ANCHOR_TOP,0,-0.048);
        rewardIcon = uiImage.create(taskRow.getRoot().ui).setTexture("ReplaceableTextures\\CommandButtons\\BTNHealthStone.blp")
            .exReSize(0.036,0.036).exRePoint(ANCHOR_LEFT,taskRow.getRoot().ui,ANCHOR_LEFT,0.009,0);
        taskStripes = uiImage.create(taskRow.getRoot().ui).setTexture("ui\\frame\\task-stripes.blp").exReSize(0.014,0.007)
            .exRePoint(ANCHOR_LEFT,rewardIcon.ui,ANCHOR_RIGHT,0.012,0.009);
        taskName = uiText.create(taskRow.getRoot().ui).setFontSize(6).setText("每日在线1小时")
            .exRePoint(ANCHOR_LEFT,taskStripes.ui,ANCHOR_RIGHT,0.004,0);
        FrameFont(taskName,0.012);
        progress = frameProgress.create(taskRow.getRoot().ui,0.2,0.014);
        progress.root.exRePoint(ANCHOR_LEFT,rewardIcon.ui,ANCHOR_RIGHT,0.012,-0.010);
        longTitle = frameCheckbox.create(parent,"使用长标题",0.11);
        longTitle.root.exRePoint(ANCHOR_TOPLEFT,taskRow.getRoot().ui,ANCHOR_BOTTOMLEFT,0,-0.005);
        longTitle.changed = uiEvent.changeTitle;
        changeTitle(longTitle);
        locked = frameCheckbox.create(parent,"自动领取",0.090);
        locked.root.exRePoint(ANCHOR_LEFT,longTitle.root.ui,ANCHOR_RIGHT,0.006,0);
        locked.setState(true,false);
        dimensions = uiText.create(parent).setFontSize(4)
            .exRePoint(ANCHOR_BOTTOM,parent,ANCHOR_BOTTOM,0,0.047);
        FrameFont(dimensions,0.009);
        addControl(0,"提高宽度");
        addControl(1,"减少宽度");
        addControl(2,"提高高度");
        addControl(3,"减少高度");
        resizePanel(0.40,0.22);
    }
    private function destroyDemo() {
        integer i;
        for (0 <= i <= 3) { buttons[i].destroy(); buttons[i] = 0; }
        dimensions.destroy();
        locked.destroy();
        longTitle.destroy();
        progress.destroy();
        taskName.destroy();
        taskStripes.destroy();
        rewardIcon.destroy();
        taskRow.destroy();
        panel.destroy();
        panel = 0;
    }
    private integer resizeCalls = 0;
    private function countResize(integer id) { resizeCalls += 1; }
    private function createDemo() {
        integer i;
        buildDemo();
        buildControls();
        buttons[0].sizeChanged = uiEvent.countResize;
        buttons[0].setText("提高宽度").setIcon("");
        assert.Integer(resizeCalls,0,"[button] text and icon preserve size");
        buttons[0].setWidth(buttons[0].getWidth());
        assert.Integer(resizeCalls,1,"[button] size callback remains connected");
        buttons[0].sizeChanged = 0;
        assert.Integer(buttons[0].testButtonTiles(),3,"[AdaptiveFrame] horizontal button uses three slices");
        resizePanel(0.54,0.32);
        for (0 <= i <= 3) {
            assert.Real(buttons[i].getHeight(),0.029,"[AdaptiveFrame] fixed button height");
            assert.Real(buttons[i].getWidth(),0.1225,"[AdaptiveFrame] expanded button width");
            assert.Integer(buttons[i].testButtonTiles(),3,"[AdaptiveFrame] resized button uses three slices");
        }
        resizePanel(0.40,0.22);
        buttons[0].testPointerEvent(FRAME_MOUSE_DOWN);
        assert.Real(panel.getWidth(),0.42,"[AdaptiveFrame] wider");
        assert.Real(panel.getContentWidth(),0.392,"[AdaptiveFrame] content follows outer width");
        assert.Real(panel.getContentHeight(),0.166,"[AdaptiveFrame] content excludes header and bottom padding");
        assert.Real(taskRow.getContentWidth(),taskRow.getWidth() - 0.022,"[AdaptiveFrame] inset content padding");
        assert.Real(panel.getHeight(),0.22,"[AdaptiveFrame] width preserves height");
        buttons[1].testPointerEvent(FRAME_MOUSE_DOWN);
        assert.Real(panel.getWidth(),0.40,"[AdaptiveFrame] narrower");
        buttons[2].testPointerEvent(FRAME_MOUSE_DOWN);
        assert.Real(panel.getHeight(),0.235,"[AdaptiveFrame] taller");
        buttons[3].testPointerEvent(FRAME_MOUSE_DOWN);
        assert.Real(panel.getHeight(),0.22,"[AdaptiveFrame] shorter");
        resizePanel(1,0);
        assert.Boolean(!buttons[0].enabled && !buttons[3].enabled,"[AdaptiveFrame] bounds");
        progress.setValue(1,0);
        assert.Integer(progress.value,0,"[AdaptiveFrame] empty progress");
        progress.setValue(1300,1200);
        assert.Integer(progress.value,1200,"[AdaptiveFrame] capped progress");
        progress.setValue(720,1200);
        resizePanel(0.40,0.22);
        panel.setLargeTitle(false);
        UnitTestAutoTimer(0.4,0.0,function measureNormal,null);
    }
    private function checkLegacyDrag() {
        uiImage mover = uiImage.create(DzGetGameUI()).exReSize(0.2,0.12);
        uiBtn hit = uiBtn.createBlank(mover.ui).setAllPoint(mover.ui);
        mover.exRePoint(ANCHOR_TOP,DzGetGameUI(),ANCHOR_TOP,0,-0.05);
        hit.enableDrag(mover.ui,0.15,0.65,0.10,0.40);
        assert.Real(hit.getDragX(),0.4,"[drag] legacy midpoint X");
        assert.Real(hit.getDragY(),0.25,"[drag] legacy midpoint Y");
        hit.setDragPosition(0.3,0.2).enableDrag(mover.ui,0.15,0.65,0.10,0.40);
        assert.Real(hit.getDragX(),0.3,"[drag] legacy re-enable keeps X");
        hit.setDragBounds(0.35,0.55,0.23,0.37);
        assert.Real(hit.getDragY(),0.23,"[drag] legacy bottom clamp");
        hit.destroy();
        mover.destroy();
    }
    private integer baselineDrags;
    private function checkDrag() {
        integer hit = panel.testDragHit();
        integer caption = longTitle.testLabel();
        rePointer captionPoint = LoadInteger(HASH_UI,caption,HASH_KEY_UI_EXTEND_REPOINTER);
        real captionHeight = DzFrameGetRealHeight(caption);
        uiEvent down = LoadInteger(HASH_UI,hit,HASH_KEY_UI_EXTEND_EVENT_LEFT_DOWN);
        real limit = 0.04 - panel.getWidth()*GetResizeRate()*0.5;
        real changed;
        uiDragger dragger = LoadInteger(HASH_UI,hit,HASH_KEY_UI_EXTEND_DRAGGER);
        dragger.leftLimit = -5;
        adaptiveFrame.testWindowResize();
        assert.Real(dragger.leftLimit,limit,"[drag] window resize refreshes auto bounds");
        longTitle.testPointerEvent(FRAME_MOUSE_ENTER);
        assert.Boolean(longTitle.testGlow(),"[checkbox] hover glow");
        longTitle.testPointerEvent(FRAME_MOUSE_DOWN);
        assert.Real(longTitle.testScale(4),0.92,"[checkbox] pressed scale");
        assert.Integer(captionPoint.relative,longTitle.root.ui,"[checkbox] caption anchored to fixed root");
        assert.Real(DzFrameGetRealHeight(caption),captionHeight,"[checkbox] press keeps caption height");
        assert.Boolean(!longTitle.checked,"[checkbox] down does not toggle");
        longTitle.testPointerEvent(FRAME_MOUSE_LEAVE);
        assert.Boolean(!longTitle.testGlow(),"[checkbox] leave hides glow");
        assert.Real(longTitle.testScale(8),1.0,"[checkbox] release scale");
        longTitle.testPointerEvent(FRAME_MOUSE_ENTER);
        longTitle.testPointerEvent(FRAME_MOUSE_UP);
        assert.Boolean(!longTitle.checked,"[checkbox] leave cancels press");
        longTitle.testPointerEvent(FRAME_MOUSE_DOWN);
        longTitle.testScale(4);
        longTitle.show(false).show(true);
        assert.Real(longTitle.testScale(0),1.0,"[checkbox] hide resets scale");
        longTitle.testPointerEvent(FRAME_MOUSE_ENTER);
        longTitle.testPointerEvent(FRAME_MOUSE_DOWN);
        longTitle.setEnabled(false).setEnabled(true);
        longTitle.testPointerEvent(FRAME_MOUSE_UP);
        assert.Boolean(!longTitle.checked && !longTitle.testGlow(),"[checkbox] disable cancels");
        // 新显示或刚启用的控件可能直接收到按下，没有先收到进入。
        longTitle.testPointerEvent(FRAME_MOUSE_DOWN);
        assert.Boolean(longTitle.testGlow() && !longTitle.checked,"[checkbox] down without enter highlights only");
        longTitle.testPointerEvent(FRAME_MOUSE_UP);
        assert.Boolean(longTitle.checked,"[checkbox] up without prior enter toggles");
        longTitle.testPointerEvent(FRAME_MOUSE_UP);
        assert.Boolean(longTitle.checked,"[checkbox] duplicate up ignored");
        longTitle.testClick();
        panel.testCloseClick();
        assert.Boolean(!DzFrameIsVisible(panel.getRoot().ui),"[drag] close handler hides panel");
        panel.show(true);
        assert.Real(panel.getDragX(),0.4,"[drag] preserve absolute X");
        assert.Real(panel.getDragY(),0.34,"[drag] preserve absolute Y");
        panel.setDragPosition(-2,2);
        assert.Real(panel.getDragX(),limit,"[drag] partial left edge");
        assert.Real(panel.getDragY(),0.67,"[drag] partial top edge");
        panel.setSize(0.20,0.055);
        assert.Real(panel.getDragY(),0.6,"[drag] small panel stays reachable");
        panel.setSize(0.12,0.055);
        assert.Boolean(!DzFrameIsVisible(panel.testLeftDecoration()) && !DzFrameIsVisible(panel.testRightDecoration()),"[AdaptiveFrame] narrow header hides decorations");
        panel.setSize(0.40,0.22);
        assert.Boolean(DzFrameIsVisible(panel.testLeftDecoration()) && DzFrameIsVisible(panel.testRightDecoration()),"[AdaptiveFrame] wide header restores decorations");
        down.evaluate(hit);
        uiDragger.moveMouse(-3,3);
        changed = limit + uiDragger.grabOffsetX + 0.01;
        uiDragger.moveMouse(changed,0.3 + uiDragger.grabOffsetY);
        assert.Real(panel.getDragX(),limit + 0.01,"[drag] reversible grab offset");
        uiDragger.releaseMouse();
        assert.Integer(uiDragger.draggingFrame,0,"[drag] global release cancels capture");
        down.evaluate(hit);
        panel.show(false);
        assert.Integer(uiDragger.draggingFrame,0,"[drag] hide cancels capture");
        panel.show(true);
        down.evaluate(hit);
        panel.setDraggable(false).setDraggable(false);
        assert.Integer(uiDragger.draggingFrame,0,"[drag] disable cancels capture");
        assert.Boolean(!HaveSavedInteger(HASH_UI,hit,HASH_KEY_UI_EXTEND_DRAGGER),"[drag] disabled binding removed");
        panel.setDraggable(true);
        assert.Real(panel.getDragX(),limit + 0.01,"[drag] re-enable retains dragged X");
        panel.setPoint(ANCHOR_TOP,DzGetGameUI(),ANCHOR_TOP,0,-0.04);
        assert.Real(panel.getDragY(),0.45,"[drag] top anchor converted to center");
        panel.setDraggable(false);
        panel.getRoot().clearPoint().setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,0,0.02);
        assert.Real(panel.getDragY(),0.32,"[drag] read raw relative root");
        panel.setPoint(ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,0,0.04);
        panel.setDraggable(true).setDraggable(true);
        assert.Real(panel.getDragY(),0.34,"[drag] preserve relative Y");
        assert.Boolean(!HaveSavedInteger(HASH_UI,panel.getRoot().ui,HASH_KEY_UI_EXTEND_REPOINTER),"[drag] old anchor detached");
        panel.setDragBounds(0.25,0.50,0.20,0.40).setSize(0.40,0.22).setDragPosition(1,-1);
        assert.Real(panel.getDragX(),0.50,"[drag] custom right survives resize");
        assert.Real(panel.getDragY(),0.20,"[drag] custom bottom survives resize");
        adaptiveFrame.testWindowResize();
        panel.setDragPosition(1,-1);
        assert.Real(panel.getDragX(),0.50,"[drag] window resize preserves custom bounds");
        panel.setDragPosition(0.4,0.34);
        panel.setDragExclusion(panel.getContentRoot().ui);
        assert.Boolean(LoadInteger(HASH_UI,hit,HASH_KEY_UI_EXTEND_EVENT_LEFT_DOWN)!=down,"[drag] filtered handler installed");
        panel.testDragDown(0.4,0.34);
        assert.Integer(uiDragger.draggingFrame,0,"[drag] content cannot grab panel");
        panel.testDragDown(0.4,0.44);
        assert.Integer(uiDragger.draggingFrame,hit,"[drag] title can grab panel");
        uiDragger.moveMouse(0.38+uiDragger.grabOffsetX,0.32+uiDragger.grabOffsetY);
        assert.Real(panel.getDragX(),0.38,"[drag] move continues across content");
        uiDragger.releaseMouse();
        panel.setDraggable(false).setDraggable(true);
        assert.Boolean(LoadInteger(HASH_UI,hit,HASH_KEY_UI_EXTEND_EVENT_LEFT_DOWN)!=down,"[drag] exclusion survives re-enable");
        panel.testDragDown(0.38,0.32);
        assert.Integer(uiDragger.draggingFrame,0,"[drag] moved content stays excluded");
        panel.setDragExclusion(0);
        panel.testDragDown(0.38,0.32);
        assert.Integer(uiDragger.draggingFrame,hit,"[drag] clear exclusion restores full hit");
        uiDragger.releaseMouse();
        panel.setDragPosition(0.4,0.34);
        assert.Integer(uiDragger.size,baselineDrags + 1,"[drag] exactly one dragger");
    }
    private integer baselineIds;
    private integer baselineSizes;
    private integer baselinePoints;
    private integer activeSizes;
    private integer activePoints;
    private integer cycle = 0;
    private integer tick = 0;

    // 分帧走用户实际的布局路径，避免一次触发执行数十次全量重排。
    private function lifecycleTick() {
        timer driver = GetExpiredTimer();
        if (tick == 0) {
            buildDemo();
            checkDrag();
            buildControls();
            edit.setFocus(true);
            controls.show(false);
            activeSizes = resizer.size;
            activePoints = rePointer.size;
            longTitle.setState(true,true);
            changeTitle(longTitle);
            Trace("[AdaptiveFrame] lifecycle build " + I2S(cycle + 1));
        } else if (tick <= 24) {
            if (ModuloInteger(tick,2) == 1) { resizePanel(0.54,0.32); }
            else { resizePanel(0.34,0.19); }
        } else {
            assert.Boolean(!edit.focused,"[edit] hiding parent releases active focus");
            controls.show(true);
            assert.Real(DzFrameGetWidth(panel.testTitleViewport()),(0.34 - 0.068) * GetResizeRate(),"[AdaptiveFrame] header reserves close hit area");
            assert.Integer(resizer.size,activeSizes,"[AdaptiveFrame] resize registrations stable");
            assert.Integer(rePointer.size,activePoints,"[AdaptiveFrame] anchor registrations stable");
            buttons[0].testPointerEvent(FRAME_MOUSE_ENTER);
            buttons[0].testPointerEvent(FRAME_MOUSE_DOWN);
            assert.String(buttons[0].testAppearance(),"pressed","[AdaptiveFrame] pressed inside");
            buttons[0].testPointerEvent(FRAME_MOUSE_LEAVE);
            buttons[0].testPointerEvent(FRAME_MOUSE_UP);
            assert.String(buttons[0].testAppearance(),"idle","[AdaptiveFrame] release after leave stays idle");
            buttons[0].testPointerEvent(FRAME_MOUSE_ENTER);
            assert.String(buttons[0].testAppearance(),"hover","[AdaptiveFrame] destroy while hovered");
            longTitle.testPointerEvent(FRAME_MOUSE_ENTER);
            longTitle.testPointerEvent(FRAME_MOUSE_DOWN);
            longTitle.testScale(1);
            destroyControls();
            destroyDemo();
            assert.Integer(uiId.getActiveCount(),baselineIds,"[controls] native frame ids returned to baseline");
            assert.Integer(uiDragger.size,baselineDrags,"[drag] destroyed draggers return to baseline");
            assert.Integer(resizer.size,baselineSizes,"[AdaptiveFrame] destroyed sizes return to baseline");
            assert.Integer(rePointer.size,baselinePoints,"[AdaptiveFrame] destroyed anchors return to baseline");
            cycle += 1;
            tick = -1;
            if (cycle == 3) {
                PauseTimer(driver);
                DestroyTimer(driver);
                UnitTestAutoTimer(0.1,0.0,function createDemo,null);
            }
        }
        tick += 1;
        driver = null;
    }
    private function lifecycleTest() {
        timer driver = CreateTimer();
        baselineIds = uiId.getActiveCount();
        baselineDrags = uiDragger.size;
        checkLegacyDrag();
        baselineSizes = resizer.size;
        baselinePoints = rePointer.size;
        TimerStart(driver,0.05,true,function lifecycleTick);
        driver = null;
    }
    private function onInit() {
        UnitTestRegisterChatEvent(function() {
            string command = GetEventPlayerChatString();
            if (GetTriggerPlayer() != GetLocalPlayer() || panel == 0) { return; }
            if (command == "s1") { panel.show(true); }
            else if (command == "s2") { panel.setLargeTitle(false); }
            else if (command == "s3") { panel.setLargeTitle(true); }
        });
        UnitTestAutoTimer(0.5,0.0,function lifecycleTest,null);
    }
}
//! endzinc
#endif
