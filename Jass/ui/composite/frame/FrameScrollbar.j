#ifndef FrameScrollbarIncluded
#define FrameScrollbarIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:resource/ui/frame/rail.blp
//# dependency:resource/ui/frame/thumb.blp
// 本地滚动条。滚轮与空白滑轨共用临界阻尼动画，抓住滑块后立即跟手。
// 全端预建一个 20ms 时钟，仅推进本地活动链。changed 回调可销毁实例或重新设定目标。
library FrameScrollbar requires FrameCoordinates, FrameTheme, UIImage, UIButton, UIHashTable, Hardware, UIExtendEvent, UIExtendResize, UISmoothAnim, UIAnimTimer {
    private constant real HIT_WIDTH = RMaxBJ(0.015,FRAME_RAIL_WIDTH+0.008); // 轨道横截面的命中宽度

    public struct frameScrollbar {
        private static thistype dragging = 0;  // 当前抓取的滚动条
        private static real startMouse;        // 抓取时的轴向坐标
        private static real startRatio;        // 抓取时的显示比例
        private static uianim ticker;          // 所有滚动条共用的异步时钟
        private static thistype animFirst = 0; // 本地动画链首
        private static thistype after = 0;     // 下一个待步进节点，回调摘链时同步跳过

        uiImage root;                 // 轨道、滑块与命中区的根帧
        private uiImage rail;         // 轨道底图
        private uiImage thumb;        // 可拖动的滑块
        private uiBtn hit;            // 覆盖整条轨道的固定命中区
        private boolean vertical;     // 纵向向下递增，横向向右递增
        private real length;          // 轨道逻辑长度
        real thumbRatio;              // 滑块占轨道长度的比例
        private real travel;          // 滑块可移动距离
        private real minimum;         // 取值下界
        private real maximum;         // 取值上界
        real value;                   // 当前显示值
        real ratio;                   // 当前显示比例
        uiEvent changed;              // 显示值改变后传入本实例
        boolean smooth;               // 空白滑轨与相对滚动是否平滑
        real smoothTime;              // 临界阻尼响应时间，单位秒
        real targetValue;             // 连续滚动累加的目标值
        real velocity;                // 当前动画速度
        private boolean animating;    // 是否在动画链中
        private thistype animPrev;    // 前一个活动节点
        private thistype animNext;    // 后一个活动节点

        // 借用根帧供宿主定位。
        method getRoot() -> uiImage { return root; }

        // 按住滑块但尚未移动时也算拖动。
        method isDragging() -> boolean { return dragging == this && this != 0; }

        // 最后一次改变通知前已退出动画链。
        method isAnimating() -> boolean { return animating; }

        // 随宽屏布局更新根帧锚点。
        method setPoint(integer anchor, integer relative, integer target, real x, real y) -> thistype {
            root.exRePoint(anchor,relative,target,x,y);
            return this;
        }

        // 摘链并停在当前位置。回调可能同时移除本轮尚未推进的节点。
        method stopAnimation() -> thistype {
            if (animating) {
                if (after == this) { after = animNext; }
                if (animPrev != 0) { animPrev.animNext = animNext; }
                else { animFirst = animNext; }
                if (animNext != 0) { animNext.animPrev = animPrev; }
                animPrev = 0; animNext = 0; animating = false;
                if (animFirst == 0) { ticker.unreg(); }
            }
            velocity = 0; targetValue = value;
            return this;
        }

        // 非正时长保留原设置，关闭平滑时不跳到旧目标。
        method setSmooth(boolean enabled, real duration) -> thistype {
            smooth = enabled;
            if (duration > 0) { smoothTime = duration; }
            if (!enabled) { this.stopAnimation(); }
            return this;
        }

        // 隐藏时释放拖动和动画，重新显示后不续播。
        method show(boolean visible) -> thistype {
            if (!visible) {
                if (dragging == this) { dragging = 0; }
                this.stopAnimation();
            }
            root.show(visible);
            return this;
        }

        // 将已夹紧的值换算为比例，零跨度固定在起点。
        private method ratioOf(real v) -> real {
            if (maximum <= minimum) { return 0.0; }
            return (v-minimum)/(maximum-minimum);
        }

        // 按当前范围换算目标比例。
        method getTargetRatio() -> real { return this.ratioOf(targetValue); }

        // 只按当前显示比例定位，重排尺寸时保留动画目标。
        private method placeThumb() {
            if (vertical) { thumb.exRePoint(ANCHOR_TOP,rail.ui,ANCHOR_TOP,0,-travel * ratio); }
            else { thumb.exRePoint(ANCHOR_LEFT,rail.ui,ANCHOR_LEFT,travel * ratio,0); }
        }

        // 先提交显示状态再通知，回调返回后不得继续写入本实例。
        private method display(real v) -> thistype {
            boolean notify = v != value;
            real r = this.ratioOf(v);
            if (!notify && ratio == r) { return this; }
            value = v; ratio = r;
            if (!animating) { targetValue = v; }
            this.placeThumb();
            if (notify && changed != 0) { changed.evaluate(this); }
            return this;
        }

        // 立即定位，即使值不变也清除原动画。
        method setValue(real v) -> thistype {
            v = RLimit(v,minimum,maximum);
            this.stopAnimation();
            return this.display(v);
        }

        // 按比例立即定位，供滑块拖动使用。
        method setRatio(real r) -> thistype { return this.setValue(minimum+r*(maximum-minimum)); }

        // 显示值与目标分别夹紧，仍有距离时保留速度和动画。
        method setRange(real low, real high) -> thistype {
            real v;
            minimum = low; maximum = RMaxBJ(low,high);
            v = RLimit(value,minimum,maximum);
            targetValue = RLimit(targetValue,minimum,maximum);
            if (v == targetValue) { this.stopAnimation(); }
            return this.display(v);
        }

        // 仅首条动画注册时钟，连续输入只更新目标。
        method scrollTo(real v) -> thistype {
            v = RLimit(v,minimum,maximum);
            if (!smooth || travel <= 0 || v == value || !DzFrameIsVisible(root.ui)) { return this.setValue(v); }
            targetValue = v;
            if (!animating) {
                animPrev = 0; animNext = animFirst;
                if (animNext != 0) { animNext.animPrev = this; }
                animFirst = this; animating = true;
                if (animNext == 0) { ticker.reg(); }
            }
            return this;
        }

        // 按比例指定平滑目标。
        method scrollToRatio(real r) -> thistype { return this.scrollTo(minimum+r*(maximum-minimum)); }

        // 从目标值累加，保留尚未显示的滚轮步数。
        method scrollBy(real delta) -> thistype { return this.scrollTo(targetValue+delta); }

        // 触壁时清除向外的速度，单精度停滞仅在接近目标时归位。
        private method step() {
            real nextVal;
            real span = maximum-minimum;
            if (this.isDragging() || !DzFrameIsVisible(root.ui)) { this.stopAnimation(); return; }
            uiSmooth.dampStep(value,targetValue,velocity,smoothTime,0.02);
            nextVal = RLimit(uiSmooth.dampValue, minimum, maximum);
            velocity = uiSmooth.dampVelocity;
            if ((nextVal == minimum && velocity < 0) || (nextVal == maximum && velocity > 0)) {
                velocity = 0;
            }
            if ((nextVal == value && RAbsBJ(targetValue - nextVal) <= RMaxBJ(0.001, span * 0.01)) ||
                (RAbsBJ(targetValue - nextVal) <= RMaxBJ(0.000001, span * 0.0001) &&
                 RAbsBJ(velocity) <= RMaxBJ(0.00001, span * 0.001))) {
                this.setValue(targetValue);
            } else { this.display(nextVal); }
        }

        // 长度改变后重排滑块，行程耗尽时取消动画。
        method setLength(real amount) -> thistype {
            length = RMaxBJ(0.008,amount);
            travel = length*(1-thumbRatio);
            if (dragging == this) { dragging = 0; }
            if (travel <= 0) { this.stopAnimation(); }
            if (vertical) {
                root.exReSize(HIT_WIDTH,length);
                rail.exReSize(FRAME_RAIL_WIDTH,length);
                thumb.exReSize(FRAME_RAIL_WIDTH,length*thumbRatio);
            } else {
                root.exReSize(length,HIT_WIDTH);
                rail.exReSize(length,FRAME_RAIL_WIDTH);
                thumb.exReSize(length*thumbRatio,FRAME_RAIL_WIDTH);
            }
            this.placeThumb();
            return this;
        }

        // 限制滑块最小占比并重算行程。
        method setThumbRatio(real fraction) -> thistype {
            thumbRatio = RLimit(fraction,0.1,1.0);
            return this.setLength(length);
        }

        // 沿滚动方向读取指针坐标，横向还原逻辑单位。
        private method axis() -> real {
            if (vertical) { return -hardware.getMouseY(); }
            return hardware.getMouseX() / GetResizeRate();
        }

        // 点空轨让滑块中心移向鼠标，抓住滑块则原地停止并保留抓取偏移。
        private method press(real mouse) {
            real pos;
            real first = travel * ratio;
            real r;
            if (travel <= 0) { return; }
            if (vertical) { pos = mouse + frameCoordinates.centerCoordinate(root.ui,false) + length*0.5; }
            else { pos = mouse - frameCoordinates.centerCoordinate(root.ui,true)/GetResizeRate() + length*0.5; }
            if (pos < first || pos > first + length*thumbRatio) {
                r = RLimit((pos-length*thumbRatio*0.5)/travel,0,1);
                if (smooth) {
                    dragging = 0;
                    this.scrollToRatio(r);
                } else {
                    dragging = this; startMouse = mouse; startRatio = r;
                    this.setRatio(r);
                }
                return;
            }
            this.stopAnimation();
            dragging = this; startMouse = mouse; startRatio = ratio;
        }

        // 拖动按抓取时的比例即时跟随。
        private method move(real mouse) {
            if (dragging == this && travel > 0) { this.setRatio(startRatio+(mouse-startMouse)/travel); }
        }

        #if (CURRENT_BUILD_VERSION == VERSION_UNITTEST)
        // 模拟沿轴按下。
        method testPress(real mouse) { this.press(mouse); }
        // 模拟全局松开。
        static method testRelease() { dragging = 0; }
        // 模拟沿轴拖动。
        method testMove(real mouse) { this.move(mouse); }
        // 单步推进本实例，空闲时不触发通知。
        method testStep() { if (animating) { this.step(); } }
        #endif

        // 建立本地控件，复用实例时恢复默认平滑参数和空链状态。
        static method create(integer parent, boolean upright, real amount) -> thistype {
            thistype this = allocate();
            root = uiImage.create(parent).setTexture(UI_STRING_PATH_BLANK);
            frameCoordinates.calibrate(root.ui);
            rail = uiImage.create(root.ui).setTexture(FrameTexture("rail")).setPoint(ANCHOR_CENTER,root.ui,ANCHOR_CENTER,0,0);
            thumb = uiImage.create(root.ui).setTexture(FrameTexture("thumb"));
            hit = uiBtn.createBlank(root.ui).setAllPoint(root.ui);
            uiHashTable(hit.ui).eventdata.bind(this);
            hit.exLeftDown(uiEvent.ScrollbarPress);
            vertical = upright;
            thumbRatio = 0.25;
            minimum = 0; maximum = 1;
            value = 0; ratio = 0;
            smooth = true; smoothTime = 0.11;
            targetValue = 0; velocity = 0;
            animating = false; animPrev = 0; animNext = 0;
            changed = 0;
            return this.setLength(amount);
        }

        // 全端同步预建时钟与监听，本地步进前记下后继，允许回调销毁或重启动画。
        static method onInit() {
            ticker = uianim.create(function() {
                thistype cur = animFirst;
                while (cur != 0) {
                    after = cur.animNext;
                    cur.step();
                    cur = after;
                }
            });
            // 拖动时动画时钟已停止，需在渲染回调里检查窗口外松手造成的失焦。
            hardware.regUpdateEvent(function() {
                if (dragging != 0 && !DzIsWindowActive()) { dragging = 0; }
            });
            hardware.regMoveEvent(function() {
                if (dragging != 0 && (!DzIsWindowActive() || !DzFrameIsVisible(dragging.root.ui))) { dragging = 0; }
                if (dragging != 0) { dragging.move(dragging.axis()); }
            });
            hardware.regLeftUpEvent(function() { dragging = 0; });
        }

        // 先解除输入和时钟引用，再从子帧到根帧释放。
        method onDestroy() {
            if (dragging == this) { dragging = 0; }
            this.stopAnimation();
            changed = 0;
            hit.destroy(); hit = 0;
            thumb.destroy(); thumb = 0;
            rail.destroy(); rail = 0;
            root.destroy(); root = 0;
        }
    }

    // 滑轨按下回调，由固定命中区找回滚动条实例。
    private function ScrollbarPress(integer frame) {
        frameScrollbar bar = uiHashTable(frame).eventdata.get();
        bar.press(bar.axis());
    }
}
//! endzinc
#endif
