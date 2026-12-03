#ifndef HeroSelectorIncluded
#define HeroSelectorIncluded

#include "Crainax/config/SharedMethod.h"       // 结构体共用方法、I3 等工具
#include "Crainax/ui/constants/UIConstants.j"  // UI 常量
#include "Crainax/ui/constants/GrowConstants.j"  // UI 常量
#include "Crainax/data/audio/MusicConstant.j"  // 音效常量

//! zinc

/**
* HeroSelector - 英雄选择UI系统
*
* ## 使用方法
* 1. 先通过 heroData 填充英雄数据
* 2. 调用 heroSelectorUI.show(player) 显示UI
* 3. 监听 syncBus 的 "HSelect" 频道处理选择事件
*
* ## 同步安全
* - UI显示/隐藏：异步安全（仅本地操作）
* - 点击事件：通过 syncBus 同步
* - ⚠️ trHeroCondition 等触发器在异步环境执行
*
* ## 内存管理
* - 每次 show() 创建所有UI组件
* - hide() 销毁所有组件，可反复调用 show/hide
*/

#define HEROSEL_MAIN_WIDTH      0.72
#define HEROSEL_MAIN_HEIGHT     0.3812
#define HEROSEL_MAIN_CENTER_X   0.4
#define HEROSEL_MAIN_CENTER_Y   0.35
#define HEROSEL_TALENT_TOAST_TEXT "鼠标移至此处可以预览具体效果~"

// 大图总宽高（4 张 512x512 图片拼成 2416x1220，保持比例，宽固定 0.75）
#define HEROSEL_BG_FULL_WIDTH     0.7941
#define HEROSEL_BG_FULL_HEIGHT    (HEROSEL_BG_FULL_WIDTH * 828.0 / 1528.0)

// 左侧网格
#define HEROSEL_GRID_COLS 7
#define HEROSEL_GRID_ROWS 4
#define HEROSEL_CELL_SIZE 0.0560
#define HEROSEL_ICON_BORDER_SIZE (HEROSEL_CELL_SIZE + 0.006)
#define HEROSEL_CELL_GAP_X 0.011
#define HEROSEL_CELL_GAP_Y 0.018
#define HEROSEL_GRID_OFFSET_X 0.020
#define HEROSEL_GRID_OFFSET_Y -0.045
#define HEROSEL_TEXT_GAP_Y 0.006
#define HEROSEL_TEXT_BG_HEIGHT 0.014
#define HEROSEL_NEW_PLAYER_BADGE_WIDTH HEROSEL_ICON_BORDER_SIZE
#define HEROSEL_NEW_PLAYER_BADGE_HEIGHT (HEROSEL_NEW_PLAYER_BADGE_WIDTH * 128.0 / 256.0)

// 滑块
#define HEROSEL_SLIDER_WIDTH      0.0074*2
#define HEROSEL_SLIDER_HEIGHT     0.29
#define HEROSEL_SLIDER_GAP_X      0.008
#define HEROSEL_SLIDER_BTN_SCALE  1.0

// 标题
#define HEROSEL_TITLE_HEIGHT      0.052
#define HEROSEL_TITLE_OFFSET_Y    0.012

// 底部按钮
#define HEROSEL_BOTTOM_BTN_WIDTH   0.1
#define HEROSEL_BOTTOM_BTN_HEIGHT  0.038
#define HEROSEL_BOTTOM_BTN_GAP_X   0.065
#define HEROSEL_BOTTOM_TEXT_GAP_Y  0.005  // 底部按钮上方文本与按钮的Y轴距离
#define HEROSEL_GROW_BTN_SIZE      0.075 // 底部按钮流光方形边长（方便修改）

// 右侧占位区域
#define HEROSEL_CONTENT_MARGIN_X 0.008
#define HEROSEL_CONTENT_MARGIN_Y 0.008

// 左下角BP图标和文字
#define HEROSEL_BP_ICON_SIZE 0.016
#define HEROSEL_BP_TEXT_GAP_X 0.005
#define HEROSEL_BP_OFFSET_X 0.005
#define HEROSEL_BP_OFFSET_Y 0.005

// 右侧区域
#define HEROSEL_RIGHT_ICON_SIZE 0.03  // 右侧图标大小（复用左侧）
#define HEROSEL_RIGHT_ICON_GAP_X 0.005  // 右侧图标水平间距
#define HEROSEL_RIGHT_ICON_GAP_Y 0.005  // 右侧图标垂直间距
#define HEROSEL_RIGHT_TEXT_GAP_Y 0.025  // 标题文字与图标网格的垂直间距
#define HEROSEL_RIGHT_SECTION_GAP_Y 0.010  // 各个区块之间的垂直间距
#define HEROSEL_RIGHT_START_OFFSET_Y 0.030  // 右侧内容起始Y偏移（相对于左侧网格）
#define HEROSEL_TALENT_COUNT 5  // 天赋技能图标数量
#define HEROSEL_SKILL_COUNT 5  // 推荐技能图标数量
#define HEROSEL_EQUIP_COUNT 10  // 推荐装备图标数量
#define HEROSEL_EQUIP_COLS 5  // 推荐装备每行图标数

// 右侧进度条（装备区块下方）
#define HEROSEL_PROGRESS_BAR_WIDTH 0.16
#define HEROSEL_PROGRESS_BAR_HEIGHT 0.010
#define HEROSEL_PROGRESS_VALUE_SHADE_ALPHA 72
#define HEROSEL_PROGRESS_BAR_TEXT_GAP_Y 0.004
#define HEROSEL_PROGRESS_TEXT_BAR_GAP_Y 0.015

//# dependency:resource/ui/image/black.blp
//# dependency:resource/ui/image/select_close.blp
//# dependency:resource/ui/image/button_choose_hero.blp
//# dependency:resource/ui/image/vertical_divider.blp
//# dependency:resource/ui/image/select_flash.blp
//# dependency:resource/ui/image/heroui_bg1.blp
//# dependency:resource/ui/image/heroui_bg2.blp
//# dependency:resource/ui/image/heroui_bg3.blp
//# dependency:resource/ui/image/heroui_bg4.blp
//# dependency:resource/ui/image/hero_border.blp
//# dependency:resource/ui/image/title_hero_ui.blp
//# dependency:resource/ui/image/new_player_recommended.blp

