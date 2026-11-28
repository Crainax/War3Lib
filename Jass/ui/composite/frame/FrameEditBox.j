#ifndef FrameEditBoxIncluded
#define FrameEditBoxIncluded
#include "Crainax/ui/constants/UIConstants.j"
//! zinc
//# dependency:resource/ui/frame/editbox.toc
//# dependency:resource/ui/frame/editbox.fdf
//# dependency:resource/ui/frame/edit0.blp
//# dependency:resource/ui/frame/edit1.blp
//# dependency:resource/ui/frame/edit2.blp
//# dependency:resource/ui/frame/edit3.blp
//# dependency:resource/ui/frame/edit4.blp
//# dependency:resource/ui/frame/edit5.blp
//# dependency:resource/ui/frame/edit6.blp
//# dependency:resource/ui/frame/edit7.blp
//# dependency:resource/ui/frame/edit8.blp
//# dependency:resource/ui/frame/edit-focus.blp
library FrameEditBox requires FrameTheme, FrameNineSlice, UIButton, UIEditbox, Hardware, UIHashTable, UIExtendResize {
    public struct frameEditBox {
        private frameNineSlice skin;
        private uiText hint;
        private uiImage line;
        uiEditbox input;
        private uiBtn focusHit;
        private string lastText;
        private static thistype active = 0;
        boolean focused;
        uiEvent changed;
        uiEvent focusChanged;
        method getRoot() -> uiImage { return skin.root; }
        // 使用自适应坐标相对指定帧定位。
        method setPoint(integer anchor, integer relative, integer target, real x, real y) -> thistype {
            skin.root.exRePoint(anchor,relative,target,x,y);
            return this;
        }
        method getText() -> string { return DzFrameGetText(input.ui); }
        method refreshText() {
            string value = this.getText();
            if (focused && !DzFrameIsVisible(skin.root.ui)) { this.setFocus(false); return; }
            hint.show(!focused && StringLength(value) == 0);
            if (lastText != value) {
                lastText = value;
                if (changed != 0) { changed.evaluate(this); }
            }
        }
        method setText(string value) -> thistype {
            DzFrameSetText(input.ui,value);
            this.refreshText();
            return this;
        }
        method setFocus(boolean enable) -> thistype {
            enable = enable && DzFrameIsVisible(skin.root.ui);
            if (enable && active != 0 && active != this) { active.setFocus(false); }
            if (enable) { active = this; }
            else if (active == this) { active = 0; }
            focusHit.show(!enable);
            input.setFocus(enable);
            if (focused != enable) {
                focused = enable;
                line.show(enable);
                this.refreshText();
                if (focusChanged != 0) { focusChanged.evaluate(this); }
            }
            return this;
        }
        method show(boolean visible) -> thistype {
            if (!visible && focused) { this.setFocus(false); }
            skin.show(visible);
            return this;
        }
        private static method endEditing() {
            if (active != 0) { active.setFocus(false); }
        }
        method setSize(real w, real h) -> thistype {
            skin.setSize(w,h);
            input.exReSize(RMaxBJ(0.001,skin.width - 2 * FRAME_EDIT_PADDING),skin.height);
            line.exReSize(skin.width,FRAME_EDIT_FOCUS_HEIGHT);
            return this;
        }
        static method create(integer parent, string placeholder, real w, real h) -> thistype {
            thistype this = allocate();
            skin = frameNineSlice.create(parent,FramePrefix("edit"),FRAME_EDIT_CORNER,true,w,h);
            hint = uiText.create(skin.root.ui).setText(placeholder).exRePoint(ANCHOR_LEFT,skin.root.ui,ANCHOR_LEFT,FRAME_EDIT_PADDING,0);
            FrameFont(hint,0.011);
            DzFrameSetTextColor(hint.ui,0xff90989b);
            line = uiImage.create(skin.root.ui).setTexture(FrameTexture("edit-focus")).exRePoint(ANCHOR_BOTTOM,skin.root.ui,ANCHOR_BOTTOM,0,0).show(false);
            input = uiEditbox.createTemplate(skin.root.ui,"AdaptiveFrameEdit").exRePoint(ANCHOR_CENTER,skin.root.ui,ANCHOR_CENTER,0,0);
            focused = false;
            changed = 0;
            focusChanged = 0;
            lastText = "";
            uiHashTable(input.ui).eventdata.bind(this);
            input.onChange(function() {
                thistype box = uiHashTable(DzGetTriggerUIEventFrame()).eventdata.get();
                box.refreshText();
            });
            // 原生 EDITBOX 消费首次按下；整槽透明热区移交焦点后立即让出命中。
            focusHit = uiBtn.createBlank(skin.root.ui).setAllPoint(skin.root.ui);
            uiHashTable(focusHit.ui).eventdata.bind(this);
            focusHit.onClick(function() {
                thistype box = uiHashTable(DzGetTriggerUIEventFrame()).eventdata.get();
                box.setFocus(true);
            });
            return this.setSize(w,h);
        }
        #if (CURRENT_BUILD_VERSION == VERSION_UNITTEST)
        static method testEndEditing() { thistype.endEditing(); }
        method testHit() -> boolean { return DzFrameIsVisible(focusHit.ui); }
        method testHint() -> boolean { return DzFrameIsVisible(hint.ui); }
        method testLine() -> boolean { return DzFrameIsVisible(line.ui); }
        #endif
        static method onInit() {
            DzLoadToc("ui\\frame\\editbox.toc");
            DzTriggerRegisterKeyEventByCode(null,27,0,false,function thistype.endEditing);
            DzTriggerRegisterKeyEventByCode(null,13,0,false,function thistype.endEditing);
            hardware.regUpdateEvent(function() {
                if (active != 0 && !DzFrameIsVisible(active.getRoot().ui)) { active.setFocus(false); }
            });
            hardware.regLeftDownEvent(function() {
                integer frame;
                integer depth = 0;
                if (active == 0) { return; }
                if (DzFrameIsVisible(active.getRoot().ui)) {
                    frame = DzGetMouseFocus();
                    while (frame != 0 && frame != DzGetGameUI() && depth < 128) {
                        if (frame == active.getRoot().ui) { return; }
                        frame = DzFrameGetParent(frame);
                        depth += 1;
                    }
                }
                active.setFocus(false);
            });
        }
        method onDestroy() {
            if (active == this) { active = 0; }
            focusHit.destroy();
            input.destroy();
            hint.destroy();
            line.destroy();
            skin.destroy();
            lastText = null;
        }
    }
}
//! endzinc
#endif
