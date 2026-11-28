#ifndef FrameCoordinatesIncluded
#define FrameCoordinatesIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
library FrameCoordinates requires UIExtendResize, UIHashTable {
    public struct frameCoordinates [] {
        private static integer screenLayout = 0;
        // exRePoint 保存真实相对框架。原生读取返回布局对象，不能用作 frame 句柄。
        // 原生锚点仅支持相对 GameUI 或直接父帧；相对兄弟帧请使用 exRePoint。
        static method centerCoordinate(integer frame, boolean horizontal) -> real {
            integer wanted = ANCHOR_CENTER;
            integer anchor;
            integer nextAnchor;
            integer relative;
            integer layout;
            rePointer ptr;
            real value = 0;
            real span;
            real offset;
            integer depth = 0;
            while (frame != 0 && depth < 128) {
                depth += 1;
                if (frame == DzGetGameUI()) {
                    if (horizontal) { return value + ModuloInteger(wanted,3)*0.4; }
                    return value + (2 - wanted/3)*0.3;
                }
                ptr = LoadInteger(HASH_UI,frame,HASH_KEY_UI_EXTEND_REPOINTER);
                if (ptr != 0) {
                    anchor = ptr.anchor;
                    relative = ptr.relative;
                    nextAnchor = ptr.relativeAnchor;
                    offset = ptr.offsetY;
                    if (horizontal) { offset = ptr.offsetX * GetResizeRate(); }
                } else {
                    anchor = 0;
                    while (anchor <= 8 && !DzFrameGetPointValid(frame,anchor)) { anchor += 1; }
                    if (anchor > 8) { break; }
                    layout = DzFrameGetPointRelative(frame,anchor);
                    nextAnchor = DzFrameGetPointRelativePoint(frame,anchor);
                    relative = 0;
                    if (layout == screenLayout) { relative = DzGetGameUI(); }
                    else if (layout != 0) { relative = DzFrameGetParent(frame); }
                    offset = DzFrameGetPointY(frame,anchor);
                    if (horizontal) { offset = DzFrameGetPointX(frame,anchor); }
                }
                if (horizontal) {
                    span = DzFrameGetWidth(frame);
                    value += offset + (ModuloInteger(wanted,3)-ModuloInteger(anchor,3))*span*0.5;
                } else {
                    span = DzFrameGetHeight(frame);
                    value += offset + (anchor/3-wanted/3)*span*0.5;
                }
                frame = relative;
                wanted = nextAnchor;
            }
            return value;
        }
        // 只使用调用方尚未定位的自有子帧校准屏幕布局句柄。
        static method calibrate(integer frame) {
            if (screenLayout == 0) {
                DzFrameSetPoint(frame,ANCHOR_CENTER,DzGetGameUI(),ANCHOR_CENTER,0,0);
                screenLayout = DzFrameGetPointRelative(frame,ANCHOR_CENTER);
                DzFrameClearAllPoints(frame);
            }
        }
    }
}
//! endzinc
#endif
