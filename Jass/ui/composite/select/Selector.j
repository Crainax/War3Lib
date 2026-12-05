#ifndef SelectIncluded
#define SelectIncluded

#include "Crainax/config/SharedMethod.h" // 结构体共用方法
#include "Crainax/ui/constants/UIConstants.j" // UI常量
#include "Crainax/data/audio/MusicConstant.j" // UI常量

//! zinc

/*
选择UI
*/

#define SELECT_FX_CLOSE 13
#define SELECT_FX_PREV 14
#define SELECT_FX_NEXT 15
#define SELECT_FX_ACTION 16
#define SELECT_FX_CAPACITY 17
#define SELECT_UI_MAX_COUNT 12    //一页图标的数量
#define SIZE_ICON_SELECT    0.035 //图标大小
#define SIZE_ICON_GAP_X     0.01  //图标间隔(横)
#define SIZE_ICON_GAP_Y     0.015  //图标间隔(纵)
#define SELECTDATA_FORCE_MAX    100  // 强制处理的 selectData 最大遍历上限
#define SELECTOR_FORCE_CLEAN_MAX 10  // 本地清理的 selector 最大遍历上限

//# dependency:resource/ui/xlimon_selector/action-hover.blp
//# dependency:resource/ui/xlimon_selector/action-idle.blp
//# dependency:resource/ui/xlimon_selector/action-pressed.blp
//# dependency:resource/ui/xlimon_selector/close-hover.blp
//# dependency:resource/ui/xlimon_selector/close-idle.blp
//# dependency:resource/ui/xlimon_selector/next-hover.blp
//# dependency:resource/ui/xlimon_selector/next-idle.blp
//# dependency:resource/ui/xlimon_selector/next-pressed.blp
//# dependency:resource/ui/xlimon_selector/panel.blp
//# dependency:resource/ui/xlimon_selector/prev-hover.blp
//# dependency:resource/ui/xlimon_selector/prev-idle.blp
//# dependency:resource/ui/xlimon_selector/prev-pressed.blp
//# dependency:map/fonts/YaHeiBold.ttf

