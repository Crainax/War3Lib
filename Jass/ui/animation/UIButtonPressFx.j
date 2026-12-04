#ifndef UIButtonPressFxIncluded
#define UIButtonPressFxIncluded
//! zinc
library UIButtonPressFx requires UISmoothAnim, UIAnimTimer {
    // 一套同步预建的计时器处理本地命中帧；绑定与解除均不分配同步句柄。
    public struct uiButtonPressFx {
        private static uianim ticker = 0;
        private static thistype first = 0;
        private thistype prev;
        private thistype next;
        private integer hit;
        private integer face;
        private real hoverScale;
        private real from;
        private real elapsed;
        private real pressScale;
        private boolean down;
        private string skin;
        private string lastSkin;
        real weight;
        real scale;
        static method bind(integer hit, integer face, real hoverScale, string skin) -> thistype {
            thistype this = allocate();
            this.hit = hit; this.face = face; this.hoverScale = hoverScale; this.skin = skin;
            weight = 0; scale = 1; pressScale = 1; from = 1; elapsed = 0.15; down = false;
            lastSkin = "idle"; prev = 0; next = first;
            if (first != 0) {first.prev = this;}
            first = this;
            ticker.reg();
            return this;
        }
        private method press(boolean active) {
            if (down == active) {return;}
            down = active; from = pressScale; elapsed = 0;
        }
        private method step(integer focus) {
            real target = 0;
            real k;
            string state = "idle";
            if (hit == focus) {
                target = 1;
                state = "hover";
                if (down && skin != "close") {state = "pressed";}
            } else {press(false);}
            weight = uiSmooth.follow(weight, target, 0.02);
            elapsed = RMinBJ(0.15, elapsed + 0.02);
            pressScale = uiSmooth.press(from, down, elapsed);
            k = pressScale * (1.0 + (hoverScale - 1.0) * weight);
            if (face != 0 && k != scale) {DzFrameSetScale(face, k);}
            scale = k;
            if (skin != null && skin != "" && lastSkin != state) {
                DzFrameSetTexture(face, "ui\\xlimon_selector\\" + skin + "-" + state + ".blp", 0);
                lastSkin = state;
            }
        }
        method onDestroy() {
            if (prev == 0) {first = next;} else {prev.next = next;}
            if (next != 0) {next.prev = prev;}
            if (first == 0) {ticker.unreg();}
            skin = null; lastSkin = null;
        }
        private static method tick() {
            thistype entry = first;
            integer focus = DzGetMouseFocus();
            while (entry != 0) {
                entry.step(focus);
                entry = entry.next;
            }
        }
        static method onInit() {
            ticker = uianim.create(function uiButtonPressFx.tick);
            hardware.regLeftDownEvent(function() {
                thistype entry = first;
                integer focus = DzGetMouseFocus();
                while (entry != 0) {
                    if (entry.hit == focus) {entry.press(true); return;}
                    entry = entry.next;
                }
            });
            hardware.regLeftUpEvent(function() {
                thistype entry = first;
                while (entry != 0) {entry.press(false); entry = entry.next;}
            });
        }
    }
}
//! endzinc
#endif
