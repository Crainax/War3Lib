#ifndef FrameScrollbarIncluded
#define FrameScrollbarIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:resource/ui/frame/rail.blp
//# dependency:resource/ui/frame/thumb.blp
library FrameScrollbar requires FrameCoordinates, FrameTheme, UIImage, UIButton, UIHashTable, Hardware, UIExtendEvent, UIExtendResize {
    private constant real HIT_WIDTH = RMaxBJ(0.015,FRAME_RAIL_WIDTH+0.008);
    public struct frameScrollbar {
        uiImage root;
        private uiImage rail;
        private uiImage thumb;
        private uiBtn hit;
        private boolean vertical;
        private real length;
        real thumbRatio;
        private real travel;
        private real minimum;
        private real maximum;
        real value;
        real ratio;
        uiEvent changed;
        private static thistype dragging = 0;
        private static real startMouse;
        private static real startRatio;
        // 返回包含轨道、滑块与命中区的根帧。
        method getRoot() -> uiImage { return root; }
        // 本地动效在按住滑块的第一帧就让出控制权，无需等到 value 变化。
        method isDragging() -> boolean { return dragging == this && this != 0; }
        // 使用自适应坐标相对指定帧定位。
        method setPoint(integer anchor, integer relative, integer target, real x, real y) -> thistype {
            root.exRePoint(anchor,relative,target,x,y);
            return this;
        }
        // 隐藏时结束当前拖动，重新显示后需再次按下。
        method show(boolean visible) -> thistype {
            if (!visible && dragging == this) { dragging = 0; }
            root.show(visible);
            return this;
        }
        private method axis() -> real {
            if (vertical) { return -hardware.getMouseY(); }
            return hardware.getMouseX() / GetResizeRate();
        }
        method setValue(real v) -> thistype {
            real before = value;
            value = RMaxBJ(minimum,RMinBJ(maximum,v));
            ratio = 0;
            if (maximum > minimum) { ratio = (value-minimum)/(maximum-minimum); }
            if (vertical) { thumb.exRePoint(ANCHOR_TOP,rail.ui,ANCHOR_TOP,0,-travel * ratio); }
            else { thumb.exRePoint(ANCHOR_LEFT,rail.ui,ANCHOR_LEFT,travel * ratio,0); }
            if (before != value && changed != 0) { changed.evaluate(this); }
            return this;
        }
        method setRatio(real r) -> thistype { return this.setValue(minimum+r*(maximum-minimum)); }
        method setRange(real low, real high) -> thistype {
            minimum = low;
            maximum = RMaxBJ(low,high);
            return this.setValue(value);
        }
        method setLength(real amount) -> thistype {
            length = RMaxBJ(0.008,amount);
            travel = length*(1-thumbRatio);
            if (dragging == this) { dragging = 0; }
            if (vertical) {
                root.exReSize(HIT_WIDTH,length);
                rail.exReSize(FRAME_RAIL_WIDTH,length);
                thumb.exReSize(FRAME_RAIL_WIDTH,length*thumbRatio);
            } else {
                root.exReSize(length,HIT_WIDTH);
                rail.exReSize(length,FRAME_RAIL_WIDTH);
                thumb.exReSize(length*thumbRatio,FRAME_RAIL_WIDTH);
            }
            return this.setValue(value);
        }
        method setThumbRatio(real fraction) -> thistype {
            thumbRatio = RLimit(fraction,0.1,1.0);
            return this.setLength(length);
        }
        private method press(real mouse) {
            real pos;
            real first = travel * ratio;
            if (travel <= 0) { dragging = 0; return; }
            if (vertical) { pos = mouse + frameCoordinates.centerCoordinate(root.ui,false) + length*0.5; }
            else { pos = mouse - frameCoordinates.centerCoordinate(root.ui,true)/GetResizeRate() + length*0.5; }
            dragging = this;
            startMouse = mouse;
            startRatio = ratio;
            if (pos < first || pos > first + length*thumbRatio) {
                startRatio = RLimit((pos-length*thumbRatio*0.5)/travel,0,1);
                this.setRatio(startRatio);
            }
        }
        private method move(real mouse) {
            if (dragging == this && travel > 0) { this.setRatio(startRatio+(mouse-startMouse)/travel); }
        }
        #if (CURRENT_BUILD_VERSION == VERSION_UNITTEST)
        method testPress(real mouse) { this.press(mouse); }
        static method testRelease() { dragging = 0; }
        method testMove(real mouse) { this.move(mouse); }
        #endif
        static method create(integer parent, boolean upright, real amount) -> thistype {
            thistype this = allocate();
            root = uiImage.create(parent).setTexture(UI_STRING_PATH_BLANK);
            frameCoordinates.calibrate(root.ui);
            rail = uiImage.create(root.ui).setTexture(FrameTexture("rail")).setPoint(ANCHOR_CENTER,root.ui,ANCHOR_CENTER,0,0);
            thumb = uiImage.create(root.ui).setTexture(FrameTexture("thumb"));
            hit = uiBtn.createBlank(root.ui).setAllPoint(root.ui);
            uiHashTable(hit.ui).eventdata.bind(this);
            hit.exLeftDown(function(integer frame) {
                thistype bar = uiHashTable(frame).eventdata.get();
                bar.press(bar.axis());
            });
            vertical = upright;
            thumbRatio = 0.25;
            value = 0;
            minimum = 0;
            maximum = 1;
            changed = 0;
            return this.setLength(amount);
        }
        static method onInit() {
            hardware.regMoveEvent(function() {
                if (dragging != 0 && !DzFrameIsVisible(dragging.root.ui)) { dragging = 0; }
                if (dragging != 0) { dragging.move(dragging.axis()); }
            });
            hardware.regLeftUpEvent(function() { dragging = 0; });
        }
        method onDestroy() {
            if (dragging == this) { dragging = 0; }
            hit.destroy();
            thumb.destroy();
            rail.destroy();
            root.destroy();
        }
    }
}
//! endzinc
#endif