library Selector requires TooltipHub,ToastHint,Music,Icon,ImageAnim,SyncBus,CardSelector,UIButtonPressFx {

    public  hashtable HASH_SELECT     = InitHashtable();  //存放数据
    private selectData currentSD      = 0;                //回调参数
    private selectData currentSDAsync = 0;                //回调参数(异步调用)
    private integer currentPos        = 0;                //点击位置
    private integer currentIconFrameAsync = 0; // 仅在进入/离开回调中借用
    private integer currentPosAsync   = 0;                //点击位置(异步调用)
    private string currentContent     = null;             //当前文字(返回值)
    private boolean currentShadow     = false;            //当前阴影(返回值)
    private integer selectDataGeneration[];               //按复用 ID 记录生命周期代数

    // 查找同步载荷分隔符，返回 1-based 位置；找不到时返回 0。
    private function FindSelectPayloadSeparator(string s, integer startPos) -> integer {
        integer i; integer len;
        len = StringLength(s);
        if (startPos < 1) { startPos = 1; }
        for (startPos <= i <= len) {
            if (SubStringBJ(s, i, i) == ",") {
                return i;
            }
        }
        return 0;
    }

    //当前触发的SelectData数据
    public function GetSelectData () -> selectData {
        return currentSD;
    }

    //当前触发的SelectData数据
    public function GetSelectDataAsync () -> selectData {
        return currentSDAsync;
    }

    // 当前选项的图标帧，供本地Tooltip定位和owner校验；不得外部销毁。
    public function GetSelectIconFrameAsync() -> integer { return currentIconFrameAsync; }

    // 回调域内完成图标上方/面板两侧的统一定位。
    public function PlaceSelectTooltipAsync() {
        integer panel = 0;
        if (currentSDAsync != 0 && currentSDAsync.uiSelector.isExist()) { panel = currentSDAsync.uiSelector.getMainFrame(); }
        tipUI.placeNearFrameInPanel(currentIconFrameAsync,panel);
    }

    //当前触发的UI的对应位置
    public function GetSelectPosAsync () -> integer {
        return currentPosAsync;
    }

    //当前触发的UI的对应位置
    public function GetSelectPos () -> integer {
        return currentPos;
    }

    //写入返回值
    public function CallbackSelectContent (string s) {
        currentContent = s;
    }

    //写入布尔返回值（用于shadow等布尔型映射）
    public function CallbackSelectShadow (boolean b) {
        currentShadow = b;
    }

    // 本地离开按钮时只收起归属该命中帧的提示。
    public function SelectorHideTip(integer frame) {tipUI.hideByOwner(frame);}

    //选择UI
    public struct selector {

        // UI组件内部共享方法及成员
        STRUCT_SHARED_INNER_UI(selector)

        private selectData sd;                            //数据绑定
        private integer    sessionToken;                  //创建 UI 时捕获的数据生命周期 token
        private icon       icon[SELECT_UI_MAX_COUNT];     //图标(最多12个)
        private uiBtn      slotHit[SELECT_UI_MAX_COUNT]; // 固定尺寸，文字与按压图像共用此锚点
        private uiText     uisTxt[SELECT_UI_MAX_COUNT];   //下方的文字
        private uiImage    uiMain;                        //UI整体框架（背景）
        private uiBtn      uiMainButton;                  //UI整体框架按钮
        private uiText     uiTitle;                       //标题
        private uiImage    uiBtn1Image;                   //刷新按钮图标
        private uiText     uiBtn1Text;                    //刷新按钮文字
        private uiBtn      uiBtn1Button;                  //刷新按钮
        private uiImage    uiCloseImage;                  //关闭图标
        private uiBtn      uiCloseButton;                 //关闭图标按钮
        private uiImage    uiPageUpImage;                 //上一页图标
        private uiImage    uiPageDownImage;               //下一页图标
        private uiBtn      uiPageUpButton;                //上一页按钮
        private uiBtn      uiPageDownButton;              //下一页按钮
        private uiButtonPressFx feedback[SELECT_FX_CAPACITY]; // 12 个槽位及分页、关闭、底部动作
        private integer    currentPage;                   //当前页码
        private integer    totalPage;                     //总页码

        // 悬停状态：进入后未离开，用于在销毁时补发 Leave
        private integer    enteredPos;                    // 当前悬停的选项，0 表示已离开

        // 只清理由本选择器控件拥有的提示，不影响另一面板的新会话。
        private method hideOwnedTooltips() {
            integer i;
            for (1 <= i <= SELECT_UI_MAX_COUNT) {
                if (icon[i] != 0) { tipUI.hideByOwner(icon[i].mainImage.ui); }
            }
            if (uiCloseButton != 0) { tipUI.hideByOwner(uiCloseButton.ui); }
            if (uiPageUpButton != 0) { tipUI.hideByOwner(uiPageUpButton.ui); }
            if (uiPageDownButton != 0) { tipUI.hideByOwner(uiPageDownButton.ui); }
        }

        private method pageItemCount() -> integer {
            return IMinBJ(SELECT_UI_MAX_COUNT, sd.count - (currentPage - 1) * SELECT_UI_MAX_COUNT);
        }

        //刷新UI内容（用于初始化和翻页）
        method refreshContent() {
            integer i; integer createCount; integer row; integer col; integer colsInRow; integer rowCount; integer pos;integer gifIndex;
            real startX; real startY; real offsetX; real offsetY;

            this.hideOwnedTooltips();
            createCount = pageItemCount();

            // 计算行数：每行最多6个
            rowCount = (createCount + 5) / 6;

            // 更新标题显示页码
            if (totalPage > 1) {
                uiTitle.setText(sd.title + "(第" + I2S(currentPage) + "/" + I2S(totalPage) + "页)");
            } else {
                uiTitle.setText(sd.title);
            }

            if (totalPage > 1) {
                DzFrameSetEnable(uiPageUpButton.ui, currentPage > 1);
                DzFrameSetEnable(uiPageDownButton.ui, currentPage < totalPage);
                if (currentPage > 1) {uiPageUpImage.setAlpha(255);} else {feedback[SELECT_FX_PREV].reset(); uiPageUpImage.setAlpha(120);}
                if (currentPage < totalPage) {uiPageDownImage.setAlpha(255);} else {feedback[SELECT_FX_NEXT].reset(); uiPageDownImage.setAlpha(120);}
            }

            // 更新每个图标的内容
            for (1 <= i <= SELECT_UI_MAX_COUNT) {
                if (i <= createCount) {
                    pos = i + (currentPage - 1) * SELECT_UI_MAX_COUNT;

                    // 计算当前图标所在行列（从0开始）
                    row = (i - 1) / 6;
                    col = ModuloInteger(i - 1, 6);

                    // 计算当前行有多少个图标
                    if (row == rowCount - 1) {
                        colsInRow = createCount - row * 6;
                    } else {
                        colsInRow = 6;
                    }

                    // 计算当前行的起始X偏移（使该行居中）
                    startX = 0.0 - (colsInRow - 1) * (SIZE_ICON_SELECT + SIZE_ICON_GAP_X) / 2.0;

                    // 计算整体的起始Y偏移（使所有行垂直居中）
                    startY = (rowCount - 1) * (SIZE_ICON_SELECT + SIZE_ICON_GAP_Y) / 2.0;

                    // 计算当前图标的偏移量
                    offsetX = startX + col * (SIZE_ICON_SELECT + SIZE_ICON_GAP_X);
                    offsetY = startY - row * (SIZE_ICON_SELECT + SIZE_ICON_GAP_Y);

                    // 更新图标位置
                    slotHit[i].exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_CENTER, offsetX, offsetY);

                    // 更新图标纹理
                    currentSDAsync = sd;
                    currentPosAsync = pos;
                    TriggerEvaluate(sd.trRefIcon);
                    icon[i].setTexture(currentContent);

                    // 映射：shadow（仅当存在映射触发器时才调用，避免无谓创建）
                    if (sd.trRefShadow != null) {
                        currentSDAsync = sd;
                        currentPosAsync = pos;
                        TriggerEvaluate(sd.trRefShadow);
                        icon[i].setShadow(currentShadow);
                    }

                    // 映射：grow 流光（通过 CallbackSelectContent 返回 growdata 索引，仅当存在映射触发器时调用）
                    if (sd.trRefGrow != null) {
                        // 先清理一次，避免同一槽位在翻页后的残余/复用导致不一致
                        icon[i].unGrow();
                        currentSDAsync = sd;
                        currentPosAsync = pos;
                        TriggerEvaluate(sd.trRefGrow);
                        gifIndex = S2I(currentContent);
                        if (gifIndex > 0) {
                            icon[i].grow(growdata[gifIndex]);
                        }
                    }

                    // 更新事件数据
                    uiHashTable(slotHit[i].ui).eventdata.bind2(pos);

                    // 更新文字
                    if (sd.trRefName != null && uisTxt[i] != 0) {
                        currentSDAsync = sd;
                        currentPosAsync = pos;
                        TriggerEvaluate(sd.trRefName);
                        uisTxt[i].setText(currentContent)
                            .show(true);
                    }

                    // 显示图标
                    slotHit[i].show(true);
                    icon[i].show(true);
                } else {
                    // 隐藏多余的图标
                    slotHit[i].show(false);
                    feedback[i].reset();
                    icon[i].show(false);
                    // 同时取消可能残留的流光动画
                    icon[i].unGrow();
                    if (uisTxt[i] != 0) {
                        uisTxt[i].show(false);
                    }
                }
            }

            if (sd.trBtn1 == null && uiBtn1Image != 0) { //点了刷新按钮后可能要删除
                uiBtn1Button.show(false);
                feedback[SELECT_FX_ACTION].reset();
                uiBtn1Image.show(false);
            }

        }

        method showAllGIF (growdata gd) {
            integer i; integer createCount;
            if (!this.isExist()) {return;}

            createCount = pageItemCount();

            // 只对当前显示的图标添加 GIF
            for (1 <= i <= createCount) {
                imageAnim.gif(sd.owner, gd, icon[i].mainImage.ui);
            }
        }

        // 对外只读：返回选择器主框 frame（用于外部面板锚定）
        public method getMainFrame() -> integer {
            if (!this.isExist() || uiMain == 0) {
                return 0;
            }
            return uiMain.ui;
        }

        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 测试只借用真实事件帧，不接管组件所有权。
        method testHoverFrame(integer index) -> integer {
            if (index >= 1 && index <= SELECT_UI_MAX_COUNT && icon[index] != 0) { return slotHit[index].ui; }
            if (index == 0 && uiCloseButton != 0) { return uiCloseButton.ui; }
            if (index == -1 && uiPageUpButton != 0) { return uiPageUpButton.ui; }
            if (index == -2 && uiPageDownButton != 0) { return uiPageDownButton.ui; }
            if (index == -3 && uiBtn1Button != 0) { return uiBtn1Button.ui; }
            return 0;
        }
        #endif

        // 本地滚轮入口：从触发 frame 读取实例，翻页到边界后停住。
        private static method onMouseWheelFrame() {
            integer frame = DzGetTriggerUIEventFrame();
            integer targetPage;
            real delta;
            thistype this = uiHashTable(frame).eventdata.get();

            if (!this.isExist()) { return; }
            delta = DzGetWheelDelta();
            if (totalPage <= 1) { return; }
            if (delta < 0) {
                targetPage = IMinBJ(currentPage + 1, totalPage);
            } else if (delta > 0) {
                targetPage = IMaxBJ(currentPage - 1, 1);
            } else {
                return;
            }
            if (targetPage == currentPage) { return; }
            currentPage = targetPage;
            this.refreshContent();
        }

        //创建选择支持异步调用
        static method create (player p,selectData sd) -> thistype {
            integer i;
            thistype this = 0;
            if (!sd.isExist()) {
                DisplayImportantTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "selector.create: selectData not exist");
                return 0;
            }
            if (GetLocalPlayer() != p) {return 0;}
            if (sd.isWaitingInCardQueue()) {return 0;}

            if (sd.uiSelector.isExist() || sd.uiCards.isExist()) {
                DisplayImportantTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "selector.create: selector already exist");
                return 0;
            }
            this = allocate();
            if (!this.isExist()) {
                //创建失败的回调处理，通过异步触发
                syncBus.DzSyncDataEx("Select","Z,"+I2S(sd)+","+I2S(sd.getSessionToken()));
                DisplayImportantTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "selector.create: allocate failed");
                return 0;
            }

            sd.uiSelector = this;
            this.enteredPos = 0;

            totalPage = IMaxBJ(1, (sd.count + SELECT_UI_MAX_COUNT - 1) / SELECT_UI_MAX_COUNT);
            currentPage = 1;
            this.sd = sd; //绑定数据
            this.sessionToken = sd.getSessionToken();

            uiMain = uiImage.create(DzGetGameUI())
                .setTexture("ui\\xlimon_selector\\panel.blp")
                .exReSize(0.3196,0.19);
            uiMainButton = uiBtn.createBlank(uiMain.ui)
                .setAllPoint(uiMain.ui)
                .enableDrag(uiMain.ui,0.15, 0.65, 0.25, 0.5)
                .setDragPosition(0.4,0.25)
                .onMouseWheel(function selector.onMouseWheelFrame);
            uiHashTable(uiMainButton.ui).eventdata.bind(this);

            uiTitle = uiText.create(uiMain.ui)
                .exRePoint(ANCHOR_TOP, uiMain.ui, ANCHOR_TOP, 0, -31.0/1800.0);

            DzFrameSetFont(uiTitle.ui, "fonts\\YaHeiBold.ttf", 0.012, 0);

            // 创建固定数量的图标(SELECT_UI_MAX_COUNT个),后续通过refreshContent控制显示
            for (1 <= i <= SELECT_UI_MAX_COUNT) {
                // 创建图标(初始位置随意,会在refreshContent中更新)

                icon[i] = icon.create(uiMain.ui)
                    .enableResize()
                    .setSize(SIZE_ICON_SELECT, SIZE_ICON_SELECT)
                    .show(false);  // 初始隐藏,由refreshContent控制

                // 注册事件
                slotHit[i] = uiBtn.create(uiMain.ui).exReSize(SIZE_ICON_SELECT, SIZE_ICON_SELECT)
                    .spEnter(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        integer pos = uiHashTable(frame).eventdata.get2();
                        currentSDAsync = sd;
                        currentPosAsync = pos;
                        currentIconFrameAsync = icon[ModuloInteger(pos-1,SELECT_UI_MAX_COUNT)+1].mainImage.ui;
                        this.enteredPos = pos;
                        TriggerEvaluate(sd.trEnter);
                        currentIconFrameAsync = 0;
                        music[MUSIC_INDEX_BTN_OVER_1].play();
                    })
                    .spLeave(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        integer pos = uiHashTable(frame).eventdata.get2();
                        currentSDAsync = sd;
                        currentPosAsync = pos;
                        currentIconFrameAsync = icon[ModuloInteger(pos-1,SELECT_UI_MAX_COUNT)+1].mainImage.ui;
                        tipUI.hideByOwner(currentIconFrameAsync);
                        if (this.enteredPos == pos) { this.enteredPos = 0; }
                        TriggerEvaluate(sd.trLeave);
                        currentIconFrameAsync = 0;
                    })
                    .onMouseWheel(function selector.onMouseWheelFrame)
                    .spClick(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        integer pos = uiHashTable(frame).eventdata.get2();
                        syncBus.DzSyncDataEx("Select", "D,"+I2S(this.sd)+","+I2S(this.sessionToken)+","+I2S(pos));
                        music[MUSIC_INDEX_BTN_CLICK].play();
                    });
                icon[i].mainImage.exRePoint(ANCHOR_CENTER, slotHit[i].ui, ANCHOR_CENTER, 0, 0);
                uiHashTable(slotHit[i].ui).eventdata.bind(this);

                feedback[i] = uiButtonPressFx.bind(slotHit[i].ui, icon[i].mainImage.ui, 1.0, null, false);
                if (sd.trRefName != null) {
                    uisTxt[i] = uiText.create(uiMain.ui)
                            .setAlign(4)
                        .setPoint(ANCHOR_TOP, slotHit[i].ui, ANCHOR_BOTTOM, 0, -0.002)
                        .show(false);  // 初始隐藏,由refreshContent控制
                    DzFrameSetFont(uisTxt[i].ui, "fonts\\YaHeiBold.ttf", 0.0062, 0);
                }
            }

            if (sd.trClose != null) { // 创建关闭按钮
                uiCloseImage = uiImage.create(uiMain.ui)
                    .exReSize(0.029,0.029)
                    .setTexture("ui\\xlimon_selector\\close-idle.blp")
                    .exRePoint(ANCHOR_TOPRIGHT, uiMain.ui, ANCHOR_TOPRIGHT, -14.0/1800.0,-14.0/1800.0);
                uiCloseButton = uiBtn.create(uiMain.ui)
                    .exReSize(0.029,0.029)
                    .exRePoint(ANCHOR_TOPRIGHT, uiMain.ui, ANCHOR_TOPRIGHT, -14.0/1800.0,-14.0/1800.0)
                    .spEnter(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        tipUI.showTitle(frame,"关闭选择");
                        tipUI.placeNearFrame(uiCloseImage.ui,true);
                        music[MUSIC_INDEX_BTN_OVER_1].play();
                    })
                    .spLeave(uiEvent.SelectorHideTip)
                    .spClick(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        syncBus.DzSyncDataEx("Select","C,"+I2S(this.sd)+","+I2S(this.sessionToken)); //触发数据传送
                        music[MUSIC_INDEX_BTN_CLICK].play();
                    });
                uiHashTable(uiCloseButton.ui).eventdata.bind(this);
                feedback[SELECT_FX_CLOSE] = uiButtonPressFx.bind(uiCloseButton.ui, uiCloseImage.ui, 1.0, "ui\\xlimon_selector\\close", false);
            }

            if (totalPage > 1) { // 大于1页可以创建翻页
                uiPageUpImage = uiImage.create(uiMain.ui)
                    .exReSize(0.023,0.029)
                    .setTexture("ui\\xlimon_selector\\prev-idle.blp")
                    .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_LEFT, 0.0148, 0);
                uiPageUpButton = uiBtn.create(uiMain.ui)
                    .exReSize(0.023,0.029)
                    .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_LEFT, 0.0148, 0)
                    .spEnter(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        tipUI.showTitle(frame,"上一页");
                        tipUI.placeNearFrame(uiPageUpImage.ui,true);
                        music[MUSIC_INDEX_BTN_OVER_1].play();
                    })
                    .spLeave(uiEvent.SelectorHideTip)
                    .onMouseWheel(function selector.onMouseWheelFrame)
                    .spClick(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        if (currentPage <= 1) {return;}
                        music[MUSIC_INDEX_BTN_CLICK].play();
                        currentPage -= 1;
                        this.refreshContent();
                    });
                uiHashTable(uiPageUpButton.ui).eventdata.bind(this);
                feedback[SELECT_FX_PREV] = uiButtonPressFx.bind(uiPageUpButton.ui, uiPageUpImage.ui, 1.0, "ui\\xlimon_selector\\prev", true);

                uiPageDownImage = uiImage.create(uiMain.ui)
                    .exReSize(0.023,0.029)
                    .setTexture("ui\\xlimon_selector\\next-idle.blp")
                    .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_RIGHT, -0.0148, 0);
                uiPageDownButton = uiBtn.create(uiMain.ui)
                    .exReSize(0.023,0.029)
                    .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_RIGHT, -0.0148, 0)
                    .spEnter(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        tipUI.showTitle(frame,"下一页");
                        tipUI.placeNearFrame(uiPageDownImage.ui,true);
                        music[MUSIC_INDEX_BTN_OVER_1].play();
                    })
                    .spLeave(uiEvent.SelectorHideTip)
                    .onMouseWheel(function selector.onMouseWheelFrame)
                    .spClick(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        if (currentPage >= totalPage) {return;}
                        music[MUSIC_INDEX_BTN_CLICK].play();
                        currentPage += 1;
                        this.refreshContent();
                    });
                uiHashTable(uiPageDownButton.ui).eventdata.bind(this);
                feedback[SELECT_FX_NEXT] = uiButtonPressFx.bind(uiPageDownButton.ui, uiPageDownImage.ui, 1.0, "ui\\xlimon_selector\\next", true);
            }

            if (sd.trBtn1 != null) { // 创建功能按钮
                uiBtn1Image = uiImage.create(uiMain.ui)
                    .exReSize(130.0/1800.0,52.0/1800.0)
                    .setTexture("ui\\xlimon_selector\\action-idle.blp")
                    .exRePoint(ANCHOR_BOTTOM, uiMain.ui, ANCHOR_BOTTOM, 0,12.0/1800.0);
                uiBtn1Text = uiText.create(uiBtn1Image.ui)
                    .setAllPoint(uiBtn1Image.ui)
                    .setAlign(4)
                    .setText(sd.btn1Text);
                DzFrameSetFont(uiBtn1Text.ui, "fonts\\YaHeiBold.ttf", 0.011, 0);
                uiBtn1Button = uiBtn.create(uiMain.ui)
                    .exReSize(130.0/1800.0,52.0/1800.0)
                    .exRePoint(ANCHOR_BOTTOM, uiMain.ui, ANCHOR_BOTTOM, 0,12.0/1800.0)
                    .spClick(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        syncBus.DzSyncDataEx("Select","F,"+I2S(this.sd)+","+I2S(this.sessionToken)); //触发数据传送
                        music[MUSIC_INDEX_BTN_CLICK].play();
                    });
                uiHashTable(uiBtn1Button.ui).eventdata.bind(this);
                feedback[SELECT_FX_ACTION] = uiButtonPressFx.bind(uiBtn1Button.ui, uiBtn1Image.ui, 1.0, "ui\\xlimon_selector\\action", true);
            }

            refreshContent();
            return this;
        }
        method onDestroy () { //析构()
            integer j;
            if (!this.isExist()) {return;}
            this.hideOwnedTooltips();
            // 若存在“进入未离开”的悬停，则在销毁前补发一次 Leave 回调
            if (enteredPos > 0 && sd != 0 && sd.trLeave != null) {
                currentSDAsync = sd;
                currentPosAsync = enteredPos;
                currentIconFrameAsync = icon[ModuloInteger(enteredPos-1,SELECT_UI_MAX_COUNT)+1].mainImage.ui;
                TriggerEvaluate(sd.trLeave);
                currentIconFrameAsync = 0;
            }
            enteredPos = 0;
            sessionToken = 0;
            for (1 <= j <= SELECT_FX_ACTION) {
                if (feedback[j] != 0) {feedback[j].destroy(); feedback[j] = 0;}
            }
            // 销毁icon数组及下方文字
            for (1 <= j <= SELECT_UI_MAX_COUNT) {
                if (icon[j] != 0) {
                    icon[j].destroy();
                    icon[j] = 0;
                }
                if (slotHit[j] != 0) {slotHit[j].destroy(); slotHit[j] = 0;}
                if (uisTxt[j] != 0) {
                    uisTxt[j].destroy();
                    uisTxt[j] = 0;
                }
            }
            sd = 0; //绑定数据归0
            // 销毁UI框体以及其它UI组件
            if (uiTitle != 0) { uiTitle.destroy(); uiTitle = 0; }
            if (uiPageUpButton != 0) { uiPageUpButton.destroy(); uiPageUpButton = 0; }
            if (uiPageDownButton != 0) { uiPageDownButton.destroy(); uiPageDownButton = 0; }
            if (uiPageUpImage != 0) { uiPageUpImage.destroy(); uiPageUpImage = 0; }
            if (uiPageDownImage != 0) { uiPageDownImage.destroy(); uiPageDownImage = 0; }
            if (uiBtn1Button != 0) { uiBtn1Button.destroy(); uiBtn1Button = 0; }
            if (uiBtn1Text != 0) { uiBtn1Text.destroy(); uiBtn1Text = 0; }
            if (uiBtn1Image != 0) { uiBtn1Image.destroy(); uiBtn1Image = 0; }
            if (uiCloseButton != 0) { uiCloseButton.destroy(); uiCloseButton = 0; }
            if (uiCloseImage != 0) { uiCloseImage.destroy(); uiCloseImage = 0; }
            if (uiMainButton != 0) { uiMainButton.destroy(); uiMainButton = 0; }
            if (uiMain != 0) { uiMain.destroy(); uiMain = 0; }
        }

    }

    //选择UI对应的数据(同步调用)
    public struct selectData {
        integer count;      //一共多少个选择
        string  title;      //标题
        string  btn1Text;   //按钮1文字
        string  btn2Text;   //仅卡牌选择器显示
        string  btn3Text;   //仅卡牌选择器显示
        boolean cardCanFold;
        string cardCloseText;
        string cardPanelText;
        cardPanelEvent cardPanel; // 同步配置；回调仅控制本地面板显隐。
        cardPanelClaim claimCardPanel; // 可选，仅在 owner 的新卡面创建成功时调用一次。
        private static thistype firstCard = 0;
        private static thistype lastCard = 0;
        private thistype prevCard;
        private thistype nextCard;
        private boolean queuedCard;
        trigger trRefName;  //映射关系:图标文字
        trigger trRefCardQuality; // CallbackSelectContent: 1..5
        trigger trRefCardTitle; // 独立顶部标题栏文字
        trigger trRefDescription; // 卡牌正文映射，使用 CallbackSelectContent 返回
        private trigger trRefCardFooter;
        trigger trRefIcon;  //映射关系:图标
        trigger trRefShadow; //映射关系:阴影（布尔）
        trigger trRefGrow;   //映射关系:流光（growdata 索引）
        trigger trEnter;    //按钮进入事件触发器
        trigger trLeave;    //按钮离开事件触发器
        trigger trClick;    //按钮点击事件触发器
        trigger trClose;    //右上角的关闭事件触发回调
        trigger trBtn1;     //按钮事件1(下方的)
        trigger trBtn2;     //卡牌按钮2，同步注册/回调
        trigger trBtn3;     //卡牌按钮3，同步注册/回调
        trigger trFail;     //UI创建失败的回调触发器
        player  owner;      //拥有者
        selector uiSelector;  //绑定的选择UI
        cardSelector uiCards; // 本地卡牌展示，不能据此决定同步业务分支
        private integer resolvingPos; // 同步回调期间的牌位；销毁时用于离场动画
        private integer sessionToken; //当前 ID 生命周期 token，防止延迟包命中复用实例

        // UI组件内部共享方法及成员
        STRUCT_SHARED_INNER_UI(selectData)

        static method create (player p,integer count) -> thistype {
            thistype this = allocate();
            if (this <= 0) {return 0;}
            selectDataGeneration[this] += 1;
            if (selectDataGeneration[this] <= 0) {
                selectDataGeneration[this] = 1;
            }
            this.sessionToken = selectDataGeneration[this];
            this.count = count;
            this.title = null;
            this.btn1Text = null;
            this.btn2Text = null; this.btn3Text = null;
            this.trBtn2 = null; this.trBtn3 = null;
            this.uiSelector = 0;
            this.uiCards = 0;
            cardCanFold = false; cardCloseText = "取消选择"; cardPanelText = ""; cardPanel = 0; claimCardPanel = 0;
            prevCard = 0; nextCard = 0; queuedCard = false;
            this.resolvingPos = 0;
            this.trRefDescription = null;
            this.trRefCardFooter = null;
            this.trRefCardQuality = null; this.trRefCardTitle = null;
            this.owner = p;
            return this;
        }

        // 同步协议只读 token：延迟回调必须同时校验 ID 与本值。
        public method getSessionToken() -> integer {
            if (!this.isExist()) { return 0; }
            return this.sessionToken;
        }

        // 与其他 reflect/register 一样，必须全端同步注册经典 trigger。
        method reflectDescription(code func) {
            if (!this.isExist()) {return;}
            if (trRefDescription != null) {DestroyTrigger(trRefDescription);}
            trRefDescription = CreateTrigger();
            TriggerAddCondition(trRefDescription, Condition(func));
        }

        // 仅本地 UI 刷新；每项映射沿用 GetSelectDataAsync/GetSelectPosAsync。
        // 与其他映射一样全端注册；回调仅返回本地展示内容。
        method reflectCardQuality(code func) {
            if (!this.isExist()) {return;}
            if (trRefCardQuality != null) {DestroyTrigger(trRefCardQuality);}
            trRefCardQuality = CreateTrigger();
            TriggerAddCondition(trRefCardQuality, Condition(func));
        }
        // 与其他映射一样全端注册；回调仅返回本地展示内容。
        method reflectCardTitle(code func) {
            if (!this.isExist()) {return;}
            if (trRefCardTitle != null) {DestroyTrigger(trRefCardTitle);}
            trRefCardTitle = CreateTrigger();
            TriggerAddCondition(trRefCardTitle, Condition(func));
        }

        // 与其他卡牌映射一样全端注册，仅在 owner 刷新卡面时求值。
        method reflectCardFooter(code func) {
            if (!this.isExist()) {return;}
            if (trRefCardFooter != null) {DestroyTrigger(trRefCardFooter);}
            trRefCardFooter = CreateTrigger();
            TriggerAddCondition(trRefCardFooter, Condition(func));
        }

        method refreshCards() {
            integer i; integer gifIndex;
            cardSelectorItem card;
            if (!this.isExist() || GetLocalPlayer() != owner || !uiCards.isExist()) {return;}
            uiCards.canFold = cardCanFold;
            uiCards.onPanel = cardPanel;
            uiCards.panelText = cardPanelText;
            uiCards.closeText = cardCloseText;
            uiCards.setHeader(title, trClose != null, trBtn1 != null, btn1Text,
                trBtn2 != null, btn2Text, trBtn3 != null, btn3Text);
            for (1 <= i <= count) {
                card = uiCards.getItem(i);
                if (card != 0) {
                    currentSDAsync = this; currentPosAsync = i; currentContent = "";
                    if (trRefIcon != null) {TriggerEvaluate(trRefIcon);}
                    card.artwork.setTexture(currentContent).show(currentContent != null && currentContent != "");
                    currentSDAsync = this; currentPosAsync = i; currentContent = "";
                    if (trRefName != null) {TriggerEvaluate(trRefName);}
                    card.heading.setText(currentContent);
                    currentSDAsync = this; currentPosAsync = i; currentContent = "";
                    if (trRefDescription != null) {TriggerEvaluate(trRefDescription);}
                    card.setDescription(currentContent);
                    currentSDAsync = this; currentPosAsync = i; currentContent = "";
                    if (trRefCardFooter != null) {TriggerEvaluate(trRefCardFooter);}
                    if (currentContent == null || currentContent == "") {card.footer.setText("").show(false);}
                    else {card.footer.setText(currentContent).show(true);}
                    currentSDAsync = this; currentPosAsync = i; currentContent = "1";
                    if (trRefCardQuality != null) {TriggerEvaluate(trRefCardQuality);}
                    card.setQuality(S2I(currentContent));
                    currentSDAsync = this; currentPosAsync = i; currentContent = "";
                    if (trRefCardTitle != null) {TriggerEvaluate(trRefCardTitle);}
                    card.setBadgeText(currentContent);
                    currentSDAsync = this; currentPosAsync = i; currentShadow = false;
                    if (trRefShadow != null) {TriggerEvaluate(trRefShadow);}
                    card.artwork.setShadow(currentShadow);
                    card.artwork.unGrow();
                    currentSDAsync = this; currentPosAsync = i; currentContent = "";
                    if (trRefGrow != null) {TriggerEvaluate(trRefGrow);}
                    gifIndex = S2I(currentContent);
                    if (gifIndex > 0) {card.artwork.grow(growdata[gifIndex]);}
                }
            }
        }

        private method createCardView() -> boolean {
            if (count < 1 || count > 5 || trClick == null) {return false;}
            uiCards = cardSelector.createWithPanelClaim(this, sessionToken, count, claimCardPanel);
            if (!uiCards.isExist()) {return false;}
            refreshCards();
            return true;
        }

        // 返回值只代表本地 UI，不能用来决定同步业务。
        method showCards() -> boolean {
            if (!this.isExist() || GetLocalPlayer() != owner || hasLocalView()) {return false;}
            if (createCardView()) {return true;}
            syncBus.DzSyncDataEx("Select", "Z," + I2S(this) + "," + I2S(sessionToken));
            return false;
        }

        private method presentFirstCard() {
            // 回退复用同一组候选，旧窗口分配失败时由其原有 Z 协议接管。
            if (!createCardView()) {selector.create(owner, this);}
        }

        method hasLocalView() -> boolean {
            return queuedCard || uiCards.isExist() || uiSelector.isExist();
        }

        // 本地等待项不能被旧入口提前展示；队首仍可回退到普通窗口。
        method isWaitingInCardQueue() -> boolean {
            return queuedCard && this != firstCard;
        }

        // 同一客户端仅展示队首；候选、奖励及等待顺序均不参与游戏判定。
        method queueCards() {
            if (!this.isExist() || GetLocalPlayer() != owner || hasLocalView()) {return;}
            queuedCard = true;
            prevCard = lastCard;
            if (lastCard == 0) {firstCard = this;} else {lastCard.nextCard = this;}
            lastCard = this;
            if (firstCard == this) {presentFirstCard();}
        }

        private method dequeueCard() {
            boolean wasFirst = firstCard == this;
            if (!queuedCard) {return;}
            if (prevCard == 0) {firstCard = nextCard;} else {prevCard.nextCard = nextCard;}
            if (nextCard == 0) {lastCard = prevCard;} else {nextCard.prevCard = prevCard;}
            prevCard = 0; nextCard = 0; queuedCard = false;
            if (wasFirst && firstCard != 0) {firstCard.presentFirstCard();}
        }

        // Z 已校验 owner 和 token。先让出无窗口的本地队首，再同步通知业务。
        method dispatchFail() {
            if (GetLocalPlayer() == owner && this == firstCard && !uiCards.isExist() && !uiSelector.isExist()) {
                dequeueCard();
            }
            if (trFail != null) {
                currentSD = this;
                TriggerEvaluate(trFail);
            }
        }

        // 全端同步调用；保留旧选择器回调语义。sd 被销毁/复用后不再读取旧实例。
        method dispatchClick(integer pos) {
            integer token = sessionToken;
            if (trClick == null) {return;}
            resolvingPos = pos;
            currentSD = this; currentPos = pos;
            TriggerEvaluate(trClick);
            if (this.isExist()) {
                if (sessionToken == token) {
                    resolvingPos = 0;
                    if (GetLocalPlayer() == owner && uiCards.isExist()) {uiCards.resume(); refreshCards();}
                }
            }
        }

        //映射关系:图标文字
        method reflectName (code func)  -> nothing {
            if (!this.isExist()) {return;}
            if (trRefName != null) { DestroyTrigger(trRefName); trRefName = null; }
            trRefName = CreateTrigger();
            TriggerAddCondition(trRefName, Condition(func));
        }

        //映射关系:图标
        method reflectIcon (code func)  -> nothing {
            if (!this.isExist()) {return;}
            if (trRefIcon != null) { DestroyTrigger(trRefIcon); trRefIcon = null; }
            trRefIcon = CreateTrigger();
            TriggerAddCondition(trRefIcon, Condition(func));
        }

        //映射关系:shadow（布尔）
        method reflectShadow (code func) -> nothing {
            if (!this.isExist()) {return;}
            if (trRefShadow != null) { DestroyTrigger(trRefShadow); trRefShadow = null; }
            trRefShadow = CreateTrigger();
            TriggerAddCondition(trRefShadow, Condition(func));
        }

        //映射关系:grow 流光（通过 CallbackSelectContent 返回 growdata 索引）
        method reflectGrow (code func) -> nothing {
            if (!this.isExist()) {return;}
            if (trRefGrow != null) { DestroyTrigger(trRefGrow); trRefGrow = null; }
            trRefGrow = CreateTrigger();
            TriggerAddCondition(trRefGrow, Condition(func));
        }

        //按钮进入事件触发器
        method registerEnter (code enter)  -> nothing {
            if (!this.isExist()) {return;}
            if (trEnter != null) { DestroyTrigger(trEnter); trEnter = null; }
            trEnter = CreateTrigger();
            TriggerAddCondition(trEnter, Condition(enter));
        }

        //按钮离开事件触发器
        method registerLeave (code leave)  -> nothing {
            if (!this.isExist()) {return;}
            if (trLeave != null) { DestroyTrigger(trLeave); trLeave = null; }
            trLeave = CreateTrigger();
            TriggerAddCondition(trLeave, Condition(leave));
        }

        //按钮点击事件触发器
        method registerClick (code click)  -> nothing {
            if (!this.isExist()) {return;}
            if (trClick != null) { DestroyTrigger(trClick); trClick = null; }
            trClick = CreateTrigger();
            TriggerAddCondition(trClick, Condition(click));
        }

        //按钮关闭事件触发器
        method registerClose (code close)  -> nothing {
            if (!this.isExist()) {return;}
            if (trClose != null) { DestroyTrigger(trClose); trClose = null; }
            trClose = CreateTrigger();
            TriggerAddCondition(trClose, Condition(close));
        }

        //按钮1事件触发器
        method registerBtn1 (code btn1)  -> nothing {
            if (!this.isExist()) {return;}
            if (trBtn1 != null) { DestroyTrigger(trBtn1); trBtn1 = null; }
            trBtn1 = CreateTrigger();
            TriggerAddCondition(trBtn1, Condition(btn1));
        }

        method destroyBtn1 () {
            if (!this.isExist()) {return;}
            if (trBtn1 != null) {DestroyTrigger(trBtn1);trBtn1 = null;}
            if (uiSelector != 0 && GetLocalPlayer() == this.owner) {
                uiSelector.refreshContent();
            }
            refreshCards();
        }

        // 卡牌按钮2：必须全端同步注册；回调经 Select 延迟收包执行。
        method registerBtn2(code callback) {
            if (!this.isExist()) {return;}
            if (trBtn2 != null) {DestroyTrigger(trBtn2);}
            trBtn2 = CreateTrigger();
            TriggerAddCondition(trBtn2, Condition(callback));
        }
        // 卡牌按钮3：必须全端同步注册；不改变旧 Selector 的按钮布局。
        method registerBtn3(code callback) {
            if (!this.isExist()) {return;}
            if (trBtn3 != null) {DestroyTrigger(trBtn3);}
            trBtn3 = CreateTrigger();
            TriggerAddCondition(trBtn3, Condition(callback));
        }
        // 全端删除按钮回调，本地刷新卡牌布局。
        method destroyBtn2() {
            if (!this.isExist()) {return;}
            if (trBtn2 != null) {DestroyTrigger(trBtn2); trBtn2 = null;}
            refreshCards();
        }
        // 全端删除按钮3回调，本地刷新卡牌布局。
        method destroyBtn3() {
            if (!this.isExist()) {return;}
            if (trBtn3 != null) {DestroyTrigger(trBtn3); trBtn3 = null;}
            refreshCards();
        }

        //创建失败的回调触发器
        method registerFail (code fail)  -> nothing {
            if (!this.isExist()) {return;}
            if (trFail != null) { DestroyTrigger(trFail); trFail = null; }
            trFail = CreateTrigger();
            TriggerAddCondition(trFail, Condition(fail));
        }

        method onDestroy () {
            if (!this.isExist()) {return;}
            if (GetLocalPlayer() == this.owner && uiCards.isExist()) {
                if (resolvingPos > 0 && nextCard == 0) {uiCards.finish(resolvingPos);}
                else {uiCards.destroy();}
                uiCards = 0;
            }
            this.count = 0;
            if (uiSelector != 0 && GetLocalPlayer() == this.owner) {
                uiSelector.destroy();uiSelector = 0;
            }
            if (GetLocalPlayer() == owner) {dequeueCard();}
            if (trRefName != null) {DestroyTrigger(trRefName);trRefName = null;}
            if (trRefCardQuality != null) {DestroyTrigger(trRefCardQuality);trRefCardQuality = null;}
            if (trRefCardTitle != null) {DestroyTrigger(trRefCardTitle);trRefCardTitle = null;}
            if (trRefDescription != null) {DestroyTrigger(trRefDescription);trRefDescription = null;}
            if (trRefCardFooter != null) {DestroyTrigger(trRefCardFooter);trRefCardFooter = null;}
            if (trRefIcon != null) {DestroyTrigger(trRefIcon);trRefIcon = null;}
            if (trRefShadow != null) {DestroyTrigger(trRefShadow);trRefShadow = null;}
            if (trRefGrow != null) {DestroyTrigger(trRefGrow);trRefGrow = null;}
            if (trEnter != null) {DestroyTrigger(trEnter);trEnter = null;}
            if (trLeave != null) {DestroyTrigger(trLeave);trLeave = null;}
            if (trClose != null) {DestroyTrigger(trClose);trClose = null;}
            if (trBtn1 != null) {DestroyTrigger(trBtn1);trBtn1 = null;}
            if (trBtn2 != null) {DestroyTrigger(trBtn2);trBtn2 = null;}
            if (trBtn3 != null) {DestroyTrigger(trBtn3);trBtn3 = null;}
            if (trClick != null) {DestroyTrigger(trClick);trClick = null;}
            if (trFail != null) {DestroyTrigger(trFail);trFail = null;}
            this.sessionToken = 0;
            this.owner = null;
            FlushChildHashtable(HASH_SELECT,this);
        }

        // 对外接口：强制触发该玩家的选择并清理残留 UI
        // 用途：修复小概率 UI 出现但点击无效的问题
        static method forceClickAndCleanup(player p) {
            integer i; integer j; integer token; selectData sd; selector ui;

            // 先遍历固定上限范围内的 selectData
            for (1 <= i <= SELECTDATA_FORCE_MAX) {
                sd = i;
                if (sd.isExist()) {
                    if (sd.owner == p) {
                        if (sd.trClick != null) {
                            // 模拟一次点击（位置固定为1）
                            token = sd.getSessionToken();
                            sd.dispatchClick(1);
                            // 保留数据的业务也清理本地卡牌；不得误关回调中新建的会话。
                            if (sd.isExist()) {
                                if (sd.getSessionToken() == token && GetLocalPlayer() == p) {
                                    if (sd.uiCards.isExist()) {sd.uiCards.destroy(); sd.uiCards = 0;}
                                    sd.dequeueCard();
                                }
                            }
                        }
                    }
                }
            }

            // 仅在本地玩家为 p 时，尝试清理残留 UI（遍历少量 selector）
            if (GetLocalPlayer() == p) {
                for (1 <= j <= SELECTOR_FORCE_CLEAN_MAX) {
                    ui = j;
                    if (ui.isExist()) {
                        ui.destroy();
                        ui = 0;
                    }
                }
            }

            // 句柄置空
            p = null; sd = 0; ui = 0;
        }
    }

    function onInit () {
        // 使用单通道总线 Select
        syncBus.onDataSyncLater("Select", function () -> boolean {
            string str; string opcode; string canonical;
            player p; selectData sd;
            integer sep1; integer sep2; integer sep3; integer sep4;
            integer token; integer pos;
            str = syncBus.getPayload();
            p = syncBus.getPlayer();

            opcode = SubStringBJ(str, 1, 1);
            sep1 = FindSelectPayloadSeparator(str, 1);
            sep2 = FindSelectPayloadSeparator(str, sep1 + 1);
            sep3 = FindSelectPayloadSeparator(str, sep2 + 1);
            sep4 = FindSelectPayloadSeparator(str, sep3 + 1);

            if (sep1 == 2 && sep2 > sep1 + 1) {
                sd = S2I(SubStringBJ(str, sep1 + 1, sep2 - 1));
                token = S2I(SubStringBJ(str, sep2 + 1, StringLength(str)));

                if (opcode == "D") {
                    if (sep3 > sep2 + 1 && sep4 == 0) {
                        token = S2I(SubStringBJ(str, sep2 + 1, sep3 - 1));
                        pos = S2I(SubStringBJ(str, sep3 + 1, StringLength(str)));
                        canonical = "D,"+I2S(sd)+","+I2S(token)+","+I2S(pos);
                        if (token > 0 && pos > 0 && str == canonical && sd.isExist()) {
                            if (sd.getSessionToken() == token && sd.owner == p && pos <= sd.count && sd.trClick != null) {
                                sd.dispatchClick(pos);
                            }
                        }
                    }
                } else if (sep3 == 0 && (opcode == "C" || opcode == "F" || opcode == "G" || opcode == "H" || opcode == "Z")) {
                    canonical = opcode+","+I2S(sd)+","+I2S(token);
                    if (token > 0 && str == canonical && sd.isExist()) {
                        if (sd.getSessionToken() == token && sd.owner == p
                            && (opcode != "G" || sd.trBtn2 != null) && (opcode != "H" || sd.trBtn3 != null)) {
                            if (opcode == "C" && sd.trClose != null) {
                                currentSD = sd;
                                TriggerEvaluate(sd.trClose);
                            } else if (opcode == "F" && sd.trBtn1 != null) {
                                currentSD = sd;
                                TriggerEvaluate(sd.trBtn1);
                            } else if (opcode == "G" && sd.trBtn2 != null) {
                                currentSD = sd;
                                TriggerEvaluate(sd.trBtn2);
                            } else if (opcode == "H" && sd.trBtn3 != null) {
                                currentSD = sd;
                                TriggerEvaluate(sd.trBtn3);
                            } else if (opcode == "Z") {
                                sd.dispatchFail();
                            }
                            // 刷新/关闭回调若保留本轮数据，则解锁卡牌交互。
                            if (opcode != "Z" && sd.isExist()) {
                                if (sd.getSessionToken() == token && GetLocalPlayer() == p && sd.uiCards.isExist()) {
                                    sd.uiCards.resume(); sd.refreshCards();
                                }
                            }
                        }
                    }
                }
            }

            str = null; opcode = null; canonical = null; p = null; sd = 0;
            return true;
        });
    }

}

#undef SELECT_FX_CLOSE
#undef SELECT_FX_PREV
#undef SELECT_FX_NEXT
#undef SELECT_FX_ACTION
#undef SELECT_FX_CAPACITY
#undef SELECT_UI_MAX_COUNT
#undef SIZE_ICON_SELECT
#undef SIZE_ICON_GAP_X
#undef SIZE_ICON_GAP_Y
#undef SELECTDATA_FORCE_MAX
#undef SELECTOR_FORCE_CLEAN_MAX

//! endzinc

#endif
