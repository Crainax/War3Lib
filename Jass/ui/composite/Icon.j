#ifndef IconIncluded
#define IconIncluded


#include "Crainax/config/SharedMethod.h" // 结构体共用方法
#include "Crainax/ui/constants/UIConstants.j" // UI常量


//===========================================================================
// Icon.j
//===========================================================================
//
// 模块描述：
//   实现了魔兽争霸3中通用的图标UI组件，支持图标显示、数字标记、
//   按钮功能、流光特效等特性。
//
// 作者：[你的名字]
// 创建日期：[创建日期]
// 最后修改：[最后修改日期]
//
// 依赖项：
//   - UIBase
//   - UIAnim
//   - GrowData
//   - UIText
//   - UIImage
//   - UIButton
//
// 使用示例：
//   icon myIcon = icon.create(parentFrame, true, true);
//   myIcon.size(0.04, 0.04);
//
//===========================================================================

#define ICON_PADDING_CORNER 0.003  // 角落文字的默认内边距

//! zinc
/*
[按钮]整合到了一起
*/
library Icon requires BaseAnim, GrowData, UIText, UIImage,UIBorder, UIButton,UIExtendResize,UILayer,UIButtonPressFx{

    public struct icon {
        // UI组件
        uiImage mainImage;      // 主图标图片
        uiImage shadowImage;    // 图标暗遮罩
        uiBorder cornerShade;    // 角落文字背景
        uiImage glowImage;      // 流光特效图片
        uiText cornerText;      // 角落文字
        uiBtn clickBtn;      // 点击按钮
        integer parent; // 父级UI()

        // 动画相关
        baseanim glowAnim;    // 流光动画
        growdata gd;          // 流光数据

        // 尺寸
        real sizeX;
        real sizeY;
        boolean isResize;

        // 是否是原生
        boolean isSimple;
        integer spAnchor;
        integer spRelative;
        integer spRelativeAnchor;
        real spOffsetX;
        real spOffsetY;

        // 右下角文字配置
        integer cornerTextSize;           // 右下角文字大小
        real cornerPadding;               // 右下角文字的内边距

        // 右上角文字
        uiImage topRightShade;            // 右上角背景图片
        uiText topRightText;              // 右上角文字
        real topRightPadding;             // 右上角文字的内边距(独立于右下角)

        STRUCT_SHARED_METHODS(icon)

        // 私有的初始化方法
        private method init() {
            // 初始化所有成员为0
            mainImage     = 0;
            shadowImage   = 0;
            cornerShade   = 0;
            cornerText    = 0;
            clickBtn      = 0;
            isResize = false;
            spRelative = 0;
            glowImage     = 0;

            // 动画相关
            glowAnim = 0;
            gd       = 0;

            // 尺寸初始化为0
            sizeX    = 0.04;
            sizeY    = 0.04;

            // 右下角配置
            cornerTextSize      = 2;
            cornerPadding       = ICON_PADDING_CORNER;

            // 右上角
            topRightShade   = 0;
            topRightText    = 0;
            topRightPadding = ICON_PADDING_CORNER;
        }

        // 普通创建方法
        static method create(integer parent) -> thistype {
            thistype this = allocate();
            this.init();
            this.parent = parent;
            isSimple    = false;

            // 创建必需组件
            mainImage = uiImage.create(parent)
                .setClip(true);
            mainImage.show(false);

            return this;
        }

        // 从现有UI创建图标(parent是后面创建东西的parent)
        static method fromExistingUI(uiImage existingImage,integer parent) -> thistype {
            thistype this = allocate();
            this.init();
            this.parent      = parent;
            isSimple         = true;
            spAnchor         = 0;
            spRelative       = 0;
            spRelativeAnchor = 0;
            spOffsetX        = 0;
            spOffsetY        = 0;

            // 绑定现有图片
            mainImage = existingImage;

            return this;
        }

        // 更新流光尺寸c
        private method updateGlowSize () {
            if (glowImage.isExist()) {
                if (isResize) {
                    glowImage.exReSize(sizeX * gd.scale, sizeY * gd.scale);
                } else {
                    glowImage.setSize(sizeX * gd.scale, sizeY * gd.scale);
                }
            }
        }

        // 加入流光效果
        method grow(growdata gd) -> thistype {
            if (!this.isExist()) {return this;}
            if (!glowImage.isExist()) {
                if (isSimple) {
                    glowImage = uiImage.create(uilayer.lv[1]); // 创建流光图片 -> 到最底层
                } else if (getPressFx() != 0) {
                    glowImage = uiImage.create(mainImage.ui);
                    getPressFx().setScaleFollower(glowImage.ui);
                    DzFrameSetIgnoreTrackEvents(glowImage.ui, true);
                } else {
                    glowImage = uiImage.create(this.parent);
                }
                glowImage.setPoint(ANCHOR_CENTER, mainImage.ui, ANCHOR_CENTER, 0, 0);
            }
            glowImage.show(true); // 显示流光
            if (gd != this.gd) {
                this.gd = gd;
            }
            // 始终重建动画，避免在翻页/重用槽位后出现停帧
            if (glowAnim.isExist()) { glowAnim.destroy(); glowAnim = 0; }
            glowAnim = baseanim.create(glowImage.ui);
            glowAnim.addSequ(gd.path, gd.max, gd.gap, true);
            this.updateGlowSize();
            return this;
        }

        // 取消流光
        method unGrow() -> thistype {
            if (!this.isExist()) {return this;}
            if (glowAnim.isExist()) {
                glowAnim.destroy();
                glowAnim = 0;
            }
            if (glowImage.isExist()) {
                if (getPressFx() != 0) {getPressFx().setScaleFollower(0);}
                glowImage.destroy();
                glowImage = 0;
            }
            return this;
        }

        // 普通图标不分配反馈实例，启用时才借用主图上的哈希项。
        method getPressFx() -> uiButtonPressFx {
            if (clickBtn == 0 || isSimple) {return 0;}
            return LoadInteger(HASH_UI, mainImage.ui, HASH_KEY_UI_ICON_PRESS_FX);
        }

        // 设置尺寸
        method setSize(real x, real y) -> thistype {
            if (!this.isExist()) {return this;}
            if (x <= 0 || y <= 0) {return this;}
            if (isResize) {
                mainImage.exReSize(x, y);
                if (getPressFx() != 0) {clickBtn.exReSize(x, y);}
            } else {
                mainImage.setSize(x, y);
                if (getPressFx() != 0) {clickBtn.setSize(x, y);}
            }
            sizeX = x;
            sizeY = y;
            this.updateGlowSize();
            return this;
        }

        method enableResize() -> thistype {
            if (!this.isExist()) {return this;}
            isResize = true;
            setSize(sizeX, sizeY);
            return this;
        }

        // 设置数字
        method setCornerText(string value) -> thistype {
            real padding;
            if (!this.isExist()) {return this;}

            // 如果value为null,隐藏cornerText和cornerShade
            if (value == null) {
                if (cornerText.isExist()) {
                    cornerText.show(false);
                    if (cornerShade.isExist()) {
                        cornerShade.show(false);
                    }
                }
                return this;
            }

            // 创建或更新cornerText
            if (!cornerText.isExist()) {
                padding = cornerPadding;
                if (isSimple) {
                    cornerShade = uiBorder.createCornerBorder(uilayer.lv[1]);
                } else if (getPressFx() != 0) {
                    cornerShade = uiBorder.createCornerBorder(mainImage.ui);
                } else {
                    cornerShade = uiBorder.createCornerBorder(this.parent);
                }
                cornerText = uiText.create(cornerShade.ui).setFontSize(cornerTextSize)
                    .setPoint(ANCHOR_BOTTOMRIGHT, mainImage.ui, ANCHOR_BOTTOMRIGHT, -padding, padding);
                cornerShade.setPoint(ANCHOR_TOPLEFT, cornerText.ui, ANCHOR_TOPLEFT, -padding, padding)
                    .setPoint(ANCHOR_BOTTOMRIGHT, cornerText.ui, ANCHOR_BOTTOMRIGHT, padding, -padding);
            }
            cornerText.setText(value);
            cornerText.show(true);
            cornerShade.show(true);
            return this;
        }

        // 设置右下角文字大小
        method setCornerTextSize(integer size) -> thistype {
            if (!this.isExist()) {return this;}
            this.cornerTextSize = size;
            if (cornerText.isExist()) {
                cornerText.setFontSize(size);
            }
            return this;
        }

        // 设置右下角文字的内边距
        method setCornerPadding(real padding) -> thistype {
            if (!this.isExist()) {return this;}
            this.cornerPadding = padding;
            // 如果已创建cornerText，需要重建以应用新的padding
            if (cornerText.isExist()) {
                cornerText.destroy();
                if (cornerShade.isExist()) {
                    cornerShade.destroy();
                    cornerShade = 0;
                }
                cornerText = 0;
            }
            return this;
        }

        // 设置右上角文字的内边距(独立于右下角)
        method setTopRightPadding(real padding) -> thistype {
            if (!this.isExist()) {return this;}
            this.topRightPadding = padding;
            // 如果已创建topRightText，需要重建以应用新的padding
            if (topRightText.isExist()) {
                topRightText.destroy();
                topRightShade.destroy();
                topRightText  = 0;
                topRightShade = 0;
            }
            return this;
        }

        // 设置右上角文字
        method setTopRightText(string value, integer fontSize) -> thistype {
            real padding;
            if (!this.isExist()) {return this;}

            // 如果value为null，隐藏组件
            if (value == null) {
                if (topRightText.isExist()) {
                    topRightText.show(false);
                    topRightShade.show(false);
                }
                return this;
            }

            // 懒加载创建
            if (!topRightText.isExist()) {
                padding = topRightPadding;
                if (isSimple) {
                    topRightShade = uiImage.create(uilayer.lv[1]);
                } else if (getPressFx() != 0) {
                    topRightShade = uiImage.create(mainImage.ui);
                } else {
                    topRightShade = uiImage.create(this.parent);
                }
                topRightShade.setTexture("UI\\Widgets\\EscMenu\\Human\\editbox-background.blp");

                topRightText = uiText.create(topRightShade.ui);
                topRightText.setPoint(ANCHOR_TOPRIGHT, mainImage.ui, ANCHOR_TOPRIGHT, -padding, -padding);

                topRightShade.setPoint(ANCHOR_TOPLEFT, topRightText.ui, ANCHOR_TOPLEFT, -padding, padding)
                    .setPoint(ANCHOR_BOTTOMRIGHT, topRightText.ui, ANCHOR_BOTTOMRIGHT, padding, -padding);
            }

            topRightText.setFontSize(fontSize)
                .setText(value)
                .show(true);
            topRightShade.show(true);

            return this;
        }

        // 设置图标暗遮罩
        method setShadow(boolean flag) -> thistype {
            if (!this.isExist()) {return this;}
            if (!shadowImage.isExist() && flag) {
                if (isSimple) {
                    shadowImage = uiImage.create(uilayer.lv[1]);
                } else {
                    shadowImage = uiImage.create(mainImage.ui);
                }
                shadowImage.setTexture("UI\\Widgets\\EscMenu\\Human\\editbox-background.blp")
                    .setAllPoint(mainImage.ui);
            }
            if (shadowImage.isExist()) {
                shadowImage.show(flag);
            }
            return this;
        }

        // 获取按钮,然后再在外面设按钮相关的事件
        method getClickBtn() -> uiBtn {
            if (!this.isExist()) {return 0;}
            if (!clickBtn.isExist()) {
                if (isSimple) { //原生
                    if (parent != 0) {
                        clickBtn = uiBtn.createSimple(parent)
                            .setAllPoint(mainImage.ui);
                    } else {
                        BJDebugMsg("parent is 0");
                    }
                } else { //非原生
                    clickBtn = uiBtn.create(mainImage.ui)
                        .setAllPoint(mainImage.ui);
                }
            }
            return clickBtn;
        }

        // 锚点移交或改为固定定位时，解除原帧的自适应重排。
        private static method detachResizePoint(integer frame) {
            rePointer ptr = LoadInteger(HASH_UI, frame, HASH_KEY_UI_EXTEND_REPOINTER);
            if (ptr != 0) {
                RemoveSavedInteger(HASH_UI, frame, HASH_KEY_UI_EXTEND_REPOINTER);
                ptr.destroy();
            }
        }

        // 普通图标可在定位前后开启。固定按钮接管外部锚点，所有缩放围绕其中心。
        method enablePressFx() -> thistype {
            boolean visible;
            uiButtonPressFx fx;
            rePointer ptr;
            if (!this.isExist() || isSimple || getPressFx() != 0) {return this;}
            visible = DzFrameIsVisible(mainImage.ui);
            if (clickBtn.isExist()) {
                clickBtn.clearPoint();
                DzFrameSetParent(clickBtn.ui, parent);
            } else {clickBtn = uiBtn.create(parent);}
            fx = uiButtonPressFx.bind(clickBtn.ui, mainImage.ui, 1.0, null, false);
            SaveInteger(HASH_UI, mainImage.ui, HASH_KEY_UI_ICON_PRESS_FX, fx);
            setSize(sizeX, sizeY);
            ptr = LoadInteger(HASH_UI, mainImage.ui, HASH_KEY_UI_EXTEND_REPOINTER);
            if (ptr != 0) {
                clickBtn.exRePoint(ptr.anchor, ptr.relative, ptr.relativeAnchor, ptr.offsetX, ptr.offsetY);
                thistype.detachResizePoint(mainImage.ui);
            } else if (spRelative != 0) {
                clickBtn.setPoint(spAnchor, spRelative, spRelativeAnchor, spOffsetX, spOffsetY);
            }
            mainImage.setClip(false).clearPoint().setPoint(ANCHOR_CENTER, clickBtn.ui, ANCHOR_CENTER, 0, 0);
            // 已先创建角标、流光时也要跟随后续缩放与显隐。
            if (cornerShade.isExist()) {DzFrameSetParent(cornerShade.ui, mainImage.ui);}
            if (topRightShade.isExist()) {DzFrameSetParent(topRightShade.ui, mainImage.ui);}
            if (glowImage.isExist()) {
                DzFrameSetParent(glowImage.ui, mainImage.ui);
                fx.setScaleFollower(glowImage.ui);
                DzFrameSetIgnoreTrackEvents(glowImage.ui, true);
            }
            DzFrameSetIgnoreTrackEvents(mainImage.ui, true);
            DzFrameSetPriority(clickBtn.ui, 2);
            clickBtn.show(visible);
            fx.setEnabled(visible);
            return this;
        }

        // 设置图标贴图
        method setTexture(string path) -> thistype {
            if (!this.isExist()) {return this;}
            mainImage.setTexture(path);
            return this;
        }

        // 设置位置(顺便存位置)
        // 原生的话1个点就行, 不要设太多点
        method setPoint (integer anchor, integer relative, integer relativeAnchor, real offsetX, real offsetY) -> thistype {
            if (!this.isExist()) {return this;}
            if (getPressFx() != 0) {
                // 切回固定锚点后，旧的自适应回调不能再重排按钮。
                thistype.detachResizePoint(clickBtn.ui);
                clickBtn.clearPoint().setPoint(anchor, relative, relativeAnchor, offsetX, offsetY);
            } else {
                if (isSimple) {mainImage.clearPoint();}
                mainImage.setPoint(anchor, relative, relativeAnchor, offsetX, offsetY);
                spAnchor = anchor; spRelative = relative; spRelativeAnchor = relativeAnchor;
                spOffsetX = offsetX; spOffsetY = offsetY;
            }
            return this;
        }

        // 动态位置（支持分辨率缩放），对外暴露 UIExtendResize 的 exRePoint
        method exRePoint (integer anchor, integer relative, integer relativeAnchor, real offsetX, real offsetY) -> thistype {
            if (!this.isExist()) {return this;}
            if (isSimple) {
                // 原生图标：清除旧锚点，再用 exRePoint 设置，并记录位置用于 show/hide
                mainImage.clearPoint()
                    .exRePoint(anchor,relative,relativeAnchor,offsetX,offsetY);
                this.spAnchor         = anchor;
                this.spRelative       = relative;
                this.spRelativeAnchor = relativeAnchor;
                this.spOffsetX        = offsetX;
                this.spOffsetY        = offsetY;
            } else if (getPressFx() != 0) {
                clickBtn.exRePoint(anchor, relative, relativeAnchor, offsetX, offsetY);
            } else {
                mainImage.exRePoint(anchor,relative,relativeAnchor,offsetX,offsetY);
            }
            return this;
        }

        // 显示/隐藏整个图标(Simple无效)
        method show(boolean flag) -> thistype {
            uiButtonPressFx fx;
            if (!this.isExist()) {return this;}
            if (isSimple) { //原生就移到屏幕外
                if (flag) { //显示
                    mainImage.clearPoint()
                        .setPoint(spAnchor,spRelative,spRelativeAnchor,spOffsetX,spOffsetY);
                } else { //隐藏
                    mainImage.clearPoint()
                        .setPoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, -0.8, 0.0);
                }
            } else { //非原生才能用这个函数
                fx = getPressFx();
                if (fx != 0) {fx.setEnabled(flag); clickBtn.show(flag);}
                mainImage.show(flag);
                if (glowImage.isExist()) {
                    glowImage.show(flag);
                }
            }
            return this;
        }

        method onDestroy() {
            uiButtonPressFx fx = getPressFx();
            if (fx != 0) {
                RemoveSavedInteger(HASH_UI, mainImage.ui, HASH_KEY_UI_ICON_PRESS_FX);
                fx.destroy();
            }
            if (glowAnim.isExist()) { glowAnim.destroy(); glowAnim = 0; }
            if (shadowImage.isExist()) { shadowImage.destroy(); shadowImage = 0; }
            if (cornerShade.isExist()) { cornerShade.destroy(); cornerShade = 0; }
            if (cornerText.isExist()) { cornerText.destroy(); cornerText = 0; }
            if (topRightShade.isExist()) { topRightShade.destroy(); topRightShade = 0; }
            if (topRightText.isExist()) { topRightText.destroy(); topRightText = 0; }
            if (clickBtn.isExist()) { clickBtn.destroy(); clickBtn = 0; }
            if (glowImage.isExist()) { glowImage.destroy(); glowImage = 0; }
            if (!isSimple && mainImage.isExist()) { mainImage.destroy(); mainImage = 0; } // ✅ 仅非Simple销毁
        }
    }
}

//! endzinc
#endif