library HeroSelector requires TooltipHub,UISlider,UIImage,UIButton,UIText,UIHashTable,Icon,UIImageBar,BaseAnim,GrowData,ToastHint,UIExtendDrag,UIUtils {

    //==========================================================================
    // 英雄数据（集中放置）
    //==========================================================================
    // 结构体数组：不需要 allocate/register，不涉及销毁
    // 使用方式：heroData[1].name / heroData[1].icon / heroData[1].text2
    public struct heroData []{
        public string  name;
        public string  icon;
        public string  text2;
        public boolean selectPayloadOverride;
        public integer selectPayload;
        public boolean newPlayerRecommended;
        public static integer size = 0;
        public static boolean newPlayerMode = false;
        public static boolean newPlayerConfirming[MAX_PLAYER_COUNT];

        // ⚠️ 警告：该触发器在异步环境中执行（本地 UI 回调），禁止修改任何同步状态（单位/计时器/全局游戏数据等）！
        // 只允许读取本地状态或写入本 struct 的回调参数。
        public static trigger trHeroCondition = null; //位置的解锁条件 [ASYNC-SAFE]

        public integer talentCount;   //天赋数量
        public static string  talentIcon  [500][5];  //天赋的图标
        public static integer talentValue [500][5];  //天赋的值

        public integer skillCount;     //建议的技能Count
        public static string  skillIcon  [500][5];  //建议的技能
        public static integer skillValue [500][5];  //建议的技能的值

        public integer equitCount; //装备Count
        public static string  equitIcon  [500][10]; //装备的图标
        public static integer equitValue [500][10]; //装备的值

        public static integer progressHero [MAX_PLAYER_COUNT][500];     // 当前英雄的本级亲密度进度
        public static integer progressHeroMax [MAX_PLAYER_COUNT][500];  // 当前英雄的本级亲密度上限（0 也显示）
        public static string  progressHeroText [MAX_PLAYER_COUNT][500]; // 条下亲密等级文本
        public static integer progressHeroColor[MAX_PLAYER_COUNT][500]; // 玩家颜色索引，默认红色
        public static string progressHeroValueSuffix[MAX_PLAYER_COUNT][500]; // 非满级进度后缀
        public static boolean progressHeroMaxed [MAX_PLAYER_COUNT][500]; // 满级时条内显示 MAX
        public static boolean progressHeroHidden [MAX_PLAYER_COUNT][500]; // 仅隐藏上方单英雄进度（如随机英雄格）
        public static integer progressAll [];     // 全英雄亲密等级总和
        public static integer progressAllMax [];  // 全英雄可达到的亲密等级最大和
        public static string  progressAllText []; // 已格式化的全英雄亲密等级文本
        public static integer dailyIntimacyLeft []; // 总获取 Key 的当日剩余亲密度

        // ⚠️ 警告：该触发器在异步环境中执行（本地 UI 回调），禁止修改任何同步状态！
        public static trigger trRightEnter = null;   //介绍鼠标进入触发事件(异步) [ASYNC-SAFE]
        // ⚠️ 警告：该触发器在异步环境中执行（本地 UI 回调），禁止修改任何同步状态！
        public static trigger trRightLeave = null;   //介绍鼠标离开触发事件(异步) [ASYNC-SAFE]
        // 本地回调期间借用，回调结束即归零，不保存或销毁该帧。
        public static integer argsFrame = 0;
        public static integer argsHeroIndex = 0; //英雄索引(回调参数)
        public static integer argsEventType = 0; //事件类型(回调参数) 1:天赋技能 2:赠礼 3:建议的技能 4:装备
        public static integer argsEventIndex = 0; //事件类型(回调参数)  1-10事件的位置

        public static trigger trHeroBtn1String    = null;  //根据位置返回字符串的触发器
        public static trigger trHeroUnlockBtnString = null; //未解锁按钮文本触发器（可选）
        public static trigger trBpEnter           = null;  //左下角BP鼠标进入触发事件
        public static trigger trBpLeave           = null;  //左下角BP鼠标离开触发事件
        public static trigger trBottomTextControl = null;  //底部文本显示控制触发器（return true显示，false隐藏）

    }

    //==========================================================================
    // 传参
    //==========================================================================
    // 回调参数传递（避免哈希表冲突）
    private integer currentPosAsync = 0;        //异步调用时的位置参数
    private string currentBtn1StringResult = ""; //字符串回调的返回值

    //获取异步调用时的位置参数
    public function GetHeroConditionPosAsync () -> integer {
        return currentPosAsync;
    }

    //写入字符串返回值（用于字符串回调）
    public function CallbackHeroBtn1String (string s) {
        currentBtn1StringResult = s;
    }

    //==========================================================================
    // UI 单例控制器
    //==========================================================================
    public struct heroSelectorUI [] {
        private static uiImage uiMain = 0;
        private static uiBtn   uiMainButton = 0;

        private static uiImage bgImage1 = 0; // 右下
        private static uiImage bgImage2 = 0; // 左下
        private static uiImage bgImage3 = 0; // 右上
        private static uiImage bgImage4 = 0; // 左上

        private static icon   slotIcon[HEROSEL_GRID_ROWS][HEROSEL_GRID_COLS];
        private static uiImage slotIconBorder[HEROSEL_GRID_ROWS][HEROSEL_GRID_COLS];
        private static uiImage slotTxt1Bg[HEROSEL_GRID_ROWS][HEROSEL_GRID_COLS];
        private static uiText slotTxt1[HEROSEL_GRID_ROWS][HEROSEL_GRID_COLS];
        private static uiText slotTxt2[HEROSEL_GRID_ROWS][HEROSEL_GRID_COLS];
        private static uiImage slotNewPlayerBadge[HEROSEL_GRID_ROWS][HEROSEL_GRID_COLS];

        private static uiSlider leftSlider = 0;

        private static uiImage uiTitleText = 0;
        private static uiText uiBottomText = 0;  // 底部按钮上方的文本
        private static uiImage uiBtn1Image = 0;
        private static uiText uiBtn1Text = 0;
        private static uiBtn uiBtn1Button = 0;
        private static uiImage uiBtn2Image = 0;
        private static uiText uiBtn2Text = 0;
        private static uiBtn uiBtn2Button = 0;

        // 底部按钮流光（内部状态机：0=关闭，1=btn1，2=btn2）
        private static uiImage growBtnImage = 0;
        private static baseanim growBtnAnim = 0;
        private static integer growBtnPos = 0;  // 0=off, 1=uiBtn1Image, 2=uiBtn2Image

        private static uiImage uiDivider = 0;
        private static uiImage uiRightArea = 0;

        // 左下角BP图标和文字
        private static uiImage uiBpIcon = 0;
        public static uiText uiBpText = 0;
        private static uiBtn uiBpButton = 0;

        // 右侧内容
        private static uiText rightTalentText = 0;  // "天赋技能" 文字
        private static icon rightTalentIcon[HEROSEL_TALENT_COUNT];  // 天赋技能图标数组
        private static uiText rightTalentEmptyText = 0;  // 天赋技能区块 "暂无"
        private static real rightTalentGridY = 0;
        private static uiText rightSkillText = 0;  // "推荐技能" 文字
        private static icon rightSkillIcon[HEROSEL_SKILL_COUNT];  // 推荐技能图标数组
        private static uiText rightSkillEmptyText = 0;  // 推荐技能区块 "暂无"
        private static real rightSkillGridY = 0;
        private static uiText rightEquipText = 0;  // "推荐装备" 文字
        private static icon rightEquipIcon[HEROSEL_EQUIP_COUNT];  // 推荐装备图标数组
        private static uiText rightEquipEmptyText = 0;  // 推荐装备区块 "暂无"
        private static real rightEquipGridY = 0;

        // 装备区块下方进度条与文字
        private static uiImageBar rightProgBar1 = 0;
        private static uiImage rightProgShade1 = 0;
        private static uiText rightProgValueText1 = 0;
        private static uiText rightProgText1 = 0;
        private static uiImageBar rightProgBar2 = 0;
        private static uiImage rightProgShade2 = 0;
        private static uiText rightProgValueText2 = 0;
        private static uiText rightProgText2 = 0;
        private static uiText rightDailyIntimacyText = 0;

        private static boolean isOpen = false;
        private static player owner = null;
        private static integer currentPage = 1;
        private static integer totalPage = 1;
        private static integer selectedPos = 0; // 当前选中的位置

        //======================================================================
        // 右侧布局缓存（减少 refreshRightContent 的重复计算）
        //======================================================================
        private static boolean rightLayoutCacheInited = false;
        // 1..5 的居中 offsetX：offsetX_1_5[count][i]，count=0..5，i=1..5
        private static real rightOffsetX_1_5[6][6];
        // 装备（1..10）相对坐标缓存：equipOffsetX[count][i] / equipOffsetY[count][i]
        // offsetY 为相对 rightEquipGridY 的偏移（第1行=0，第2行为负）
        private static real rightEquipOffsetX[11][11];
        private static real rightEquipOffsetY[11][11];

        private static method initRightLayoutCache() {
            integer count; integer i;
            integer totalRows; integer r; integer c; integer rowIconCount;
            real centerCol; real stepX; real stepY;
            if (rightLayoutCacheInited) { return; }
            rightLayoutCacheInited = true;

            stepX = HEROSEL_RIGHT_ICON_SIZE + HEROSEL_RIGHT_ICON_GAP_X;
            stepY = HEROSEL_RIGHT_ICON_SIZE + HEROSEL_RIGHT_ICON_GAP_Y;

            // 1..5：按 count 居中
            for (count = 0; count <= 5; count += 1) {
                centerCol = (count + 1) / 2.0;
                for (i = 1; i <= 5; i += 1) {
                    if (i <= count) {
                        rightOffsetX_1_5[count][i] = (i - centerCol) * stepX;
                    } else {
                        rightOffsetX_1_5[count][i] = 0.0;
                    }
                }
            }

            // 1..10（2 行 5 列）：最后一行不足时居中
            for (count = 0; count <= 10; count += 1) {
                totalRows = (count + HEROSEL_EQUIP_COLS - 1) / HEROSEL_EQUIP_COLS;
                for (i = 1; i <= 10; i += 1) {
                    if (i <= count && count > 0) {
                        r = (i - 1) / HEROSEL_EQUIP_COLS + 1;
                        c = ModuloInteger(i - 1, HEROSEL_EQUIP_COLS) + 1;
                        if (r == totalRows) {
                            rowIconCount = count - (r - 1) * HEROSEL_EQUIP_COLS;
                        } else {
                            rowIconCount = HEROSEL_EQUIP_COLS;
                        }
                        centerCol = (rowIconCount + 1) / 2.0;
                        rightEquipOffsetX[count][i] = (c - centerCol) * stepX;
                        rightEquipOffsetY[count][i] = -(r - 1) * stepY;
                    } else {
                        rightEquipOffsetX[count][i] = 0.0;
                        rightEquipOffsetY[count][i] = 0.0;
                    }
                }
            }
        }

        private static method refreshLeftGrid() {
            integer r; integer c; integer idx;
            integer pos; heroData hd;
            integer globalRowIndex; integer totalRows; integer rowIconCount;
            real baseOffsetX; real offsetX; real offsetY;
            boolean unlocked = true;

            // 计算总行数
            totalRows = (heroData.size + HEROSEL_GRID_COLS - 1) / HEROSEL_GRID_COLS;

            idx = 0;
            for (1 <= r <= HEROSEL_GRID_ROWS) {
                // 计算当前显示行对应的全局行号（从1开始）
                globalRowIndex = currentPage + r - 1;

                // 计算当前行有多少个图标（基于全局行号）
                if (globalRowIndex <= totalRows) {
                    // 如果是最后一行，计算实际icon数量
                    if (globalRowIndex == totalRows) {
                        rowIconCount = heroData.size - (globalRowIndex - 1) * HEROSEL_GRID_COLS;
                    } else {
                        rowIconCount = HEROSEL_GRID_COLS;
                    }
                } else {
                    rowIconCount = 0;
                }

                // 计算当前行的起始X偏移（使该行居中）
                if (rowIconCount > 0 && rowIconCount < HEROSEL_GRID_COLS) {
                    // 最后一行不满时居中
                    baseOffsetX = HEROSEL_GRID_OFFSET_X + ((HEROSEL_GRID_COLS - rowIconCount) * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_X)) / 2.0;
                } else {
                    baseOffsetX = HEROSEL_GRID_OFFSET_X;
                }

                for (1 <= c <= HEROSEL_GRID_COLS) {
                    idx += 1;
                    pos = (currentPage - 1) * HEROSEL_GRID_COLS + idx;

                    offsetX = baseOffsetX + (c - 1) * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_X);
                    offsetY = HEROSEL_GRID_OFFSET_Y - (r - 1) * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_Y);

                    if (pos <= heroData.size && c <= rowIconCount) {
                        hd = heroData[pos];
                        if (hd != 0 && slotIcon[r][c] != 0) {
                            slotIcon[r][c].setTexture(S3(hd.icon != null, hd.icon, UI_STRING_PATH_BLANK));
                            slotIcon[r][c].exRePoint(ANCHOR_TOPLEFT, uiMain.ui, ANCHOR_TOPLEFT, offsetX, offsetY);
                            slotIcon[r][c].show(true);

                            // 显示并定位边框
                            if (slotIconBorder[r][c] != 0) {
                                slotIconBorder[r][c].exRePoint(ANCHOR_CENTER, slotIcon[r][c].mainImage.ui, ANCHOR_CENTER, 0, 0);
                                slotIconBorder[r][c].show(true);
                            }
                            uiHashTable(slotIcon[r][c].getClickBtn().ui).eventdata.bind(pos);

                            // 选中高亮：如果当前位置是选中的位置，则高亮
                            if (selectedPos == pos) {
                                slotIcon[r][c].grow(growdata[ICONGROW_15]);
                            } else {
                                slotIcon[r][c].unGrow();
                            }

                            // 判断位置解锁条件，动态调整 slotTxt1Bg 的位置和 slotTxt1 的文本
                            if (heroData.trHeroCondition != null) {
                                currentPosAsync = pos;
                                unlocked = TriggerEvaluate(heroData.trHeroCondition);
                                if (slotTxt1Bg[r][c] != 0) {
                                    if (!unlocked) {
                                        // 未解锁：背景覆盖整个 icon（TOP 对齐 icon 的 TOP）
                                        slotTxt1Bg[r][c].setPoint(ANCHOR_TOP, slotIcon[r][c].mainImage.ui, ANCHOR_TOP, 0, 0);
                                    } else {
                                        // 已解锁：背景只在底部显示（TOP 在 icon 底部上方）
                                        slotTxt1Bg[r][c].setPoint(ANCHOR_TOP, slotIcon[r][c].mainImage.ui, ANCHOR_BOTTOM, 0, HEROSEL_TEXT_BG_HEIGHT);
                                    }
                                }
                            }
                            // slotTxt1Bg 始终显示，通过位置变化实现遮挡效果
                            if (slotTxt1Bg[r][c] != 0) {
                                slotTxt1Bg[r][c].show(true);
                            }
                            if (slotTxt1[r][c] != 0) {
                                if (unlocked) {
                                    // 已解锁：显示英雄名称
                                    slotTxt1[r][c].setText(S3(hd.name != null, hd.name, ""));
                                } else {
                                    // 未解锁：显示红色两行文本
                                    slotTxt1[r][c].setText("|cffff0000未解锁|r\n|cffff0000" + S3(hd.name != null, hd.name, "") + "|r");
                                }
                                slotTxt1[r][c].show(true); // 文字始终显示
                            }
                            if (slotTxt2[r][c] != 0) {
                                slotTxt2[r][c].setText(S3(hd.text2 != null, hd.text2, "文本2"));
                                slotTxt2[r][c].show(true);
                            }
                            if (slotNewPlayerBadge[r][c] != 0) {
                                slotNewPlayerBadge[r][c].show(heroData.newPlayerMode && hd.newPlayerRecommended);
                            }
                        }
                    } else {
                        if (slotIcon[r][c] != 0) { slotIcon[r][c].show(false); }
                        if (slotIconBorder[r][c] != 0) { slotIconBorder[r][c].show(false); }
                        if (slotTxt1Bg[r][c] != 0) { slotTxt1Bg[r][c].show(false); }
                        if (slotTxt1[r][c] != 0) { slotTxt1[r][c].show(false); }
                        if (slotTxt2[r][c] != 0) { slotTxt2[r][c].show(false); }
                        if (slotNewPlayerBadge[r][c] != 0) { slotNewPlayerBadge[r][c].show(false); }
                    }
                }
            }
        }

        // 内部切换底部流光：0=关闭，1=btn1，2=btn2
        private static method setGrowBtnState(integer pos) {
            growdata gd;
            if (pos < 0 || pos > 2) { return; }
            growBtnPos = pos;
            if (!isOpen) { return; }

            if (pos == 0) {
                if (growBtnAnim != 0) { growBtnAnim.destroy(); growBtnAnim = 0; }
                if (growBtnImage != 0) { growBtnImage.destroy(); growBtnImage = 0; }
                return;
            }

            gd = growdata[ICONGROW_BTN];
            if (growBtnImage == 0) {
                growBtnImage = uiImage.create(uiMain.ui);
                growBtnImage.exReSize(HEROSEL_GROW_BTN_SIZE * gd.scale, HEROSEL_GROW_BTN_SIZE * gd.scale);
                growBtnAnim = baseanim.create(growBtnImage.ui);
                growBtnAnim.addSequ(gd.path, gd.max, gd.gap, true);
            }
            if (pos == 1 && uiBtn1Image != 0) {
                growBtnImage.setPoint(ANCHOR_CENTER, uiBtn1Image.ui, ANCHOR_CENTER, gd.offsetX * gd.scale, gd.offsetY * gd.scale);
            } else if (pos == 2 && uiBtn2Image != 0) {
                growBtnImage.setPoint(ANCHOR_CENTER, uiBtn2Image.ui, ANCHOR_CENTER, gd.offsetX * gd.scale, gd.offsetY * gd.scale);
            }
        }

        // 创建右侧图标网格（支持居中布局，第3个图标在中心）
        // arrayType: 0=天赋技能, 1=推荐技能, 2=推荐装备
        private static method createRightIconGrid(integer parentUI, real startY, integer iconCount, integer colsPerRow, integer arrayType) -> real {
            integer i; integer r; integer c;
            integer totalRows; integer rowIconCount;
            real centerCol; real offsetX; real offsetY;
            real nextY;
            integer eventType; integer encoded; uiBtn btn;

            // 事件类型映射：0=天赋(1), 1=建议技能(2), 2=装备(3)
            eventType = arrayType + 1;

            // 计算总行数
            totalRows = (iconCount + colsPerRow - 1) / colsPerRow;

            for (1 <= i <= iconCount) {
                // 计算当前图标所在的行和列（从1开始）
                r = (i - 1) / colsPerRow + 1;
                c = ModuloInteger(i - 1, colsPerRow) + 1;

                // 计算当前行有多少个图标
                if (r == totalRows) {
                    // 最后一行
                    rowIconCount = iconCount - (r - 1) * colsPerRow;
                } else {
                    rowIconCount = colsPerRow;
                }

                // 计算当前行的中心列（第3个图标在中心）
                centerCol = (rowIconCount + 1) / 2.0;

                // 计算相对于中心的X偏移（第3个图标在中心，左边2个负x轴，右边2个正x轴）
                offsetX = (c - centerCol) * (HEROSEL_RIGHT_ICON_SIZE + HEROSEL_RIGHT_ICON_GAP_X);
                offsetY = startY - (r - 1) * (HEROSEL_RIGHT_ICON_SIZE + HEROSEL_RIGHT_ICON_GAP_Y);

                // 编码 eventdata：eventType * 10 + eventIndex（当 eventIndex 为 1-9）
                // 或 eventType * 100 + 10（当 eventIndex 为 10）
                if (i == 10) {
                    encoded = eventType * 100 + 10;
                } else {
                    encoded = eventType * 10 + i;
                }

                // 创建图标（使用 ANCHOR_TOP 和 ANCHOR_CENTER 实现居中布局）
                if (arrayType == 0) {
                    rightTalentIcon[i] = icon.create(parentUI)
                        .enableResize()
                        .setTexture(HEROSEL_CURRENCY_ICON)
                        .setSize(HEROSEL_RIGHT_ICON_SIZE, HEROSEL_RIGHT_ICON_SIZE)
                        .exRePoint(ANCHOR_TOP, parentUI, ANCHOR_TOP, offsetX, offsetY);
                    rightTalentIcon[i].show(false);
                    btn = rightTalentIcon[i].getClickBtn();
                } else if (arrayType == 1) {
                    rightSkillIcon[i] = icon.create(parentUI)
                        .enableResize()
                        .setTexture(HEROSEL_CURRENCY_ICON)
                        .setSize(HEROSEL_RIGHT_ICON_SIZE, HEROSEL_RIGHT_ICON_SIZE)
                        .exRePoint(ANCHOR_TOP, parentUI, ANCHOR_TOP, offsetX, offsetY);
                    rightSkillIcon[i].show(false);
                    btn = rightSkillIcon[i].getClickBtn();
                } else {
                    rightEquipIcon[i] = icon.create(parentUI)
                        .enableResize()
                        .setTexture(HEROSEL_CURRENCY_ICON)
                        .setSize(HEROSEL_RIGHT_ICON_SIZE, HEROSEL_RIGHT_ICON_SIZE)
                        .exRePoint(ANCHOR_TOP, parentUI, ANCHOR_TOP, offsetX, offsetY);
                    rightEquipIcon[i].show(false);
                    btn = rightEquipIcon[i].getClickBtn();
                }

                // 绑定 eventdata 并注册事件回调
                uiHashTable(btn.ui).eventdata.bind(encoded);
                btn.spEnter(function(integer frame) {
                    integer encodedData; integer eventTypeDecoded; integer eventIndexDecoded;
                    encodedData = uiHashTable(frame).eventdata.get();
                    // 解码
                    if (encodedData >= 100) {
                        eventTypeDecoded = encodedData / 100;
                        eventIndexDecoded = ModuloInteger(encodedData, 100);
                    } else {
                        eventTypeDecoded = encodedData / 10;
                        eventIndexDecoded = ModuloInteger(encodedData, 10);
                    }
                    // 写入回调参数
                    heroData.argsHeroIndex = selectedPos;
                    heroData.argsEventType = eventTypeDecoded;
                    heroData.argsEventIndex = eventIndexDecoded;
                    // 触发回调
                    if (heroData.trRightEnter != null) {
                        heroData.argsFrame = frame;
                        TriggerEvaluate(heroData.trRightEnter);
                        heroData.argsFrame = 0;
                    }
                })
                    .spLeave(function(integer frame) {
                        integer encodedData; integer eventTypeDecoded; integer eventIndexDecoded;
                        encodedData = uiHashTable(frame).eventdata.get();
                        // 解码
                        if (encodedData >= 100) {
                            eventTypeDecoded = encodedData / 100;
                            eventIndexDecoded = ModuloInteger(encodedData, 100);
                        } else {
                            eventTypeDecoded = encodedData / 10;
                            eventIndexDecoded = ModuloInteger(encodedData, 10);
                        }
                    // 写入回调参数
                    heroData.argsHeroIndex = selectedPos;
                    heroData.argsEventType = eventTypeDecoded;
                    heroData.argsEventIndex = eventIndexDecoded;
                    // 触发回调
                    if (heroData.trRightLeave != null) {
                        heroData.argsFrame = frame;
                        TriggerEvaluate(heroData.trRightLeave);
                        heroData.argsFrame = 0;
                    }
                })
                    .spClick(function(integer frame) {
                        integer encodedData; integer eventTypeDecoded; integer eventIndexDecoded;
                        encodedData = uiHashTable(frame).eventdata.get();
                        // 解码
                        if (encodedData >= 100) {
                            eventTypeDecoded = encodedData / 100;
                            eventIndexDecoded = ModuloInteger(encodedData, 100);
                        } else {
                            eventTypeDecoded = encodedData / 10;
                            eventIndexDecoded = ModuloInteger(encodedData, 10);
                        }
                    // 写入回调参数（预留扩展）
                    heroData.argsHeroIndex = selectedPos;
                    heroData.argsEventType = eventTypeDecoded;
                    heroData.argsEventIndex = eventIndexDecoded;
                });
                btn = 0;
            }

            // 返回下一个区块的起始Y坐标
            nextY = startY - totalRows * HEROSEL_RIGHT_ICON_SIZE - (totalRows - 1) * HEROSEL_RIGHT_ICON_GAP_Y;
            return nextY;
        }

        private static method onMouseWheel() {
            real delta;
            integer targetPage;
            integer sliderValue;

            if (!isOpen || totalPage <= 1) { return; }
            delta = DzGetWheelDelta();
            if (delta < 0) {
                targetPage = IMinBJ(currentPage + 1, totalPage);
            } else {
                targetPage = IMaxBJ(currentPage - 1, 1);
            }
            if (targetPage == currentPage) { return; }
            currentPage = targetPage;
            sliderValue = totalPage - currentPage + 1;
            if (leftSlider != 0) {
                leftSlider.setValue(sliderValue);
            } else {
                refreshLeftGrid();
            }
        }

        // 刷新亲密等级进度。只读 heroData 展示数据，不执行任何存档或业务写入。
        private static method refreshProgressContent(integer heroIndex) {
            integer pid;
            integer heroCur; integer heroMax;
            integer allCur; integer allMax;
            integer dailyLeft;
            string label;
            string valueText;
            real ratio;

            pid = GetConvertedPlayerId(GetLocalPlayer());
            if (pid < 1 || pid > MAX_PLAYER_COUNT || heroIndex <= 0 || heroIndex > heroData.size) {
                if (rightProgBar1 != 0) { rightProgBar1.uiBackground.show(false); rightProgBar1.uiFill.show(false); }
                if (rightProgShade1 != 0) { rightProgShade1.show(false); }
                if (rightProgValueText1 != 0) { rightProgValueText1.show(false); }
                if (rightProgText1 != 0) { rightProgText1.show(false); }
                if (rightProgBar2 != 0) { rightProgBar2.uiBackground.show(false); rightProgBar2.uiFill.show(false); }
                if (rightProgShade2 != 0) { rightProgShade2.show(false); }
                if (rightProgValueText2 != 0) { rightProgValueText2.show(false); }
                if (rightProgText2 != 0) { rightProgText2.show(false); }
                if (rightDailyIntimacyText != 0) { rightDailyIntimacyText.show(false); }
                return;
            }

            heroCur = heroData.progressHero[pid][heroIndex];
            heroMax = heroData.progressHeroMax[pid][heroIndex];
            allCur = heroData.progressAll[pid];
            allMax = heroData.progressAllMax[pid];
            dailyLeft = heroData.dailyIntimacyLeft[pid];

            if (heroCur < 0) { heroCur = 0; }
            if (heroMax < 0) { heroMax = 0; }
            if (allCur < 0) { allCur = 0; }
            if (allMax < 0) { allMax = 0; }
            if (dailyLeft < 0) { dailyLeft = 0; }

            // 随机英雄格只隐藏上方进度，不影响全英雄进度和当日剩余值。
            if (!heroData.progressHeroHidden[pid][heroIndex] && rightProgBar1 != 0 && rightProgValueText1 != 0 && rightProgText1 != 0) {
                ratio = 0.0;
                if (heroMax > 0) { ratio = I2R(heroCur) / I2R(heroMax); }
                if (ratio < 0.0) { ratio = 0.0; }
                if (ratio > 1.0) { ratio = 1.0; }
                label = heroData.progressHeroText[pid][heroIndex];
                if (label == null || label == "") {
                    label = "亲密等级";
                }
                valueText = S3(heroData.progressHeroMaxed[pid][heroIndex], "MAX", I2S(heroCur) + "/" + I2S(heroMax) + heroData.progressHeroValueSuffix[pid][heroIndex]);
                rightProgBar1.setFillColor(heroData.progressHeroColor[pid][heroIndex]).setProgress(ratio);
                rightProgBar1.uiBackground.show(true);
                rightProgBar1.uiFill.show(true);
                if (rightProgShade1 != 0) { rightProgShade1.show(true); }
                rightProgValueText1.setText("|cFFFFFF00" + valueText + "|r").show(true);
                rightProgText1.setText(label).setFontSize(3).show(true);
            } else {
                if (rightProgBar1 != 0) { rightProgBar1.uiBackground.show(false); rightProgBar1.uiFill.show(false); }
                if (rightProgShade1 != 0) { rightProgShade1.show(false); }
                if (rightProgValueText1 != 0) { rightProgValueText1.show(false); }
                if (rightProgText1 != 0) { rightProgText1.show(false); }
            }

            // 全英雄进度即使为 0/0 也保持显示。
            if (rightProgBar2 != 0 && rightProgValueText2 != 0 && rightProgText2 != 0) {
                ratio = 0.0;
                if (allMax > 0) { ratio = I2R(allCur) / I2R(allMax); }
                if (ratio < 0.0) { ratio = 0.0; }
                if (ratio > 1.0) { ratio = 1.0; }
                label = heroData.progressAllText[pid];
                if (label == null || label == "") {
                    label = "全英雄亲密等级总和";
                }
                rightProgBar2.setProgress(ratio);
                rightProgBar2.uiBackground.show(true);
                rightProgBar2.uiFill.show(true);
                if (rightProgShade2 != 0) { rightProgShade2.show(true); }
                rightProgValueText2.setText("|cFFFFFF00" + I2S(allCur) + "/" + I2S(allMax) + "|r").show(true);
                rightProgText2.setText(label).setFontSize(3).show(true);
            }
            if (rightDailyIntimacyText != 0) {
                rightDailyIntimacyText
                    .setText("|cFF34D399今天还可获得" + I2S(dailyLeft) + "点亲密度|r")
                    .show(true);
            }
        }

        // 刷新右侧内容（根据选中的英雄索引）
        private static method refreshRightContent(integer heroIndex) {
            heroData hd;
            integer i;
            string iconPath;
            integer count;
            real offsetX; real offsetY;
            for (1 <= i <= HEROSEL_TALENT_COUNT) { if (rightTalentIcon[i] != 0) { tipUI.hideByOwner(rightTalentIcon[i].getClickBtn().ui); } }
            for (1 <= i <= HEROSEL_SKILL_COUNT) { if (rightSkillIcon[i] != 0) { tipUI.hideByOwner(rightSkillIcon[i].getClickBtn().ui); } }
            for (1 <= i <= HEROSEL_EQUIP_COUNT) { if (rightEquipIcon[i] != 0) { tipUI.hideByOwner(rightEquipIcon[i].getClickBtn().ui); } }


            if (heroIndex <= 0 || heroIndex > heroData.size) {
                // 无效索引，隐藏所有右侧内容
                for (1 <= i <= HEROSEL_TALENT_COUNT) {
                    if (rightTalentIcon[i] != 0) { rightTalentIcon[i].show(false); }
                }
                for (1 <= i <= HEROSEL_SKILL_COUNT) {
                    if (rightSkillIcon[i] != 0) { rightSkillIcon[i].show(false); }
                }
                for (1 <= i <= HEROSEL_EQUIP_COUNT) {
                    if (rightEquipIcon[i] != 0) { rightEquipIcon[i].show(false); }
                }
                // 隐藏右侧标题/暂无文本
                if (rightTalentText != 0) { rightTalentText.show(false); }
                if (rightTalentEmptyText != 0) { rightTalentEmptyText.show(false); }
                if (rightSkillText != 0) { rightSkillText.show(false); }
                if (rightSkillEmptyText != 0) { rightSkillEmptyText.show(false); }
                if (rightEquipText != 0) { rightEquipText.show(false); }
                if (rightEquipEmptyText != 0) { rightEquipEmptyText.show(false); }
                // 无效英雄索引时统一隐藏进度区。
                refreshProgressContent(heroIndex);
                return;
            }

            hd = heroData[heroIndex];
            if (hd == 0) {
                if (rightTalentEmptyText != 0) { rightTalentEmptyText.show(true); }
                if (rightSkillEmptyText != 0) { rightSkillEmptyText.show(true); }
                if (rightEquipEmptyText != 0) { rightEquipEmptyText.show(true); }

                if (rightProgBar1 != 0) { rightProgBar1.uiBackground.show(false); rightProgBar1.uiFill.show(false); }
                if (rightProgShade1 != 0) { rightProgShade1.show(false); }
                if (rightProgValueText1 != 0) { rightProgValueText1.show(false); }
                if (rightProgText1 != 0) { rightProgText1.show(false); }
                if (rightProgBar2 != 0) { rightProgBar2.uiBackground.show(false); rightProgBar2.uiFill.show(false); }
                if (rightProgShade2 != 0) { rightProgShade2.show(false); }
                if (rightProgValueText2 != 0) { rightProgValueText2.show(false); }
                if (rightProgText2 != 0) { rightProgText2.show(false); }
                if (rightDailyIntimacyText != 0) { rightDailyIntimacyText.show(false); }
                return;
            }

            initRightLayoutCache();

            // 当3类内容均为空时，隐藏右侧内容并直接返回
            if (hd.talentCount <= 0 && hd.skillCount <= 0 && hd.equitCount <= 0) {
                for (1 <= i <= HEROSEL_TALENT_COUNT) {
                    if (rightTalentIcon[i] != 0) { rightTalentIcon[i].show(false); }
                }
                for (1 <= i <= HEROSEL_SKILL_COUNT) {
                    if (rightSkillIcon[i] != 0) { rightSkillIcon[i].show(false); }
                }
                for (1 <= i <= HEROSEL_EQUIP_COUNT) {
                    if (rightEquipIcon[i] != 0) { rightEquipIcon[i].show(false); }
                }
                if (rightTalentText != 0) { rightTalentText.show(false); }
                if (rightTalentEmptyText != 0) { rightTalentEmptyText.show(false); }
                if (rightSkillText != 0) { rightSkillText.show(false); }
                if (rightSkillEmptyText != 0) { rightSkillEmptyText.show(false); }
                if (rightEquipText != 0) { rightEquipText.show(false); }
                if (rightEquipEmptyText != 0) { rightEquipEmptyText.show(false); }
                // 推荐内容为空不影响亲密等级数据的展示。
                refreshProgressContent(heroIndex);
                return;
            } else {
                // 恢复3个标题文本可见（若之前被隐藏过）
                if (rightTalentText != 0) { rightTalentText.show(true); }
                if (rightSkillText != 0) { rightSkillText.show(true); }
                if (rightEquipText != 0) { rightEquipText.show(true); }
            }

            // 更新天赋技能图标
            count = hd.talentCount;
            if (count < 0) { count = 0; }
            if (count > HEROSEL_TALENT_COUNT) { count = HEROSEL_TALENT_COUNT; }
            for (1 <= i <= HEROSEL_TALENT_COUNT) {
                if (rightTalentIcon[i] != 0) {
                    if (i <= count && heroData.talentIcon[heroIndex][i] != null) {
                        iconPath = heroData.talentIcon[heroIndex][i];
                        rightTalentIcon[i].setTexture(S3(iconPath != null, iconPath, UI_STRING_PATH_BLANK));
                        // 不满 5 个时按中心重新排布（offsetX 走缓存）
                        offsetX = rightOffsetX_1_5[count][i];
                        offsetY = rightTalentGridY;
                        rightTalentIcon[i].exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, offsetX, offsetY);
                        rightTalentIcon[i].show(true);
                    } else {
                        rightTalentIcon[i].show(false);
                    }
                }
            }
            if (rightTalentEmptyText != 0) { rightTalentEmptyText.show(count <= 0); }

            // 更新推荐技能图标
            count = hd.skillCount;
            if (count < 0) { count = 0; }
            if (count > HEROSEL_SKILL_COUNT) { count = HEROSEL_SKILL_COUNT; }
            for (1 <= i <= HEROSEL_SKILL_COUNT) {
                if (rightSkillIcon[i] != 0) {
                    if (i <= count && heroData.skillIcon[heroIndex][i] != null) {
                        iconPath = heroData.skillIcon[heroIndex][i];
                        rightSkillIcon[i].setTexture(S3(iconPath != null, iconPath, UI_STRING_PATH_BLANK));
                        offsetX = rightOffsetX_1_5[count][i];
                        offsetY = rightSkillGridY;
                        rightSkillIcon[i].exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, offsetX, offsetY);
                        rightSkillIcon[i].show(true);
                    } else {
                        rightSkillIcon[i].show(false);
                    }
                }
            }
            if (rightSkillEmptyText != 0) { rightSkillEmptyText.show(count <= 0); }

            // 更新推荐装备图标
            count = hd.equitCount;
            if (count < 0) { count = 0; }
            if (count > HEROSEL_EQUIP_COUNT) { count = HEROSEL_EQUIP_COUNT; }
            for (1 <= i <= HEROSEL_EQUIP_COUNT) {
                if (rightEquipIcon[i] != 0) {
                    if (i <= count && heroData.equitIcon[heroIndex][i] != null) {
                        iconPath = heroData.equitIcon[heroIndex][i];
                        rightEquipIcon[i].setTexture(S3(iconPath != null, iconPath, UI_STRING_PATH_BLANK));
                        // 2 行 5 列，最后一行不足时也按中心排布（offset 走缓存）
                        offsetX = rightEquipOffsetX[count][i];
                        offsetY = rightEquipGridY + rightEquipOffsetY[count][i];
                        rightEquipIcon[i].exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, offsetX, offsetY);
                        rightEquipIcon[i].show(true);
                    } else {
                        rightEquipIcon[i].show(false);
                    }
                }
            }
            if (rightEquipEmptyText != 0) { rightEquipEmptyText.show(count <= 0); }

            refreshProgressContent(heroIndex);
        }

        private static method showTalentPreviewToast(player p, integer heroIndex) {
            heroData hd;
            integer count;
            real resizeX;
            real mainCenterX;
            real mainCenterY;
            real leftGridWidth;
            real sliderX;
            real contentLeftX;
            real rightAreaWidth;
            real mainLeftX;
            real mainTopY;
            real rightCenterX;
            real rightTopY;
            real offsetX;
            real toastX;
            real toastY;

            if (p == null || heroIndex <= 0 || heroIndex > heroData.size) { return; }
            hd = heroData[heroIndex];
            if (hd == 0 || hd.talentCount <= 0 || heroData.talentIcon[heroIndex][1] == null) { return; }

            initRightLayoutCache();
            count = hd.talentCount;
            if (count > HEROSEL_TALENT_COUNT) { count = HEROSEL_TALENT_COUNT; }

            resizeX = GetResizeRate();
            mainCenterX = HEROSEL_MAIN_CENTER_X;
            mainCenterY = HEROSEL_MAIN_CENTER_Y;
            if (uiMainButton != 0 && uiMainButton.getDragX() > 0.0) {
                mainCenterX = uiMainButton.getDragX();
                mainCenterY = uiMainButton.getDragY();
            }

            leftGridWidth = HEROSEL_GRID_COLS * HEROSEL_CELL_SIZE + (HEROSEL_GRID_COLS - 1) * HEROSEL_CELL_GAP_X;
            sliderX = HEROSEL_GRID_OFFSET_X + leftGridWidth + HEROSEL_SLIDER_GAP_X;
            contentLeftX = sliderX + HEROSEL_SLIDER_WIDTH + HEROSEL_CONTENT_MARGIN_X;
            rightAreaWidth = HEROSEL_MAIN_WIDTH - contentLeftX - HEROSEL_CONTENT_MARGIN_X;
            mainLeftX = mainCenterX - HEROSEL_MAIN_WIDTH * resizeX * 0.5;
            mainTopY = mainCenterY + HEROSEL_MAIN_HEIGHT * 0.5;
            rightCenterX = mainLeftX + (contentLeftX + rightAreaWidth * 0.5) * resizeX;
            rightTopY = mainTopY + HEROSEL_GRID_OFFSET_Y;
            offsetX = rightOffsetX_1_5[count][1];
            toastX = rightCenterX + offsetX * resizeX;
            toastY = rightTopY + rightTalentGridY - HEROSEL_RIGHT_ICON_SIZE * 0.5;
            toastHint.create(p, HEROSEL_TALENT_TOAST_TEXT, toastX, toastY);
        }

        public static method show(player p) {
            integer r; integer c; integer idx;
            integer totalRows;
            real offsetX; real offsetY;
            real leftGridWidth; real sliderX;
            real contentLeftX;
            real rightAreaWidth; real rightAreaHeight;
            real rightCurrentY; real rightNextY;
            real progY; real textY;

            if (GetLocalPlayer() != p) { return; }
            if (isOpen) { return; }

            isOpen = true;
            owner = p;

            uiMain = uiImage.create(DzGetGameUI())
                .setTexture("ui\\image\\black.blp")
                .exReSize(HEROSEL_MAIN_WIDTH, HEROSEL_MAIN_HEIGHT)
                .exRePoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, 0.0, 0.0);

            uiMainButton = uiBtn.createBlank(uiMain.ui)
                .setAllPoint(uiMain.ui)
                .enableDrag(uiMain.ui, 0.25, 0.55, 0.34, 0.5)
                .setDragPosition(HEROSEL_MAIN_CENTER_X, HEROSEL_MAIN_CENTER_Y)
                .onMouseWheel(function heroSelectorUI.onMouseWheel);

            // 背景拼图
            bgImage1 = uiImage.create(uiMain.ui)
                .exReSize(HEROSEL_BG_FULL_WIDTH * 0.5, HEROSEL_BG_FULL_HEIGHT * 0.5)
                .setTexture("ui\\image\\heroui_bg1.blp")
                .exRePoint(ANCHOR_BOTTOMRIGHT, uiMain.ui, ANCHOR_CENTER, 0.001, -0.001);

            bgImage2 = uiImage.create(uiMain.ui)
                .exReSize(HEROSEL_BG_FULL_WIDTH * 0.5, HEROSEL_BG_FULL_HEIGHT * 0.5)
                .setTexture("ui\\image\\heroui_bg2.blp")
                .exRePoint(ANCHOR_BOTTOMLEFT, uiMain.ui, ANCHOR_CENTER, -0.001, -0.001);

            bgImage3 = uiImage.create(uiMain.ui)
                .exReSize(HEROSEL_BG_FULL_WIDTH * 0.5, HEROSEL_BG_FULL_HEIGHT * 0.5)
                .setTexture("ui\\image\\heroui_bg3.blp")
                .exRePoint(ANCHOR_TOPRIGHT, uiMain.ui, ANCHOR_CENTER, 0.001, 0.001);

            bgImage4 = uiImage.create(uiMain.ui)
                .exReSize(HEROSEL_BG_FULL_WIDTH * 0.5, HEROSEL_BG_FULL_HEIGHT * 0.5)
                .setTexture("ui\\image\\heroui_bg4.blp")
                .exRePoint(ANCHOR_TOPLEFT, uiMain.ui, ANCHOR_CENTER, -0.001, 0.001);

            // 左侧网格标题（512*128图片，比例4:1，高度0.022，宽度0.088）
            uiTitleText = uiImage.create(uiMain.ui)
                .setTexture("ui\\image\\title_hero_ui.blp")
                .exReSize(HEROSEL_TITLE_HEIGHT* 4, HEROSEL_TITLE_HEIGHT)
                .exRePoint(ANCHOR_TOP, uiMain.ui, ANCHOR_TOPLEFT, HEROSEL_GRID_OFFSET_X + 3 * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_X) + HEROSEL_CELL_SIZE * 0.5, HEROSEL_TITLE_OFFSET_Y);

            // 左侧网格
            idx = 0;
            for (1 <= r <= HEROSEL_GRID_ROWS) {
                for (1 <= c <= HEROSEL_GRID_COLS) {
                    idx += 1;
                    offsetX = HEROSEL_GRID_OFFSET_X + (c - 1) * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_X);
                    offsetY = HEROSEL_GRID_OFFSET_Y - (r - 1) * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_Y);

                    slotIcon[r][c] = icon.create(uiMain.ui)
                        .enableResize()
                        .setTexture("ui\\image\\select_flash.blp")
                        .setSize(HEROSEL_CELL_SIZE, HEROSEL_CELL_SIZE)
                        .exRePoint(ANCHOR_TOPLEFT, uiMain.ui, ANCHOR_TOPLEFT, offsetX, offsetY);
                    slotIcon[r][c].show(false);

                    // 创建图标边框（在slotIcon之前）
                    slotIconBorder[r][c] = uiImage.create(uiMain.ui)
                        .setTexture("ui\\image\\hero_border.blp")
                        .exReSize(HEROSEL_ICON_BORDER_SIZE, HEROSEL_ICON_BORDER_SIZE)
                        .show(false);

                    slotIcon[r][c].getClickBtn()
                        .onMouseWheel(function heroSelectorUI.onMouseWheel)
                        .spClick(function(integer frame) {
                            integer pos; boolean showText; boolean conditionPassed; boolean selectionChanged;
                            if (owner != null && heroData.newPlayerConfirming[GetConvertedPlayerId(owner)]) { return; }
                            pos = uiHashTable(frame).eventdata.get();
                            // 更新选中位置并刷新显示
                            selectionChanged = selectedPos != pos;
                            selectedPos = pos;
                            // 刷新右侧内容
                            refreshRightContent(pos);
                            if (selectionChanged) {
                                showTalentPreviewToast(owner, pos);
                            }
                        // 调用字符串回调并设置uiBtn2Text（先执行，可被condition覆盖）
                        if (heroData.trHeroBtn1String != null) {
                            currentPosAsync = pos;
                            currentBtn1StringResult = "";
                            TriggerEvaluate(heroData.trHeroBtn1String);
                            if (uiBtn2Text != 0 && currentBtn1StringResult != null) {
                                uiBtn2Text.setText(currentBtn1StringResult);
                            }
                        }
                        // 调用 trHeroCondition 判断解锁状态，最终决定 btn2 文本
                        // false=未解锁显示UNLOCK，true=已解锁显示DEFAULT
                        if (heroData.trHeroCondition != null && uiBtn2Text != 0) {
                            currentPosAsync = pos;
                            conditionPassed = TriggerEvaluate(heroData.trHeroCondition);
                            if (conditionPassed) {
                                uiBtn2Text.setText(HEROSEL_BTN2_TEXT_DEFAULT);
                            } else {
                                currentBtn1StringResult = "";
                                if (heroData.trHeroUnlockBtnString != null) {
                                    TriggerEvaluate(heroData.trHeroUnlockBtnString);
                                }
                                if (currentBtn1StringResult != null && StringLength(currentBtn1StringResult) > 0) {
                                    uiBtn2Text.setText(currentBtn1StringResult);
                                } else {
                                    uiBtn2Text.setText(HEROSEL_BTN2_TEXT_UNLOCK);
                                }
                            }
                        }
                        // 调用底部文本控制回调
                        if (heroData.trBottomTextControl != null) {
                            currentPosAsync = pos;
                            currentBtn1StringResult = "";
                            showText = TriggerEvaluate(heroData.trBottomTextControl);
                            if (uiBottomText != 0) {
                                if (showText) {
                                    if (currentBtn1StringResult != null) {
                                        uiBottomText.setText(currentBtn1StringResult);
                                    }
                                    uiBottomText.show(true);
                                } else {
                                    uiBottomText.show(false);
                                }
                            }
                        }
                        // 选中任意英雄后，流光优先切到按钮2
                        setGrowBtnState(2);
                        refreshLeftGrid();
                        music[MUSIC_INDEX_BTN_CLICK].play();
                    });
                    uiHashTable(slotIcon[r][c].getClickBtn().ui).eventdata.bind(idx);

                    // 创建 slotTxt1 的背景 uiImage，放在 icon 内部
                    // 注意：icon.mainImage 默认 clip=true，背景必须放在 icon 内部，否则会被裁剪
                    // 同时必须绑定左右点，否则宽度可能为 0 导致不渲染
                    slotTxt1Bg[r][c] = uiImage.create(slotIcon[r][c].mainImage.ui)
                        .setTexture("UI\\Widgets\\EscMenu\\Human\\editbox-background.blp")
                        .setPoint(ANCHOR_BOTTOM, slotIcon[r][c].mainImage.ui, ANCHOR_BOTTOM, 0, 0)
                        .setPoint(ANCHOR_TOP, slotIcon[r][c].mainImage.ui, ANCHOR_BOTTOM, 0, HEROSEL_TEXT_BG_HEIGHT)
                        .setPoint(ANCHOR_LEFT, slotIcon[r][c].mainImage.ui, ANCHOR_LEFT, 0, 0)
                        .setPoint(ANCHOR_RIGHT, slotIcon[r][c].mainImage.ui, ANCHOR_RIGHT, 0, 0)
                        .show(false);

                    // slotTxt1 放在 icon 内部，位置与 slotTxt1Bg 顶部对齐
                    // 注意：父级设为 icon 而不是 slotTxt1Bg，这样即使背景隐藏，文字也能显示
                    slotTxt1[r][c] = uiText.create(slotIcon[r][c].mainImage.ui)
                        .setAlign(4)
                        .setFontSize(2)
                        .setPoint(ANCHOR_CENTER, slotTxt1Bg[r][c].ui, ANCHOR_CENTER, 0, 0)
                        .show(false);

                    // slotTxt2 移到旧的 slotTxt1 的位置（相对于 icon 底部）
                    slotTxt2[r][c] = uiText.create(uiMain.ui)
                        .setAlign(4)
                        .setFontSize(1)
                        .setPoint(ANCHOR_TOP, slotIcon[r][c].mainImage.ui, ANCHOR_BOTTOM, 0, -HEROSEL_TEXT_GAP_Y)
                        .show(false);

                    // 新手推荐徽标与英雄网格边框等宽，并对齐边框顶部。
                    slotNewPlayerBadge[r][c] = uiImage.create(uiMain.ui)
                        .setTexture("ui\\image\\new_player_recommended.blp")
                        .exReSize(HEROSEL_NEW_PLAYER_BADGE_WIDTH, HEROSEL_NEW_PLAYER_BADGE_HEIGHT)
                        .setPoint(ANCHOR_TOP, slotIconBorder[r][c].ui, ANCHOR_TOP, 0, 0)
                        .show(false);
                }
            }

            leftGridWidth = HEROSEL_GRID_COLS * HEROSEL_CELL_SIZE + (HEROSEL_GRID_COLS - 1) * HEROSEL_CELL_GAP_X;
            sliderX = HEROSEL_GRID_OFFSET_X + leftGridWidth + HEROSEL_SLIDER_GAP_X;

            totalRows = (heroData.size + HEROSEL_GRID_COLS - 1) / HEROSEL_GRID_COLS;
            totalPage = IMaxBJ(1, totalRows - HEROSEL_GRID_ROWS + 1);
            currentPage = 1;

            leftSlider = uiSlider.createSB2V(uiMain.ui)
                .exReSize(HEROSEL_SLIDER_WIDTH, HEROSEL_SLIDER_HEIGHT)
                .setMinMaxValue(1.0, totalPage)
                .setStep(1.0)
                .setValue(totalPage)
                .setThumbScale(HEROSEL_SLIDER_BTN_SCALE)
                .exRePoint(ANCHOR_TOPLEFT, uiMain.ui, ANCHOR_TOPLEFT, sliderX, HEROSEL_GRID_OFFSET_Y)
                .onChange(function(uiSlider s) {
                    integer v;
                    if (!isOpen || s == 0) { return; }
                    v = R2I(s.getValue());
                    currentPage = totalPage - v + 1;
                    if (currentPage < 1) { currentPage = 1; }
                    if (currentPage > totalPage) { currentPage = totalPage; }
                    refreshLeftGrid();
                });

            // 如果不需要翻页则隐藏slider
            if (totalPage <= 1) {
                leftSlider.show(false);
            }

            refreshLeftGrid();

            // 右侧空白区域占位
            contentLeftX = sliderX + HEROSEL_SLIDER_WIDTH + HEROSEL_CONTENT_MARGIN_X;

            // 右侧区域：用 exRePoint/exReSize 注册到 UIExtendResize，分辨率变化时可重设
            rightAreaWidth = HEROSEL_MAIN_WIDTH - contentLeftX - HEROSEL_CONTENT_MARGIN_X;
            rightAreaHeight = HEROSEL_MAIN_HEIGHT + HEROSEL_GRID_OFFSET_Y - HEROSEL_CONTENT_MARGIN_Y;
            uiRightArea = uiImage.create(uiMain.ui)
                .exReSize(rightAreaWidth, rightAreaHeight)
                .exRePoint(ANCHOR_TOPLEFT, uiMain.ui, ANCHOR_TOPLEFT, contentLeftX, HEROSEL_GRID_OFFSET_Y);

            uiDivider = uiImage.create(uiMain.ui)
                .exReSize(0.003, HEROSEL_MAIN_HEIGHT - 0.01 + HEROSEL_GRID_OFFSET_Y)
                .setTexture("ui\\image\\vertical_divider.blp")
                .exRePoint(ANCHOR_TOPLEFT, uiMain.ui, ANCHOR_TOPLEFT, contentLeftX - HEROSEL_CONTENT_MARGIN_X * 0.5, HEROSEL_GRID_OFFSET_Y);

            // 右侧内容（相对于 uiRightArea）
            rightCurrentY = HEROSEL_RIGHT_START_OFFSET_Y;

            // 创建 "天赋技能" 文字
            rightTalentText = uiText.create(uiRightArea.ui)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, rightCurrentY)
                .setAlign(4)  // 居中对齐
                .setFontSize(7)
                .setText("|c00ff9900天赋技能(鼠标悬停查看介绍)|r")
                .show(false);
            rightCurrentY = rightCurrentY - HEROSEL_RIGHT_TEXT_GAP_Y;

            // 创建天赋技能图标（5个，单行）
            rightTalentGridY = rightCurrentY;
            rightNextY = createRightIconGrid(uiRightArea.ui, rightCurrentY, HEROSEL_TALENT_COUNT, HEROSEL_TALENT_COUNT, 0);
            rightTalentEmptyText = uiText.create(uiRightArea.ui)
                .exRePoint(ANCHOR_CENTER, uiRightArea.ui, ANCHOR_TOP, 0, rightTalentGridY - HEROSEL_RIGHT_ICON_SIZE * 0.5)
                .setAlign(4)
                .setFontSize(7)
                .setText("|cff808080暂无|r")
                .show(false);
            rightCurrentY = rightNextY - HEROSEL_RIGHT_SECTION_GAP_Y;

            // 创建 "推荐技能" 文字
            rightSkillText = uiText.create(uiRightArea.ui)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, rightCurrentY)
                .setAlign(4)  // 居中对齐
                .setFontSize(7)
                .setText("|cffff9900推荐技能|r")
                .show(false);
            rightCurrentY = rightCurrentY - HEROSEL_RIGHT_TEXT_GAP_Y;

            // 创建推荐技能图标（5个，单行）
            rightSkillGridY = rightCurrentY;
            rightNextY = createRightIconGrid(uiRightArea.ui, rightCurrentY, HEROSEL_SKILL_COUNT, HEROSEL_SKILL_COUNT, 1);
            rightSkillEmptyText = uiText.create(uiRightArea.ui)
                .exRePoint(ANCHOR_CENTER, uiRightArea.ui, ANCHOR_TOP, 0, rightSkillGridY - HEROSEL_RIGHT_ICON_SIZE * 0.5)
                .setAlign(4)
                .setFontSize(7)
                .setText("|cff808080暂无|r")
                .show(false);
            rightCurrentY = rightNextY - HEROSEL_RIGHT_SECTION_GAP_Y;

            // 创建 "推荐装备" 文字
            rightEquipText = uiText.create(uiRightArea.ui)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, rightCurrentY)
                .setAlign(4)  // 居中对齐
                .setFontSize(7)
                .setText("|cffff9900推荐装备|r")
                .show(false);
            rightCurrentY = rightCurrentY - HEROSEL_RIGHT_TEXT_GAP_Y;

            // 创建推荐装备图标（10个，2行5列）
            rightEquipGridY = rightCurrentY;
            rightNextY = createRightIconGrid(uiRightArea.ui, rightCurrentY, HEROSEL_EQUIP_COUNT, HEROSEL_EQUIP_COLS, 2);
            // 推荐装备区块的"暂无"（两行区域居中）
            rightEquipEmptyText = uiText.create(uiRightArea.ui)
                .exRePoint(ANCHOR_CENTER, uiRightArea.ui, ANCHOR_TOP, 0, rightEquipGridY - (HEROSEL_RIGHT_ICON_SIZE * 2.0 + HEROSEL_RIGHT_ICON_GAP_Y) * 0.5)
                .setAlign(4)
                .setFontSize(7)
                .setText("|cff808080暂无|r")
                .show(false);

            // 装备区块下方：2 个进度条，条内显示数值，条下显示说明。
            progY = rightNextY - HEROSEL_RIGHT_SECTION_GAP_Y - 0.01;
            rightProgBar1 = uiImageBar.create(uiRightArea.ui)
                .exReSize(HEROSEL_PROGRESS_BAR_WIDTH, HEROSEL_PROGRESS_BAR_HEIGHT)
                .setFillColor(0)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, progY)
                .setProgress(0.0);
            rightProgBar1.uiBackground.show(false);
            rightProgBar1.uiFill.show(false);
            rightProgShade1 = uiImage.create(uiRightArea.ui)
                .setTexture("ui\\image\\black.blp")
                .setAllPoint(rightProgBar1.uiBackground.ui)
                .setAlpha(HEROSEL_PROGRESS_VALUE_SHADE_ALPHA)
                .show(false);
            // 遮罩与文字均晚于填充层创建，确保数值不会被进度条盖住。
            rightProgValueText1 = uiText.create(uiRightArea.ui)
                .setAllPoint(rightProgBar1.uiBackground.ui)
                .setAlign(4)
                .setFontSize(3)
                .setText("")
                .show(false);

            textY = progY - HEROSEL_PROGRESS_BAR_HEIGHT - HEROSEL_PROGRESS_BAR_TEXT_GAP_Y;
            rightProgText1 = uiText.create(uiRightArea.ui)
                .setAlign(4)
                .setFontSize(3)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, textY)
                .setText("")
                .show(false);

            progY = textY - HEROSEL_PROGRESS_TEXT_BAR_GAP_Y;
            rightProgBar2 = uiImageBar.create(uiRightArea.ui)
                .exReSize(HEROSEL_PROGRESS_BAR_WIDTH, HEROSEL_PROGRESS_BAR_HEIGHT)
                .setFillColor(2)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, progY)
                .setProgress(0.0);
            rightProgBar2.uiBackground.show(false);
            rightProgBar2.uiFill.show(false);
            rightProgShade2 = uiImage.create(uiRightArea.ui)
                .setTexture("ui\\image\\black.blp")
                .setAllPoint(rightProgBar2.uiBackground.ui)
                .setAlpha(HEROSEL_PROGRESS_VALUE_SHADE_ALPHA)
                .show(false);
            rightProgValueText2 = uiText.create(uiRightArea.ui)
                .setAllPoint(rightProgBar2.uiBackground.ui)
                .setAlign(4)
                .setFontSize(3)
                .setText("")
                .show(false);

            textY = progY - HEROSEL_PROGRESS_BAR_HEIGHT - HEROSEL_PROGRESS_BAR_TEXT_GAP_Y;
            rightProgText2 = uiText.create(uiRightArea.ui)
                .setAlign(4)
                .setFontSize(3)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, textY)
                .setText("")
                .show(false);

            rightDailyIntimacyText = uiText.create(uiRightArea.ui)
                .setAlign(4)
                .setFontSize(2)
                .exRePoint(ANCHOR_TOP, uiRightArea.ui, ANCHOR_TOP, 0, textY - HEROSEL_PROGRESS_TEXT_BAR_GAP_Y)
                .setText("")
                .show(false);

            // 底部按钮上方的文本（x轴位置与第4列图标对齐，默认隐藏）
            uiBottomText = uiText.create(uiMain.ui)
                .exRePoint(ANCHOR_BOTTOM, uiMain.ui, ANCHOR_BOTTOMLEFT, HEROSEL_GRID_OFFSET_X + 3 * (HEROSEL_CELL_SIZE + HEROSEL_CELL_GAP_X) + HEROSEL_CELL_SIZE * 0.5, HEROSEL_BOTTOM_BTN_HEIGHT * 0.5 + HEROSEL_BOTTOM_TEXT_GAP_Y)
                .setAlign(4)
                .setFontSize(7)
                .show(false);  // 默认隐藏

            uiBtn1Image = uiImage.create(uiMain.ui)
                .exReSize(HEROSEL_BOTTOM_BTN_WIDTH, HEROSEL_BOTTOM_BTN_HEIGHT)
                .setTexture("ui\\image\\button_choose_hero.blp")
                .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_BOTTOM, -HEROSEL_BOTTOM_BTN_GAP_X * 0.5 - HEROSEL_BOTTOM_BTN_WIDTH * 0.5, 0);
            uiBtn1Text = uiText.create(uiBtn1Image.ui)
                .setAllPoint(uiBtn1Image.ui)
                .setFontSize(7)
                .setAlign(4)
                .setText(HEROSEL_BTN1_TEXT_DEFAULT);
            uiBtn1Button = uiBtn.create(uiBtn1Image.ui)
                .setAllPoint(uiBtn1Image.ui)
                .onClick(function() {
                    if (owner != null && heroData.newPlayerConfirming[GetConvertedPlayerId(owner)]) { return; }
                    // 仅在流光在btn1上时（未选中icon）才关闭流光
                    // 如果流光已在btn2上（已选中icon），不清除
                    if (growBtnPos == 1) {
                        setGrowBtnState(0);
                    }
                syncBus.DzSyncDataEx("HSelect","L");
            });

            uiBtn2Image = uiImage.create(uiMain.ui)
                .exReSize(HEROSEL_BOTTOM_BTN_WIDTH, HEROSEL_BOTTOM_BTN_HEIGHT)
                .setTexture("ui\\image\\button_choose_hero.blp")
                .exRePoint(ANCHOR_CENTER, uiMain.ui, ANCHOR_BOTTOM, HEROSEL_BOTTOM_BTN_GAP_X * 0.5 + HEROSEL_BOTTOM_BTN_WIDTH * 0.5, 0);
            uiBtn2Text = uiText.create(uiBtn2Image.ui)
                .setAllPoint(uiBtn2Image.ui)
                .setFontSize(7)
                .setAlign(4)
                .setText(HEROSEL_BTN2_TEXT_DEFAULT);
            uiBtn2Button = uiBtn.create(uiBtn2Image.ui)
                .setAllPoint(uiBtn2Image.ui)
                .onClick(function() {
                    integer syncPos;
                    heroData hd;

                    hd = 0;
                    if (owner != null && heroData.newPlayerConfirming[GetConvertedPlayerId(owner)]) { return; }

                    syncPos = selectedPos;
                    if (selectedPos > 0 && selectedPos <= heroData.size) {
                        hd = heroData[selectedPos];
                        if (hd != 0 && hd.selectPayloadOverride) {
                            syncPos = hd.selectPayload;
                        }
                    }
                    if (heroData.newPlayerMode && hd != 0 && !hd.newPlayerRecommended) {
                        syncBus.DzSyncDataEx("HSelect","Q"+I2S(syncPos));
                    } else {
                        syncBus.DzSyncDataEx("HSelect","R"+I2S(syncPos));
                    }
                });

            // 默认阶段1：按钮1流光
            setGrowBtnState(1);

            // 左下角BP图标和文字
            uiBpIcon = uiImage.create(uiMain.ui)
                .setTexture(HEROSEL_CURRENCY_ICON)
                .exReSize(HEROSEL_BP_ICON_SIZE, HEROSEL_BP_ICON_SIZE)
                .exRePoint(ANCHOR_BOTTOMLEFT, uiMain.ui, ANCHOR_BOTTOMLEFT, HEROSEL_BP_OFFSET_X, HEROSEL_BP_OFFSET_Y);

            uiBpText = uiText.create(uiMain.ui)
                .setFontSize(4)
                .setAlign(1)  // 左对齐
                .exRePoint(ANCHOR_LEFT, uiBpIcon.ui, ANCHOR_RIGHT, HEROSEL_BP_TEXT_GAP_X, 0)
                .setText("0");

            // 创建按钮用于处理鼠标进入和离开事件
            uiBpButton = uiBtn.createBlank(uiMain.ui)
                .setPoint(ANCHOR_BOTTOMLEFT, uiBpIcon.ui, ANCHOR_BOTTOMLEFT, 0, 0)
                .setPoint(ANCHOR_TOPRIGHT, uiBpText.ui, ANCHOR_TOPRIGHT, 0, 0)
                .spEnter(function(integer frame) {
                    if (heroData.trBpEnter != null) {
                        heroData.argsFrame = frame;
                        TriggerEvaluate(heroData.trBpEnter);
                        heroData.argsFrame = 0;
                    }
            })
                .spLeave(function(integer frame) {
                    if (heroData.trBpLeave != null) {
                        heroData.argsFrame = frame;
                        TriggerEvaluate(heroData.trBpLeave);
                        heroData.argsFrame = 0;
                    }
            });
        }

        public static method hide(player p) {
            integer r; integer c;
            // 销毁右侧内容
            integer i;
            if (GetLocalPlayer() != p) { return; }
            if (!isOpen) { return; }

            for (1 <= r <= HEROSEL_GRID_ROWS) {
                for (1 <= c <= HEROSEL_GRID_COLS) {
                    if (slotTxt2[r][c] != 0) { slotTxt2[r][c].destroy(); slotTxt2[r][c] = 0; }
                    if (slotNewPlayerBadge[r][c] != 0) { slotNewPlayerBadge[r][c].destroy(); slotNewPlayerBadge[r][c] = 0; }
                    if (slotTxt1[r][c] != 0) { slotTxt1[r][c].destroy(); slotTxt1[r][c] = 0; }
                    if (slotTxt1Bg[r][c] != 0) { slotTxt1Bg[r][c].destroy(); slotTxt1Bg[r][c] = 0; }
                    if (slotIcon[r][c] != 0) { slotIcon[r][c].destroy(); slotIcon[r][c] = 0; }
                    if (slotIconBorder[r][c] != 0) { slotIconBorder[r][c].destroy(); slotIconBorder[r][c] = 0; }
                }
            }

            if (leftSlider != 0) { leftSlider.destroy(); leftSlider = 0; }

            // 销毁推荐装备图标
            for (1 <= i <= HEROSEL_EQUIP_COUNT) {
                if (rightEquipIcon[i] != 0) { tipUI.hideByOwner(rightEquipIcon[i].getClickBtn().ui); rightEquipIcon[i].destroy(); rightEquipIcon[i] = 0; }
            }
            if (rightEquipText != 0) { rightEquipText.destroy(); rightEquipText = 0; }
            // 销毁推荐技能图标
            for (1 <= i <= HEROSEL_SKILL_COUNT) {
                if (rightSkillIcon[i] != 0) { tipUI.hideByOwner(rightSkillIcon[i].getClickBtn().ui); rightSkillIcon[i].destroy(); rightSkillIcon[i] = 0; }
            }
            if (rightSkillText != 0) { rightSkillText.destroy(); rightSkillText = 0; }
            // 销毁天赋技能图标
            for (1 <= i <= HEROSEL_TALENT_COUNT) {
                if (rightTalentIcon[i] != 0) { tipUI.hideByOwner(rightTalentIcon[i].getClickBtn().ui); rightTalentIcon[i].destroy(); rightTalentIcon[i] = 0; }
            }
            if (rightTalentText != 0) { rightTalentText.destroy(); rightTalentText = 0; }
            if (rightTalentEmptyText != 0) { rightTalentEmptyText.destroy(); rightTalentEmptyText = 0; }
            if (rightSkillEmptyText != 0) { rightSkillEmptyText.destroy(); rightSkillEmptyText = 0; }
            if (rightEquipEmptyText != 0) { rightEquipEmptyText.destroy(); rightEquipEmptyText = 0; }

            if (rightDailyIntimacyText != 0) { rightDailyIntimacyText.destroy(); rightDailyIntimacyText = 0; }
            if (rightProgText2 != 0) { rightProgText2.destroy(); rightProgText2 = 0; }
            if (rightProgValueText2 != 0) { rightProgValueText2.destroy(); rightProgValueText2 = 0; }
            if (rightProgShade2 != 0) { rightProgShade2.destroy(); rightProgShade2 = 0; }
            if (rightProgBar2 != 0) { rightProgBar2.destroy(); rightProgBar2 = 0; }
            if (rightProgText1 != 0) { rightProgText1.destroy(); rightProgText1 = 0; }
            if (rightProgValueText1 != 0) { rightProgValueText1.destroy(); rightProgValueText1 = 0; }
            if (rightProgShade1 != 0) { rightProgShade1.destroy(); rightProgShade1 = 0; }
            if (rightProgBar1 != 0) { rightProgBar1.destroy(); rightProgBar1 = 0; }

            if (growBtnAnim != 0) { growBtnAnim.destroy(); growBtnAnim = 0; }
            if (growBtnImage != 0) { growBtnImage.destroy(); growBtnImage = 0; }
            if (uiBtn2Button != 0) { uiBtn2Button.destroy(); uiBtn2Button = 0; }
            if (uiBtn2Text != 0) { uiBtn2Text.destroy(); uiBtn2Text = 0; }
            if (uiBtn2Image != 0) { uiBtn2Image.destroy(); uiBtn2Image = 0; }
            if (uiBtn1Button != 0) { uiBtn1Button.destroy(); uiBtn1Button = 0; }
            if (uiBtn1Text != 0) { uiBtn1Text.destroy(); uiBtn1Text = 0; }
            if (uiBtn1Image != 0) { uiBtn1Image.destroy(); uiBtn1Image = 0; }
            if (uiBpButton != 0) { tipUI.hideByOwner(uiBpButton.ui); uiBpButton.destroy(); uiBpButton = 0; }
            if (uiBpText != 0) { uiBpText.destroy(); uiBpText = 0; }
            if (uiBpIcon != 0) { uiBpIcon.destroy(); uiBpIcon = 0; }
            if (uiBottomText != 0) { uiBottomText.destroy(); uiBottomText = 0; }
            if (uiTitleText != 0) { uiTitleText.destroy(); uiTitleText = 0; }
            if (uiDivider != 0) { uiDivider.destroy(); uiDivider = 0; }
            if (uiRightArea != 0) { uiRightArea.destroy(); uiRightArea = 0; }
            if (uiMainButton != 0) { uiMainButton.destroy(); uiMainButton = 0; }
            if (bgImage1 != 0) { bgImage1.destroy(); bgImage1 = 0; }
            if (bgImage2 != 0) { bgImage2.destroy(); bgImage2 = 0; }
            if (bgImage3 != 0) { bgImage3.destroy(); bgImage3 = 0; }
            if (bgImage4 != 0) { bgImage4.destroy(); bgImage4 = 0; }
            if (uiMain != 0) { uiMain.destroy(); uiMain = 0; }

            owner = null;
            isOpen = false;
            currentPage = 1;
            totalPage = 1;
            selectedPos = 0;
            growBtnPos = 0;
        }

