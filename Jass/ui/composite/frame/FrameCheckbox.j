// 自适应勾选框。输入、按压反馈与 changed 通知只在本地域执行，不写入同步玩法状态。
#ifndef FrameCheckboxIncluded
#define FrameCheckboxIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:resource/ui/frame/icon-hover-glow.blp
//# dependency:resource/ui/frame/check-off.blp
//# dependency:resource/ui/frame/check-on.blp
//# dependency:resource/ui/frame/check-locked.blp
//# dependency:resource/ui/frame/check-locked-on.blp
library FrameCheckbox requires FrameTheme, UIImage, UIExtendResize, UIButton, UIExtendEvent, UIText, UIHashTable, UIButtonPressFx, Music {
    public struct frameCheckbox {
        uiBtn root;
        private real width;
        boolean checked;
        boolean enabled;
        private uiImage mark;
        private uiText label;
        private uiImage glow;
        private uiButtonPressFx feedback;
        private boolean hovered;
        private boolean pressed;
        private boolean shown;
        private integer labelAlpha;
        uiEvent changed; // 本地事件，参数是复选框实例。
        method getRoot() -> uiBtn { return root; }
        method getWidth() -> real { return width; }
        method getHeight() -> real { return 0.022; }
        method setPoint(integer anchor, integer relative, integer relativeAnchor, real x, real y) -> thistype {
            root.exRePoint(anchor,relative,relativeAnchor,x,y);
            return this;
        }
        // 禁用、常态、悬停的文字透明度互异，借此跳过相同外观的重复写入。
        private method highlight(boolean active) {
            integer alpha = 210;
            if (!enabled) { alpha = 110; }
            else if (active) { alpha = 255; }
            if (labelAlpha == alpha) { return; }
            labelAlpha = alpha;
            hovered = active;
            glow.show(active);
            label.setAlpha(alpha);
        }
        // 隐藏或禁用时同时撤销本次按压、缩放与悬停亮边。
        private method refresh() {
            feedback.setEnabled(enabled && shown);
            if (!enabled || !shown) { pressed = false; }
            this.highlight(hovered && enabled && shown);
        }
        // 同步根帧和本地反馈的可见性，重新显示时不恢复已撤销的按压。
        method show(boolean visible) -> thistype {
            shown = visible;
            this.refresh();
            root.show(visible);
            return this;
        }
        method setWidth(real w) -> thistype {
            width = RMaxBJ(w,0.025);
            root.exReSize(width,0.022);
            return this;
        }
        method setText(string text) -> thistype { label.setText(text); return this; }
        method setChecked(boolean selected) -> thistype { return this.setState(selected,enabled); }
        method setEnabled(boolean active) -> thistype { return this.setState(checked,active); }
        // 切换勾选贴图，只有启用状态变化时才更新输入与反馈。
        method setState(boolean selected, boolean active) -> thistype {
            string name = "check-off";
            checked = selected;
            if (selected) { name = "check-on"; }
            if (!active) {
                name = "check-locked";
                if (selected) { name = "check-locked-on"; }
            }
            mark.setTexture(FrameTexture(name));
            if (enabled != active) {
                enabled = active;
                this.refresh();
                DzFrameSetEnable(root.ui,active);
            }
            return this;
        }
        // 硬件监听由共享反馈模块持有。移出即撤销，重新进入后抬起也不提交。
        private method pointerEvent(integer eventId) {
            if (!enabled || !shown) { return; }
            if (eventId == FRAME_MOUSE_ENTER) {
                this.highlight(true);
            } else if (eventId == FRAME_MOUSE_LEAVE) {
                pressed = false;
                this.highlight(false);
            } else if (eventId == FRAME_MOUSE_DOWN) {
                pressed = true;
                if (!hovered) { this.highlight(true); }
            } else if (eventId == FRAME_MOUSE_UP && pressed) {
                pressed = false;
                this.setChecked(!checked);
                music[MUSIC_INDEX_BTN_CLICK].play();
                if (changed != 0) { changed.evaluate(this); }
            }
        }
        #if (CURRENT_BUILD_VERSION == VERSION_UNITTEST)
        // 向本地处理入口注入一个夹具事件，不发送系统输入。
        method testPointerEvent(integer eventId) { this.pointerEvent(eventId); }
        // 借用文字帧，供夹具检查按压前后的锚点与字号。
        method testLabel() -> integer { return label.ui; }
        // 回读方框亮边的实际可见性。
        method testGlow() -> boolean { return DzFrameIsVisible(glow.ui); }
        // 推进指定数量的动画步并返回缩放比例，传 0 仅读取。
        method testScale(integer ticks) -> real {
            while (ticks > 0) {
                feedback.testStep(hovered,pressed);
                ticks -= 1;
            }
            return feedback.scale;
        }
        // 模拟完整的进入、按下和有效抬起。
        method testClick() {
            this.pointerEvent(FRAME_MOUSE_ENTER);
            this.pointerEvent(FRAME_MOUSE_DOWN);
            this.pointerEvent(FRAME_MOUSE_UP);
        }
        #endif
        // 创建固定命中区和可缩放的视觉子帧，向共享反馈模块借用动画驱动。
        static method create(integer parent, string caption, real w) -> thistype {
            thistype this = allocate();
            root = uiBtn.createBlank(parent);
            // 围绕方框自身中心缩放，文字独立锚定到固定根帧。
            mark = uiImage.create(root.ui).exReSize(0.021,0.021).exRePoint(ANCHOR_CENTER,root.ui,ANCHOR_LEFT,0.0105,0);
            // 128 像素贴图中方框中心为 (56,71)，相对中心左移 8、下移 7 像素。
            // 按 0.021 / 128 换算，偏移约 (-0.00131,-0.00115)，亮边宽约 0.021 * 0.915。
            glow = uiImage.create(mark.ui).setTexture(FrameTexture("icon-hover-glow")).exReSize(0.0192,0.0192)
                .exRePoint(ANCHOR_CENTER,mark.ui,ANCHOR_CENTER,-0.00131,-0.00115);
            label = uiText.create(root.ui).setText(caption).exRePoint(ANCHOR_LEFT,root.ui,ANCHOR_LEFT,0.024,0);
            FrameFont(label,0.011);
            DzFrameSetIgnoreTrackEvents(mark.ui,true);
            DzFrameSetIgnoreTrackEvents(glow.ui,true);
            DzFrameSetIgnoreTrackEvents(label.ui,true);
            feedback = uiButtonPressFx.bind(root.ui,mark.ui,1.0,null,false);
            feedback.setScaleFollower(glow.ui);
            labelAlpha = 0;
            enabled = false;
            shown = true;
            hovered = false;
            pressed = false;
            changed = 0;
            // 保留旧版原生事件语义；sp* 会额外修改共享鼠标状态及销毁时补发 leave。
            uiHashTable(root.ui).eventdata.bind(this);
            root.onEnter(function() {
                thistype box = uiHashTable(DzGetTriggerUIEventFrame()).eventdata.get();
                box.pointerEvent(FRAME_MOUSE_ENTER);
            }).onLeave(function() {
                thistype box = uiHashTable(DzGetTriggerUIEventFrame()).eventdata.get();
                box.pointerEvent(FRAME_MOUSE_LEAVE);
            }).onClick(function() {
                thistype box = uiHashTable(DzGetTriggerUIEventFrame()).eventdata.get();
                box.pointerEvent(FRAME_MOUSE_DOWN);
            });
            DzFrameSetScriptByCode(root.ui,FRAME_MOUSE_UP,function() {
                thistype box = uiHashTable(DzGetTriggerUIEventFrame()).eventdata.get();
                box.pointerEvent(FRAME_MOUSE_UP);
            },false);
            this.setWidth(w);
            return this.setState(false,true);
        }
        // 先解绑共享反馈，再依次销毁子帧和命中根帧，清空可复用槽位。
        method onDestroy() {
            changed = 0;
            enabled = false;
            hovered = false;
            pressed = false;
            shown = false;
            feedback.destroy();
            feedback = 0;
            glow.destroy();
            glow = 0;
            label.destroy();
            label = 0;
            mark.destroy();
            mark = 0;
            root.destroy();
            root = 0;
        }
    }
}
//! endzinc
#endif
