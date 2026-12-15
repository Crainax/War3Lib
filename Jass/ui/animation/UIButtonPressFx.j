#ifndef UIButtonPressFxIncluded
#define UIButtonPressFxIncluded
// 本地按钮反馈借用固定命中帧与可选视觉帧，帧由调用方持有。
//! zinc
library UIButtonPressFx requires UISmoothAnim, UIAnimTimer, Hardware {
    // 多片皮肤只在状态切换时重绘；回调只允许更新本地视觉帧。
    public type pressSkinEvent extends function(integer, string);
    public type pressScaleEvent extends function(integer, real); // 本地复合控件缩放回调，参数为所属实例和当前倍率

    // 仅负责分配数字编号；活动链自行校验后才把编号交回 Zinc 分配器。
    private struct pressFxId {}
    // 一套同步预建的计时器处理本地命中帧；绑定与解除均不分配同步句柄。
    public struct uiButtonPressFx [] {
        private static uianim ticker = 0;
        private static thistype first = 0;
        private thistype prev;
        private thistype next;
        private integer hit;
        private integer face;
        private integer follower;
        private real hoverScale;
        private real from;
        private real elapsed;
        private real pressScale;
        private boolean down;
        private boolean hasPressed;
        private boolean linked;
        private boolean enabled;
        private pressSkinEvent paint;
        private integer owner;
        private pressScaleEvent scaler; // 可选的多帧缩放回调
        private integer scaleOwner; // 缩放回调所属实例，独立于绘制回调
        private real pressTarget; // 按下时的目标倍率，默认 0.92
        private string skin;
        private string lastSkin;
        real weight;
        real scale;
        // 注册本地帧；skin 是完整皮肤前缀，传 null 只计算缩放。
        static method bind(integer hit, integer face, real hoverScale, string skin, boolean hasPressed) -> thistype {
            thistype this = pressFxId.allocate();
            this.hit = hit; this.face = face; this.hoverScale = hoverScale; this.skin = skin;
            this.hasPressed = hasPressed; linked = true; enabled = true;
            paint = 0; owner = 0; follower = 0;
            scaler = 0; scaleOwner = 0; pressTarget = 0.92;
            weight = 0; scale = 1; pressScale = 1; from = 1; elapsed = 0.15; down = false;
            lastSkin = "idle"; prev = 0; next = first;
            if (first != 0) {first.prev = this;}
            first = this;
            ticker.reg();
            return this;
        }
        // 复合控件自行处理各片贴图，缩放仍作用于公共视觉根。
        method setPainter(integer owner, pressSkinEvent paint) {
            this.owner = owner;
            this.paint = paint;
            paint.evaluate(owner, lastSkin);
        }
        private method applySkin(string state) {
            lastSkin = state;
            if (paint != 0) {paint.evaluate(owner, state);}
            else if (face != 0 && skin != null && skin != "") {
                DzFrameSetTexture(face, skin + "-" + state + ".blp", 0);
            }
        }
        // 1.27 的子图继承锚点但不继承尺寸缩放。只借用流光帧，销毁前由图标解除。
        method setScaleFollower(integer frame) {
            follower = frame;
            if (frame != 0) {DzFrameSetScale(frame, scale);}
        }
        // 独立于 painter，复合控件可以只借用缩放或使用不同的绘制对象。
        method setScaler(integer owner, pressScaleEvent scaler) {
            scaleOwner = owner;
            this.scaler = scaler;
            if (scaler != 0) {scaler.evaluate(owner, scale);}
        }
        // 本地设置按下目标倍率，释放时仍回弹至原尺寸。
        method setPressScale(real target) {
            pressTarget = target;
        }
        private method applyScale(real k) {
            if (face != 0) {DzFrameSetScale(face, k);}
            if (follower != 0) {DzFrameSetScale(follower, k);}
            scale = k;
            if (scaler != 0) {scaler.evaluate(scaleOwner, k);}
        }
        // 禁用或隐藏后立即清除按压、悬停以及过渡中的外观。
        method reset() {
            down = false; weight = 0; pressScale = 1; from = 1; elapsed = 0.15;
            applyScale(1.0);
            applySkin("idle");
        }
        // 仅冻结反馈，边界按钮继续占用原命中区，避免焦点穿透至拖拽层。
        method setEnabled(boolean enabled) {
            if (this.enabled == enabled) {return;}
            this.enabled = enabled;
            if (!enabled) {reset();}
        }
        // 切换按键边沿时从当前缩放继续过渡。
        private method press(boolean active) {
            if (!enabled || down == active) {return;}
            down = active; from = pressScale; elapsed = 0;
        }
        // 使用本周期共享的焦点推进本地动画。
        private method step(integer focus) {
            real target = 0;
            real k;
            string state = "idle";
            if (!enabled) {return;}
            if (hit == focus) {
                target = 1;
                state = "hover";
                if (down && hasPressed) {state = "pressed";}
            } else {press(false);}
            weight = uiSmooth.follow(weight, target, 0.02);
            elapsed = RMinBJ(0.15, elapsed + 0.02);
            pressScale = uiSmooth.pressTo(from, down, elapsed, pressTarget);
            k = pressScale * (1.0 + (hoverScale - 1.0) * weight);
            if (k != scale) {applyScale(k);}
            if (lastSkin != state) {applySkin(state);}
        }
        #if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        // 夹具只驱动反馈计算，不向系统发送输入。
        method testStep(boolean hovering, boolean pressed) {
            press(pressed);
            if (hovering) {step(hit);} else {step(0);}
        }
        // 按下后停一帧供渲染回读，验收方负责复位并重新启用。
        method testHoldPress() -> real {
            testStep(true, true);
            enabled = false;
            return scale;
        }
        #endif
        // 从活动链摘除一次，最后一个实例负责停止周期回调。
        method destroy() {
            pressFxId id = this;
            if (!linked) {return;}
            linked = false;
            if (prev == 0) {first = next;} else {prev.next = next;}
            if (next != 0) {next.prev = prev;}
            if (first == 0) {ticker.unreg();}
            prev = 0; next = 0; hit = 0; face = 0; follower = 0;
            skin = null; lastSkin = null; paint = 0; owner = 0;
            scaler = 0; scaleOwner = 0; pressTarget = 0.92;
            id.destroy();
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
