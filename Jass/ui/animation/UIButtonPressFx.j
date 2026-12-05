#ifndef UIButtonPressFxIncluded
#define UIButtonPressFxIncluded
// 本地按钮反馈借用固定命中帧与可选视觉帧，帧由调用方持有。
//! zinc
library UIButtonPressFx requires UISmoothAnim, UIAnimTimer, Hardware {
    // 仅负责分配数字编号；活动链自行校验后才把编号交回 Zinc 分配器。
    private struct pressFxId {
        static method take() -> thistype {return allocate();}
    }
    // 一套同步预建的计时器处理本地命中帧；绑定与解除均不分配同步句柄。
    public struct uiButtonPressFx [] {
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
        private boolean hasPressed;
        private boolean linked;
        private string skin;
        private string lastSkin;
        real weight;
        real scale;
        // 注册本地帧；skin 是完整皮肤前缀，传 null 只计算缩放。
        static method bind(integer hit, integer face, real hoverScale, string skin, boolean hasPressed) -> thistype {
            thistype this = pressFxId.take();
            this.hit = hit; this.face = face; this.hoverScale = hoverScale; this.skin = skin;
            this.hasPressed = hasPressed; linked = true;
            weight = 0; scale = 1; pressScale = 1; from = 1; elapsed = 0.15; down = false;
            lastSkin = "idle"; prev = 0; next = first;
            if (first != 0) {first.prev = this;}
            first = this;
            ticker.reg();
            return this;
        }
        // 禁用或隐藏后立即清除按压、悬停以及过渡中的外观。
        method reset() {
            down = false; weight = 0; pressScale = 1; scale = 1; from = 1; elapsed = 0.15;
            if (face != 0) {
                DzFrameSetScale(face, 1.0);
                if (skin != null && skin != "") {DzFrameSetTexture(face, skin + "-idle.blp", 0);}
            }
            lastSkin = "idle";
        }
        // 切换按键边沿时从当前缩放继续过渡。
        private method press(boolean active) {
            if (down == active) {return;}
            down = active; from = pressScale; elapsed = 0;
        }
        // 使用本周期共享的焦点推进本地动画。
        private method step(integer focus) {
            real target = 0;
            real k;
            string state = "idle";
            if (hit == focus) {
                target = 1;
                state = "hover";
                if (down && hasPressed) {state = "pressed";}
            } else {press(false);}
            weight = uiSmooth.follow(weight, target, 0.02);
            elapsed = RMinBJ(0.15, elapsed + 0.02);
            pressScale = uiSmooth.press(from, down, elapsed);
            k = pressScale * (1.0 + (hoverScale - 1.0) * weight);
            if (face != 0 && k != scale) {DzFrameSetScale(face, k);}
            scale = k;
            if (face != 0 && skin != null && skin != "" && lastSkin != state) {
                DzFrameSetTexture(face, skin + "-" + state + ".blp", 0);
                lastSkin = state;
            }
        }
        // 从活动链摘除一次，最后一个实例负责停止周期回调。
        method onDestroy() {
            pressFxId id = this;
            if (!linked) {return;}
            linked = false;
            if (prev == 0) {first = next;} else {prev.next = next;}
            if (next != 0) {next.prev = prev;}
            if (first == 0) {ticker.unreg();}
            prev = 0; next = 0; hit = 0; face = 0;
            skin = null; lastSkin = null;
            id.destroy();
        }
        // 先校验活动标记，避免重复将同一编号放回分配器。
        method destroy() {
            onDestroy();
        }
        // 每周期仅读一次本地焦点。
        private static method tick() {
            thistype entry = first;
            integer focus = DzGetMouseFocus();
            while (entry != 0) {
                entry.step(focus);
                entry = entry.next;
            }
        }
        // 同步初始化时注册共享时钟与硬件回调。
        static method onInit() {
            ticker = uianim.create(function uiButtonPressFx.tick);
            hardware.regLeftDownEvent(function() {
                thistype entry = first;
                integer focus;
                if (first == 0) {return;}
                focus = DzGetMouseFocus();
                while (entry != 0) {
                    if (entry.hit == focus) {entry.press(true); return;}
                    entry = entry.next;
                }
            });
            hardware.regLeftUpEvent(function() {
                thistype entry = first;
                if (first == 0) {return;}
                while (entry != 0) {entry.press(false); entry = entry.next;}
            });
        }
    }
}
//! endzinc
#endif
