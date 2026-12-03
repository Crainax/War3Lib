#ifndef TooltipV2SkinIncluded
#define TooltipV2SkinIncluded
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/ui/tooltip/TooltipV2Theme.h"
//! zinc
//# dependency:resource/ui/tooltip-v2/card-top.blp
//# dependency:resource/ui/tooltip-v2/card-mid.blp
//# dependency:resource/ui/tooltip-v2/card-bottom.blp
//# dependency:resource/ui/tooltip-v2/title-left.blp
//# dependency:resource/ui/tooltip-v2/title-mid.blp
//# dependency:resource/ui/tooltip-v2/title-right.blp
library TooltipV2Skin requires UITocInit {
    // 本地渲染；父帧借用，三张切片自有。参数均为原生画布尺寸。
    public struct tooltipV2Skin {
        private static integer tile[];
        private boolean textured;
        private boolean lastCompact;
        private integer parent;
        static method create(integer owner) -> thistype {
            thistype this = allocate();
            integer i;
            if (this == 0) { return 0; }
            parent = owner; textured = false; lastCompact = false;
            for (0 <= i < 3) {
                tile[this*3+(i)] = DzCreateFrameByTagName("BACKDROP","TooltipV2Slice",owner,"",0);
                DzFrameSetIgnoreTrackEvents(tile[this*3+(i)],true);
                DzFrameSetPriority(tile[this*3+(i)],0);
            }
            return this;
        }
        method layout(boolean compact, real w, real h, real scale) {
            real px = TIPV2_PX;
            real bleed = 5*px;
            real x = -bleed*scale;
            real y = bleed;
            real first = 53*px;
            real middle = h-64*px;
            real last = 21*px;
            real length;
            string path;
            integer i;
            if (compact) { first = 19*px*scale; last = first; middle = w-28*px*scale; }
            middle = RMaxBJ(0.0001,middle);
            for (0 <= i < 3) {
                length = middle;
                if (i == 0) { length = first; } else if (i == 2) { length = last; }
                if (!textured || lastCompact != compact) {
                    if (compact) {
                        path = "title-mid";
                        if (i == 0) { path = "title-left"; } else if (i == 2) { path = "title-right"; }
                    } else {
                        path = "card-mid";
                        if (i == 0) { path = "card-top"; } else if (i == 2) { path = "card-bottom"; }
                    }
                    DzFrameSetTexture(tile[this*3+(i)],"ui\\tooltip-v2\\"+path+".blp",0);
                }
                DzFrameClearAllPoints(tile[this*3+(i)]);
                DzFrameSetPoint(tile[this*3+(i)],ANCHOR_TOPLEFT,parent,ANCHOR_TOPLEFT,x,y);
                if (compact) { DzFrameSetSize(tile[this*3+(i)],length,h+2*bleed); x += length; }
                else { DzFrameSetSize(tile[this*3+(i)],w+2*bleed*scale,length); y -= length; }
            }
            lastCompact = compact; textured = true;
        }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        method getTile(integer index) -> integer {
            if (index < 0 || index > 2) { return 0; }
            return tile[this*3+(index)];
        }
#endif
        method onDestroy() {
            integer i;
            for (0 <= i < 3) { DzDestroyFrame(tile[this*3+(i)]); tile[this*3+(i)] = 0; }
            parent = 0;
        }
    }
}
//! endzinc
#endif
