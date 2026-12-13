#ifndef UISliceButtonIncluded
#define UISliceButtonIncluded
#include "Crainax/ui/constants/UIConstants.j"
//# dependency:map/fonts/YaHeiBold.ttf
//# dependency:resource/ui/xlimon_selector/action-left-idle.blp
//# dependency:resource/ui/xlimon_selector/action-left-hover.blp
//# dependency:resource/ui/xlimon_selector/action-left-pressed.blp
//# dependency:resource/ui/xlimon_selector/action-mid-idle.blp
//# dependency:resource/ui/xlimon_selector/action-mid-hover.blp
//# dependency:resource/ui/xlimon_selector/action-mid-pressed.blp
//# dependency:resource/ui/xlimon_selector/action-right-idle.blp
//# dependency:resource/ui/xlimon_selector/action-right-hover.blp
//# dependency:resource/ui/xlimon_selector/action-right-pressed.blp

//! zinc
// 本地水平三切按钮。外部通过 hit 定位、拖动和绑定事件，组件统一持有并释放各帧。
library UISliceButton requires UIButtonPressFx, UIButton, UIImage, UIText, UIExtendResize {
    public struct uiSliceButton {
        uiBtn hit;
        private uiImage face;
        private uiImage left;
        private uiImage middle;
        private uiImage right;
        private uiText label;
        private uiButtonPressFx fx;

        // 三片共享状态与视觉根，只让中段承担宽度变化。
        static method paint(integer id, string state) {
            thistype this = id;
            left.setTexture("ui\\xlimon_selector\\action-left-" + state + ".blp");
            middle.setTexture("ui\\xlimon_selector\\action-mid-" + state + ".blp");
            right.setTexture("ui\\xlimon_selector\\action-right-" + state + ".blp");
        }

        method setText(string text) -> thistype {
            label.setText(text);
            return this;
        }

        method getText() -> string {
            return DzFrameGetText(label.ui);
        }

        method show(boolean visible) -> thistype {
            fx.setEnabled(visible);
            face.show(visible);
            hit.show(visible);
            return this;
        }

        // 尺寸使用与 exReSize 相同的逻辑坐标，左右帽的原画比例为 26:52。
        static method create(integer parent, real width, real height, string text) -> thistype {
            real cap = RMinBJ(height * 0.5, width * 0.45);
            thistype this = allocate();
            hit = uiBtn.createBlank(parent).exReSize(width, height);
            face = uiImage.create(parent).exReSize(width, height)
                .setPoint(ANCHOR_CENTER, hit.ui, ANCHOR_CENTER, 0, 0);
            left = uiImage.create(face.ui).exReSize(cap, height)
                .setPoint(ANCHOR_LEFT, face.ui, ANCHOR_LEFT, 0, 0);
            right = uiImage.create(face.ui).exReSize(cap, height)
                .setPoint(ANCHOR_RIGHT, face.ui, ANCHOR_RIGHT, 0, 0);
            middle = uiImage.create(face.ui)
                .setPoint(ANCHOR_TOPLEFT, left.ui, ANCHOR_TOPRIGHT, 0, 0)
                .setPoint(ANCHOR_BOTTOMRIGHT, right.ui, ANCHOR_BOTTOMLEFT, 0, 0);
            label = uiText.create(face.ui).setAlign(4).setAllPoint(face.ui);
            DzFrameSetFont(label.ui, "fonts\\YaHeiBold.ttf", RMinBJ(0.011, height * 0.36), 0);
            DzFrameSetIgnoreTrackEvents(face.ui, true);
            DzFrameSetIgnoreTrackEvents(left.ui, true);
            DzFrameSetIgnoreTrackEvents(middle.ui, true);
            DzFrameSetIgnoreTrackEvents(right.ui, true);
            DzFrameSetIgnoreTrackEvents(label.ui, true);
            DzFrameSetPriority(label.ui, 1);
            DzFrameSetPriority(face.ui, 1);
            DzFrameSetPriority(hit.ui, 2);
            fx = uiButtonPressFx.bind(hit.ui, face.ui, 1.0, null, true);
            fx.setPainter(this, pressSkinEvent.uiSliceButton.paint);
            return setText(text);
        }

        method onDestroy() {
            fx.destroy();
            label.destroy();
            middle.destroy(); right.destroy(); left.destroy();
            face.destroy(); hit.destroy();
        }
    }
}
//! endzinc
#endif
