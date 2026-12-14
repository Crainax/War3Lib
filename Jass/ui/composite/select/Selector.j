#ifndef SelectIncluded
#define SelectIncluded

#include "Crainax/config/SharedMethod.h" // 结构体共用方法
#include "Crainax/ui/constants/UIConstants.j" // UI常量
#include "Crainax/data/audio/MusicConstant.j" // UI常量

//! zinc

/*
选择UI
*/

#define SELECT_UI_MAX_COUNT 12    //一页图标的数量
#define SIZE_ICON_SELECT    0.035 //图标大小
#define SIZE_ICON_GAP_X     0.01  //图标间隔(横)
#define SIZE_ICON_GAP_Y     0.015  //图标间隔(纵)
#define SELECT_ACTION_GAP   0.008
#define SELECT_ACTION_WIDTH 0.304  // 预留面板两侧边框
#define SELECTDATA_FORCE_MAX    100  // 强制处理的 selectData 最大遍历上限
#define SELECTOR_FORCE_CLEAN_MAX 10  // 本地清理的 selector 最大遍历上限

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

library Selector requires TooltipHub,ToastHint,Music,Icon,ImageAnim,SyncBus,CardSelector,UIButtonPressFx,UISliceButton {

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

    // 只在本地悬停回调中借用当前视图，迟到的 leave 不能撤销新会话。
    public function SelectHideTooltipAsync() {tipUI.hideByOwner(GetSelectIconFrameAsync());}

    // 悬停回调内，网格提示在按钮左侧或右侧垂直居中，其他视图沿用面板内定位。
    public function PlaceSelectTooltipAsync() {
        integer panel = 0;
        if (currentSDAsync != 0 && currentSDAsync.localPreferSideTip) {
            tipUI.placeNearFrameSide(currentIconFrameAsync);
        } else {
            if (currentSDAsync != 0) {panel = currentSDAsync.getLocalViewFrame();}
            tipUI.placeNearFrameInPanel(currentIconFrameAsync, panel);
        }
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
        private uiText     uisTxt[SELECT_UI_MAX_COUNT];   //下方的文字
        private uiImage    uiMain;                        //UI整体框架（背景）
        private uiBtn      uiMainButton;                  //UI整体框架按钮
        private uiText     uiTitle;                       //标题
        private static uiImage sharedPanelLayer = 0;
        private static thistype sharedPanelOwner[]; // 本地按接管回调区分独立面板，不占用实例内数组。
        private uiSliceButton uiBtnPanel;
        private uiSliceButton uiBtn1;
        private uiSliceButton uiBtn2;
        private uiSliceButton uiBtn3;
        private real actionWidth;
        private boolean panelOpen;
        private uiImage    uiCloseImage;                  //关闭图标
        private uiBtn      uiCloseButton;                 //关闭图标按钮
        private uiImage    uiPageUpImage;                 //上一页图标
        private uiImage    uiPageDownImage;               //下一页图标
        private uiBtn      uiPageUpButton;                //上一页按钮
        private uiBtn      uiPageDownButton;              //下一页按钮
        private uiButtonPressFx fxClose;
        private uiButtonPressFx fxPrev;
        private uiButtonPressFx fxNext;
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

        // 外部面板只借用固定命中帧，不跟随按压缩放。
        method getPanelButtonFrame() -> integer {
            if (!this.isExist() || !uiBtnPanel.isExist()) {return 0;}
            return uiBtnPanel.hit.ui;
        }

        // 面板开关完全本地，箭头始终反映本轮已经接管的状态。
        private method refreshPanelText() {
            if (uiBtnPanel != 0) {
                if (panelOpen) {uiBtnPanel.setText(sd.cardPanelText + ">>");}
                else {uiBtnPanel.setText(sd.cardPanelText + "<<");}
            }
        }

        // 同一面板在两个普通窗口之间转移时，只复位旧开关，不发关闭通知。
        private method setPanelOpen(boolean visible) {
            integer key = sd.claimCardPanel;
            thistype previous;
            if (key != 0) {
                previous = sharedPanelOwner[key];
                if (visible) {
                    if (previous != this && previous.isExist()) {
                        previous.panelOpen = false;
                        previous.refreshPanelText();
                    }
                    sharedPanelOwner[key] = this;
                } else if (previous == this) {sharedPanelOwner[key] = 0;}
            }
            panelOpen = visible;
            refreshPanelText();
        }

        // 0 是本地面板，1～3 只发送带创建期 token 的原有同步包。
        private method createAction(integer index, string label) -> uiSliceButton {
            uiSliceButton action = uiSliceButton.create(uiMain.ui, actionWidth, 52.0/1800.0, label);
            uiHashTable(action.hit.ui).eventdata.bind(this);
            uiHashTable(action.hit.ui).eventdata.bind2(index);
            action.hit.spClick(function(integer frame) {
                thistype this = uiHashTable(frame).eventdata.get();
                integer index = uiHashTable(frame).eventdata.get2();
                string opcode;
                if (!this.isExist() || !this.sd.isExist() || sessionToken != this.sd.getSessionToken()) {return;}
                if (index == 0 && this.sd.cardPanel != 0) {
                    setPanelOpen(!panelOpen);
                    music[MUSIC_INDEX_BTN_CLICK].play();
                    NotifySelectPanel(this.sd.cardPanel, frame, panelOpen);
                    return;
                }
                if (index == 1 && this.sd.trBtn1 != null) {opcode = "F";}
                else if (index == 2 && this.sd.trBtn2 != null) {opcode = "G";}
                else if (index == 3 && this.sd.trBtn3 != null) {opcode = "H";}
                else {return;}
                syncBus.DzSyncDataEx("Select", opcode + "," + I2S(this.sd) + "," + I2S(sessionToken));
                music[MUSIC_INDEX_BTN_CLICK].play();
            });
            return action;
        }

        // 按最长文案估算等宽按钮，单按钮沿用原宽度，整行不越过边框。
        private method createActions() {
            integer count = 0;
            integer length = 0;
            if (sd.cardPanel != 0) {count += 1; length = StringLength(sd.cardPanelText) + 2;}
            if (sd.trBtn1 != null) {count += 1; length = IMaxBJ(length, StringLength(sd.btn1Text));}
            if (sd.trBtn2 != null) {count += 1; length = IMaxBJ(length, StringLength(sd.btn2Text));}
            if (sd.trBtn3 != null) {count += 1; length = IMaxBJ(length, StringLength(sd.btn3Text));}
            if (count == 0) {return;}
            actionWidth = RMaxBJ(130.0/1800.0, RMinBJ(0.28, 0.026 + length * 0.004));
            actionWidth = RMinBJ(actionWidth, (SELECT_ACTION_WIDTH - (count - 1) * SELECT_ACTION_GAP) / count);
            if (sd.cardPanel != 0) {uiBtnPanel = createAction(0, sd.cardPanelText);}
            if (sd.trBtn1 != null) {uiBtn1 = createAction(1, sd.btn1Text);}
            if (sd.trBtn2 != null) {uiBtn2 = createAction(2, sd.btn2Text);}
            if (sd.trBtn3 != null) {uiBtn3 = createAction(3, sd.btn3Text);}
        }

        // 隐藏失效按钮，仅可见项推进下一项的横坐标。
        private method placeAction(uiSliceButton action, boolean visible, string label, real x) -> real {
            if (action == 0) {return x;}
            action.show(visible);
            if (!visible) {return x;}
            action.setText(label).hit.exRePoint(ANCHOR_BOTTOM, uiMain.ui, ANCHOR_BOTTOM, x, 12.0/1800.0);
            return x + actionWidth + SELECT_ACTION_GAP;
        }

        // 仅移动命中帧，三切片和外部面板保留原锚点。
        private method layoutActions() {
            integer count = 0;
            real step = actionWidth + SELECT_ACTION_GAP;
            real x;
            if (uiBtnPanel != 0) {count += 1;}
            if (uiBtn1 != 0 && sd.trBtn1 != null) {count += 1;}
            if (uiBtn2 != 0 && sd.trBtn2 != null) {count += 1;}
            if (uiBtn3 != 0 && sd.trBtn3 != null) {count += 1;}
            x = (1 - count) * step * 0.5;
            if (uiBtnPanel != 0) {
                refreshPanelText();
                uiBtnPanel.hit.exRePoint(ANCHOR_BOTTOM, uiMain.ui, ANCHOR_BOTTOM, x, 12.0/1800.0);
                x += step;
            }
            x = placeAction(uiBtn1, sd.trBtn1 != null, sd.btn1Text, x);
            x = placeAction(uiBtn2, sd.trBtn2 != null, sd.btn2Text, x);
            placeAction(uiBtn3, sd.trBtn3 != null, sd.btn3Text, x);
        }

        // 仅写标题，保留当前页码、悬停及按钮状态。
        method refreshTitle() {
            if (totalPage > 1) {
                uiTitle.setText(sd.title + "(第" + I2S(currentPage) + "/" + I2S(totalPage) + "页)");
            } else {
                uiTitle.setText(sd.title);
            }
        }

        //刷新UI内容（用于初始化和翻页）
        method refreshContent() {
            integer i; integer createCount; integer row; integer col; integer colsInRow; integer rowCount; integer pos;integer gifIndex;
            real startX; real startY; real offsetX; real offsetY;

            this.hideOwnedTooltips();
            createCount = pageItemCount();

            // 计算行数：每行最多6个
            rowCount = (createCount + 5) / 6;

            refreshTitle();

            if (totalPage > 1) {
                fxPrev.setEnabled(currentPage > 1);
                fxNext.setEnabled(currentPage < totalPage);
                if (currentPage > 1) {uiPageUpImage.setAlpha(255);} else {uiPageUpImage.setAlpha(120);}
                if (currentPage < totalPage) {uiPageDownImage.setAlpha(255);} else {uiPageDownImage.setAlpha(120);}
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
                    icon[i].exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_CENTER, offsetX, offsetY);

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
                    uiHashTable(icon[i].getClickBtn().ui).eventdata.bind2(pos);

                    // 更新文字
                    if (sd.trRefName != null && uisTxt[i] != 0) {
                        currentSDAsync = sd;
                        currentPosAsync = pos;
                        TriggerEvaluate(sd.trRefName);
                        uisTxt[i].setText(currentContent)
                            .show(true);
                    }

                    // 显示图标
                    icon[i].show(true);
                } else {
                    // 隐藏多余的图标
                    icon[i].show(false);
                    // 同时取消可能残留的流光动画
                    icon[i].unGrow();
                    if (uisTxt[i] != 0) {
                        uisTxt[i].show(false);
                    }
                }
            }

            layoutActions();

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
            if (index >= 1 && index <= SELECT_UI_MAX_COUNT && icon[index] != 0) { return icon[index].getClickBtn().ui; }
            if (index == 0 && uiCloseButton != 0) { return uiCloseButton.ui; }
            if (index == -1 && uiPageUpButton != 0) { return uiPageUpButton.ui; }
            if (index == -2 && uiPageDownButton != 0) { return uiPageDownButton.ui; }
            if (index == -3 && uiBtn1 != 0) { return uiBtn1.hit.ui; }
            if (index == -4) {return uiMainButton.ui;}
            if (index == -5 && uiBtn2 != 0) {return uiBtn2.hit.ui;}
            if (index == -6 && uiBtn3 != 0) {return uiBtn3.hit.ui;}
            return 0;
        }
        // 验收直接读取三切按钮的真实文字帧。
        method testTitleText() -> string {return DzFrameGetText(uiTitle.ui);}
        method testPanelText() -> string {
            if (uiBtnPanel == 0) {return "";}
            return uiBtnPanel.getText();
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
            integer parent = DzGetGameUI();
            thistype this = 0;
            if (!sd.isExist()) {
                DisplayImportantTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "selector.create: selectData not exist");
                return 0;
            }
            if (GetLocalPlayer() != p || sd.owner != p) {return 0;}
            if (sd.isWaitingInCardQueue()) {return 0;}

            if (sd.uiSelector.isExist() || sd.uiCards.isExist() || sd.localViewFrame != 0) {
                DisplayImportantTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "selector.create: selector already exist");
                return 0;
            }
            if (sd.claimCardPanel != 0) {
                // 共享底层先于独立面板创建，换轮时只重建其子树。
                if (sharedPanelLayer == 0) {
                    sharedPanelLayer = uiImage.create(parent);
                    if (sharedPanelLayer.ui == 0) {
                        if (sharedPanelLayer.isExist()) {sharedPanelLayer.destroy();}
                        sharedPanelLayer = 0;
                        syncBus.DzSyncDataEx("Select","Z,"+I2S(sd)+","+I2S(sd.getSessionToken()));
                        return 0;
                    }
                    sharedPanelLayer.setTexture(UI_STRING_PATH_BLANK).setSize(0.001, 0.001).setAbsPoint(ANCHOR_CENTER, 0.4, 0.3);
                    DzFrameSetPriority(sharedPanelLayer.ui, 0);
                }
                parent = sharedPanelLayer.ui;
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
            panelOpen = false;

            totalPage = IMaxBJ(1, (sd.count + SELECT_UI_MAX_COUNT - 1) / SELECT_UI_MAX_COUNT);
            currentPage = 1;
            this.sd = sd; //绑定数据
            this.sessionToken = sd.getSessionToken();

            uiMain = uiImage.create(parent)
                .setTexture("ui\\xlimon_selector\\panel.blp")
                .exReSize(0.3196,0.19);
            uiMainButton = uiBtn.createBlank(uiMain.ui)
                .setAllPoint(uiMain.ui)
                .enableDrag(uiMain.ui,0.15, 0.65, 0.25, 0.5)
                .setDragPosition(0.4,0.25)
                .onMouseWheel(function selector.onMouseWheelFrame);
            DzFrameSetPriority(uiMainButton.ui, 0);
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
                    .enablePressFx()
                    .show(false);  // 初始隐藏,由refreshContent控制

                // 注册事件
                icon[i].getClickBtn()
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
                DzFrameSetPriority(icon[i].mainImage.ui, 1);
                uiHashTable(icon[i].getClickBtn().ui).eventdata.bind(this);

                if (sd.trRefName != null) {
                    uisTxt[i] = uiText.create(uiMain.ui)
                            .setAlign(4)
                        .setPoint(ANCHOR_TOP, icon[i].getClickBtn().ui, ANCHOR_BOTTOM, 0, -0.002)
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
                DzFrameSetIgnoreTrackEvents(uiCloseImage.ui, true);
                DzFrameSetPriority(uiCloseImage.ui, 1);
                DzFrameSetPriority(uiCloseButton.ui, 2);
                uiHashTable(uiCloseButton.ui).eventdata.bind(this);
                fxClose = uiButtonPressFx.bind(uiCloseButton.ui, uiCloseImage.ui, 1.0, "ui\\xlimon_selector\\close", false);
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
                        if (currentPage <= 1) {return;}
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
                DzFrameSetIgnoreTrackEvents(uiPageUpImage.ui, true);
                DzFrameSetPriority(uiPageUpImage.ui, 1);
                DzFrameSetPriority(uiPageUpButton.ui, 2);
                uiHashTable(uiPageUpButton.ui).eventdata.bind(this);
                fxPrev = uiButtonPressFx.bind(uiPageUpButton.ui, uiPageUpImage.ui, 1.0, "ui\\xlimon_selector\\prev", true);

                uiPageDownImage = uiImage.create(uiMain.ui)
                    .exReSize(0.023,0.029)
                    .setTexture("ui\\xlimon_selector\\next-idle.blp")
                    .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_RIGHT, -0.0148, 0);
                uiPageDownButton = uiBtn.create(uiMain.ui)
                    .exReSize(0.023,0.029)
                    .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_RIGHT, -0.0148, 0)
                    .spEnter(function(integer frame) {
                        thistype this = uiHashTable(frame).eventdata.get();
                        if (currentPage >= totalPage) {return;}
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
                DzFrameSetIgnoreTrackEvents(uiPageDownImage.ui, true);
                DzFrameSetPriority(uiPageDownImage.ui, 1);
                DzFrameSetPriority(uiPageDownButton.ui, 2);
                uiHashTable(uiPageDownButton.ui).eventdata.bind(this);
                fxNext = uiButtonPressFx.bind(uiPageDownButton.ui, uiPageDownImage.ui, 1.0, "ui\\xlimon_selector\\next", true);
            }

            createActions();
            refreshContent();
            if (sd.claimCardPanel != 0) {
                // 仅共享面板的窗口为左侧附属面板留出拖动空间，兼容 4:3 和宽屏。
                uiMainButton.setDragBounds(0.35, 0.65, 0.25, 0.45);
                setPanelOpen(ClaimSelectPanel(sd.claimCardPanel, getPanelButtonFrame()));
            }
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
            if (panelOpen && sd != 0 && sd.cardPanel != 0) {
                NotifySelectPanel(sd.cardPanel, getPanelButtonFrame(), false);
            }
            if (panelOpen && sd != 0) {setPanelOpen(false);}
            sessionToken = 0;
            if (fxClose != 0) {fxClose.destroy(); fxClose = 0;}
            if (fxPrev != 0) {fxPrev.destroy(); fxPrev = 0;}
            if (fxNext != 0) {fxNext.destroy(); fxNext = 0;}
            // 销毁icon数组及下方文字
            for (1 <= j <= SELECT_UI_MAX_COUNT) {
                if (icon[j] != 0) {
                    icon[j].destroy();
                    icon[j] = 0;
                }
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
            if (uiBtnPanel != 0) {uiBtnPanel.destroy(); uiBtnPanel = 0;}
            if (uiBtn1 != 0) {uiBtn1.destroy(); uiBtn1 = 0;}
            if (uiBtn2 != 0) {uiBtn2.destroy(); uiBtn2 = 0;}
            if (uiBtn3 != 0) {uiBtn3.destroy(); uiBtn3 = 0;}
            actionWidth = 0;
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
        string  btn2Text;   //按钮2文字
        string  btn3Text;   //按钮3文字
        boolean cardCanFold;
        string cardCloseText;
        string cardPanelText; // Selector / CardSelector 的面板按钮标题。
        cardPanelEvent cardPanel; // Selector / CardSelector 同步配置，仅在本地回调中控制显隐。
        cardPanelClaim claimCardPanel; // Selector / CardSelector 创建成功后在 owner 本地接管一次。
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
        trigger trBtn2;     //按钮2，同步注册/回调
        trigger trBtn3;     //按钮3，同步注册/回调
        trigger trFail;     //UI创建失败的回调触发器
        player  owner;      //拥有者
        selector uiSelector;  //绑定的选择UI
        cardSelector uiCards; // 本地卡牌展示，不能据此决定同步业务分支
        // 按需导入的视图只借用本地帧和回调，不引入具体控件依赖。
        integer localViewFrame;         // 本地视图根帧，0 表示未绑定
        private uiEvent releaseView;    // 按根帧释放视图
        private uiEvent refreshView;    // 刷新视图内容与布局
        private uiEvent localTitleView; // 仅刷新标题栏
        integer localPanelBtnFrame;     // 附属面板按钮的固定命中帧
        boolean localPreferSideTip;     // 网格提示在悬停按钮左侧或右侧垂直居中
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
            clearLocalView();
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
            return queuedCard || uiCards.isExist() || uiSelector.isExist() || localViewFrame != 0;
        }

        // 视图借出根帧和回调，按钮锚点由视图布局时更新。
        method bindLocalView(integer frame, uiEvent release, uiEvent refresh, uiEvent titleView, boolean preferSideTip) {
            localViewFrame = frame;
            releaseView = release;
            refreshView = refresh;
            localTitleView = titleView;
            localPanelBtnFrame = 0;
            localPreferSideTip = preferSideTip;
        }

        // 初始化或视图销毁时解除绑定，不调用释放回调。
        method clearLocalView() {bindLocalView(0, 0, 0, 0, false);}

        // 全端可调用，只有 owner 重绘当前视图。
        method refreshLocalView() {
            if (!this.isExist() || GetLocalPlayer() != owner) {return;}
            if (uiSelector.isExist()) {uiSelector.refreshContent();}
            if (refreshView != 0 && localViewFrame != 0) {refreshView.evaluate(localViewFrame);}
            if (uiCards.isExist()) {refreshCards();}
        }

        // 倒计时不能触发内容重排、补发离开或打断滚动。
        method refreshLocalTitle() {
            if (!this.isExist() || GetLocalPlayer() != owner) {return;}
            if (uiSelector.isExist()) {uiSelector.refreshTitle();}
            if (localTitleView != 0 && localViewFrame != 0) {localTitleView.evaluate(localViewFrame);}
        }

        // 数据标题在全端写入，只有展示分发是本地的。
        method setTitle(string newTitle) {
            if (!this.isExist()) {return;}
            title = newTitle;
            refreshLocalTitle();
        }

        // 只借用本地命中帧或根帧，不得作为同步分支依据。
        method getLocalViewFrame() -> integer {
            if (!this.isExist() || GetLocalPlayer() != owner) {return 0;}
            if (uiSelector.isExist()) {return uiSelector.getMainFrame();}
            return localViewFrame;
        }

        // 借用当前视图的附属面板按钮命中帧，无按钮时返回 0。
        method getLocalPanelButtonFrame() -> integer {
            if (!this.isExist() || GetLocalPlayer() != owner || cardPanel == 0) {return 0;}
            if (uiCards.isExist()) {return uiCards.getPanelButtonFrame();}
            if (uiSelector.isExist()) {return uiSelector.getPanelButtonFrame();}
            return localPanelBtnFrame;
        }

        // 仅计算当前可见项。嵌套的展示回调结束时还原外层参数与返回槽。
        method renderItemAsync(integer pos, icon art, uiText label) {
            selectData previous = currentSDAsync;
            integer oldPos = currentPosAsync;
            integer oldFrame = currentIconFrameAsync;
            string content = currentContent;
            boolean shadow = currentShadow;
            integer gif;
            currentSDAsync = this; currentPosAsync = pos; currentIconFrameAsync = 0;
            currentContent = "";
            if (trRefIcon != null) {TriggerEvaluate(trRefIcon);}
            art.setTexture(currentContent);
            currentContent = "";
            if (trRefName != null) {TriggerEvaluate(trRefName);}
            label.setText(currentContent);
            currentShadow = false;
            if (trRefShadow != null) {TriggerEvaluate(trRefShadow);}
            art.setShadow(currentShadow);
            art.unGrow();
            if (trRefGrow != null) {
                currentContent = "";
                TriggerEvaluate(trRefGrow);
                gif = S2I(currentContent);
                if (gif > 0) {art.grow(growdata[gif]);}
            }
            currentSDAsync = previous; currentPosAsync = oldPos; currentIconFrameAsync = oldFrame;
            currentContent = content; currentShadow = shadow;
        }

        // 图标帧只在这次本地 enter/leave 回调内有效。
        method notifyHoverAsync(integer pos, integer frame, boolean entering) {
            selectData previous = currentSDAsync;
            integer oldPos = currentPosAsync;
            integer oldFrame = currentIconFrameAsync;
            currentSDAsync = this; currentPosAsync = pos; currentIconFrameAsync = frame;
            if (entering) {
                if (trEnter != null) {TriggerEvaluate(trEnter);}
            } else if (trLeave != null) {TriggerEvaluate(trLeave);}
            currentSDAsync = previous; currentPosAsync = oldPos; currentIconFrameAsync = oldFrame;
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
            refreshLocalView();
        }

        // 按钮2必须全端同步注册，回调经 Select 延迟收包执行。
        method registerBtn2(code callback) {
            if (!this.isExist()) {return;}
            if (trBtn2 != null) {DestroyTrigger(trBtn2);}
            trBtn2 = CreateTrigger();
            TriggerAddCondition(trBtn2, Condition(callback));
        }
        // 按钮3同样由两种选择器共用。
        method registerBtn3(code callback) {
            if (!this.isExist()) {return;}
            if (trBtn3 != null) {DestroyTrigger(trBtn3);}
            trBtn3 = CreateTrigger();
            TriggerAddCondition(trBtn3, Condition(callback));
        }
        // 全端删除按钮回调，在 owner 本地重排。
        method destroyBtn2() {
            if (!this.isExist()) {return;}
            if (trBtn2 != null) {DestroyTrigger(trBtn2); trBtn2 = null;}
            refreshLocalView();
        }
        // 全端删除按钮3回调，在 owner 本地重排。
        method destroyBtn3() {
            if (!this.isExist()) {return;}
            if (trBtn3 != null) {DestroyTrigger(trBtn3); trBtn3 = null;}
            refreshLocalView();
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
            if (GetLocalPlayer() == owner && releaseView != 0) {releaseView.evaluate(localViewFrame);}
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
                                    if (sd.releaseView != 0) {sd.releaseView.evaluate(sd.localViewFrame);}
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

#undef SELECT_UI_MAX_COUNT
#undef SIZE_ICON_SELECT
#undef SIZE_ICON_GAP_X
#undef SIZE_ICON_GAP_Y
#undef SELECT_ACTION_GAP
#undef SELECT_ACTION_WIDTH
#undef SELECTDATA_FORCE_MAX
#undef SELECTOR_FORCE_CLEAN_MAX

//! endzinc

#endif