#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 仅读借用真实控件帧，以实际已注册回调验证owner；不制造原生输入。
        static method testFrame(integer kind, integer index) -> integer {
            if (!isOpen) { return 0; }
            if (kind == 0 && index >= 1 && index <= HEROSEL_GRID_COLS) { return slotIcon[1][index].getClickBtn().ui; }
            if (kind == 1 && index >= 1 && index <= HEROSEL_TALENT_COUNT) { return rightTalentIcon[index].getClickBtn().ui; }
            if (kind == 3 && index >= 1 && index <= HEROSEL_SKILL_COUNT) { return rightSkillIcon[index].getClickBtn().ui; }
            if (kind == 4 && index >= 1 && index <= HEROSEL_EQUIP_COUNT) { return rightEquipIcon[index].getClickBtn().ui; }
            if (kind == 5) { return uiBpButton.ui; }
            return 0;
        }
#endif

        // 判断 UI 是否正在显示
        public static method isShow() -> boolean {
            return isOpen;
        }

        // 设置按钮1的文本（仅对指定玩家）
        public static method setBtn1Text(player p, string text) {
            if (GetLocalPlayer() != p) { return; }
            if (uiBtn1Text != 0) {
                uiBtn1Text.setText(text);
            }
        }

        // 刷新左侧网格图标（仅对指定玩家）
        public static method refreshGrid(player p) {
            if (GetLocalPlayer() != p) { return; }
            if (!isOpen) { return; }
            refreshLeftGrid();
        }

        // 数据桥更新本地缓存后，可单独刷新当前选中英雄的亲密等级区。
        public static method refreshProgress(player p) {
            if (GetLocalPlayer() != p) { return; }
            if (!isOpen) { return; }
            refreshProgressContent(selectedPos);
        }

    }
}

