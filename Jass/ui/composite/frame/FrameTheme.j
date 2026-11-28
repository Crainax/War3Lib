#ifndef FrameThemeIncluded
#define FrameThemeIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:map/fonts/YaHeiBold.ttf
library FrameTheme requires UIText {
    // 同系列组件共用字体和贴图路径；组件素材依赖留在各自文件。
    public constant real FRAME_OUTLINE_CORNER = 0.010;
    public constant real FRAME_GLOW_MARGIN = 0.0050;
    public constant real FRAME_ARROW_SIZE = 0.018;
    public constant real FRAME_ARROW_GAP = 0.0015;
    public constant real FRAME_EDIT_CORNER = 0.0075;
    public constant real FRAME_EDIT_FOCUS_HEIGHT = 0.0028;
    public constant real FRAME_EDIT_PADDING = 0.008;
    public constant real FRAME_RAIL_WIDTH = 0.0058;
    public function FramePrefix(string name) -> string { return "ui\\frame\\" + name; }
    public function FrameTexture(string name) -> string {
        return "ui\\frame\\" + name + ".blp";
    }
    public function FrameFont(uiText label, real size) {
        DzFrameSetFont(label.ui,"fonts\\YaHeiBold.ttf",size,0);
    }
    // 保留旧字体入口，便于现有页面迁移。
    public function AdaptiveFrameFont(uiText label, real size) { FrameFont(label,size); }
}
//! endzinc
#endif
