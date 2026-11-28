#ifndef FrameTabButtonIncluded
#define FrameTabButtonIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:resource/ui/frame/tab-idle0.blp
//# dependency:resource/ui/frame/tab-idle1.blp
//# dependency:resource/ui/frame/tab-idle2.blp
//# dependency:resource/ui/frame/tab-hover0.blp
//# dependency:resource/ui/frame/tab-hover1.blp
//# dependency:resource/ui/frame/tab-hover2.blp
//# dependency:resource/ui/frame/tab-pressed0.blp
//# dependency:resource/ui/frame/tab-pressed1.blp
//# dependency:resource/ui/frame/tab-pressed2.blp
//# dependency:resource/ui/frame/tab-disabled0.blp
//# dependency:resource/ui/frame/tab-disabled1.blp
//# dependency:resource/ui/frame/tab-disabled2.blp
//# dependency:resource/ui/frame/arrow-left.blp
//# dependency:resource/ui/frame/arrow-right.blp
//# dependency:resource/ui/frame/arrow-top.blp
//# dependency:resource/ui/frame/arrow-bottom.blp
library FrameTabButton requires FrameButton, FrameStateOutline {
    private function repaintTab(integer id) { frameTabButton.repaint(id); }
    private function resizeTab(integer id) { frameTabButton.resize(id); }
    public struct frameTabButton {
        frameButton baseButton;
        frameStateOutline outline;
        uiImage arrow;
        boolean selected;
        string indicatorSide;
        private static thistype owner[];
        method getRoot() -> uiImage { return baseButton.getRoot(); }
        method setPoint(integer anchor, integer relative, integer target, real x, real y) -> thistype { baseButton.setPoint(anchor,relative,target,x,y); return this; }
        method show(boolean visible) -> thistype { baseButton.show(visible); return this; }
        method setText(string caption) -> thistype { baseButton.setText(caption); return this; }
        method setSize(real w, real h) -> thistype { baseButton.setSize(w,h); return this; }
        method setEnabled(boolean enable) -> thistype { baseButton.setEnabled(enable); return this; }
        method setIcon(string path) -> thistype { baseButton.setIcon(path); return this; }
        method refresh() {
            string state = baseButton.getStyle();
            boolean active = selected && state != "disabled";
            arrow.show(active);
            if (active) { outline.setState("selected"); }
            else if (state == "hover") { outline.setState("hover"); }
            else { outline.setState("idle"); }
        }
        static method repaint(integer id) { thistype tab = owner[id]; tab.refresh(); }
        static method resize(integer id) {
            thistype tab = owner[id];
            tab.outline.setSize(tab.baseButton.getWidth(),tab.baseButton.getHeight());
        }
        method setSelected(boolean active) -> thistype { selected = active; this.refresh(); return this; }
        method setIndicatorSide(string side) -> thistype {
            integer edge = ANCHOR_RIGHT;
            real x = FRAME_ARROW_GAP;
            real y = 0;
            if (side == "left") { edge = ANCHOR_LEFT; x = -x; }
            else if (side == "top") { edge = ANCHOR_TOP; x = 0; y = FRAME_ARROW_GAP; }
            else if (side == "bottom") { edge = ANCHOR_BOTTOM; x = 0; y = -FRAME_ARROW_GAP; }
            indicatorSide = side;
            arrow.setTexture(FrameTexture("arrow-" + side)).exRePoint(8-edge,baseButton.getRoot().ui,edge,x,y);
            return this;
        }
        static method create(integer parent, string caption, real w, real h, string side) -> thistype {
            thistype this = allocate();
            baseButton = frameButton.create(parent,caption,w);
            baseButton.setSize(w,h).setSkinPrefix("tab-");
            owner[baseButton] = this;
            outline = frameStateOutline.create(baseButton.getRoot().ui,w,h);
            arrow = uiImage.create(baseButton.getRoot().ui).exReSize(FRAME_ARROW_SIZE,FRAME_ARROW_SIZE);
            baseButton.styleChanged = uiEvent.repaintTab;
            baseButton.sizeChanged = uiEvent.resizeTab;
            this.setIndicatorSide(side);
            return this.setSelected(false);
        }
        method onDestroy() {
            owner[baseButton] = 0;
            baseButton.styleChanged = 0;
            baseButton.sizeChanged = 0;
            arrow.destroy();
            outline.destroy();
            baseButton.destroy();
            baseButton = 0;
            arrow = 0;
            outline = 0;
            indicatorSide = null;
            selected = false;
        }
    }
}
//! endzinc
#endif