//! endzinc

#undef HEROSEL_MAIN_WIDTH
#undef HEROSEL_MAIN_HEIGHT
#undef HEROSEL_MAIN_CENTER_X
#undef HEROSEL_MAIN_CENTER_Y
#undef HEROSEL_TALENT_TOAST_TEXT
#undef HEROSEL_BG_FULL_WIDTH
#undef HEROSEL_BG_FULL_HEIGHT
#undef HEROSEL_GRID_COLS
#undef HEROSEL_GRID_ROWS
#undef HEROSEL_CELL_SIZE
#undef HEROSEL_ICON_BORDER_SIZE
#undef HEROSEL_CELL_GAP_X
#undef HEROSEL_CELL_GAP_Y
#undef HEROSEL_GRID_OFFSET_X
#undef HEROSEL_GRID_OFFSET_Y
#undef HEROSEL_TEXT_GAP_Y
#undef HEROSEL_TEXT_BG_HEIGHT
#undef HEROSEL_NEW_PLAYER_BADGE_WIDTH
#undef HEROSEL_NEW_PLAYER_BADGE_HEIGHT
#undef HEROSEL_SLIDER_WIDTH
#undef HEROSEL_SLIDER_HEIGHT
#undef HEROSEL_SLIDER_GAP_X
#undef HEROSEL_TITLE_HEIGHT
#undef HEROSEL_TITLE_OFFSET_Y
#undef HEROSEL_BOTTOM_BTN_WIDTH
#undef HEROSEL_BOTTOM_BTN_HEIGHT
#undef HEROSEL_BOTTOM_BTN_GAP_X
#undef HEROSEL_BOTTOM_TEXT_GAP_Y
#undef HEROSEL_GROW_BTN_SIZE
#undef HEROSEL_CONTENT_MARGIN_X
#undef HEROSEL_CONTENT_MARGIN_Y
#undef HEROSEL_BP_ICON_SIZE
#undef HEROSEL_BP_TEXT_GAP_X
#undef HEROSEL_BP_OFFSET_X
#undef HEROSEL_BP_OFFSET_Y
#undef HEROSEL_RIGHT_ICON_SIZE
#undef HEROSEL_RIGHT_ICON_GAP_X
#undef HEROSEL_RIGHT_ICON_GAP_Y
#undef HEROSEL_RIGHT_TEXT_GAP_Y
#undef HEROSEL_RIGHT_SECTION_GAP_Y
#undef HEROSEL_RIGHT_START_OFFSET_Y
#undef HEROSEL_TALENT_COUNT
#undef HEROSEL_SKILL_COUNT
#undef HEROSEL_EQUIP_COUNT
#undef HEROSEL_EQUIP_COLS

#endif
