#ifndef FrameStateOutlineIncluded
#define FrameStateOutlineIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:resource/ui/frame/outline-hover0.blp
//# dependency:resource/ui/frame/outline-hover1.blp
//# dependency:resource/ui/frame/outline-hover2.blp
//# dependency:resource/ui/frame/outline-hover3.blp
//# dependency:resource/ui/frame/outline-hover5.blp
//# dependency:resource/ui/frame/outline-hover6.blp
//# dependency:resource/ui/frame/outline-hover7.blp
//# dependency:resource/ui/frame/outline-hover8.blp
//# dependency:resource/ui/frame/outline-selected0.blp
//# dependency:resource/ui/frame/outline-selected1.blp
//# dependency:resource/ui/frame/outline-selected2.blp
//# dependency:resource/ui/frame/outline-selected3.blp
//# dependency:resource/ui/frame/outline-selected5.blp
//# dependency:resource/ui/frame/outline-selected6.blp
//# dependency:resource/ui/frame/outline-selected7.blp
//# dependency:resource/ui/frame/outline-selected8.blp
library FrameStateOutline requires FrameTheme, FrameNineSlice {
    public struct frameStateOutline {
        private frameNineSlice skin;
        private string state;
        method getRoot() -> uiImage { return skin.root; }
        method setSize(real w, real h) -> thistype {
            skin.setSize(w + 2 * FRAME_GLOW_MARGIN,h + 2 * FRAME_GLOW_MARGIN);
            return this;
        }
        method setState(string value) -> thistype {
            if (state != value) {
                state = value;
                if (value != "idle") { skin.setTexturePrefix(FramePrefix("outline-" + value)); }
                skin.show(value != "idle");
            }
            return this;
        }
        static method create(integer parent, real w, real h) -> thistype {
            thistype this = allocate();
            state = "idle";
            skin = frameNineSlice.create(parent,FramePrefix("outline-hover"),FRAME_OUTLINE_CORNER,false,w,h);
            skin.show(false);
            skin.setPoint(ANCHOR_CENTER,parent,ANCHOR_CENTER,0,0);
            return this.setSize(w,h);
        }
        method onDestroy() { skin.destroy(); skin = 0; state = null; }
    }
}
//! endzinc
#endif
