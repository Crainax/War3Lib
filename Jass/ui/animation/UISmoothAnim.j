#ifndef UISmoothAnimIncluded
#define UISmoothAnimIncluded
// 本地 UI 动画的纯数值步进。时间参数均以秒计。
//! zinc
library UISmoothAnim {
    // 本地纯数值运算。与 LuaLib 的 follow、spring_step 共用时间单位（秒）。
    public struct uiSmooth [] {
        static real dampValue;
        static real dampVelocity;
        // 非负步长的指数跟随；固定动画周期直接使用每步衰减系数。
        static method follow(real value, real target, real dt) -> real {
            real decay = 0.65;
            real nextValue;
            if (dt != 0.02) {decay = Pow(0.65, dt / 0.02);}
            nextValue = target + (value - target) * decay;
            if (RAbsBJ(nextValue - target) <= 0.002) {return target;}
            return nextValue;
        }
        // 从起始缩放按经过秒数计算按下或释放的视觉缩放。
        static method press(real start, boolean down, real elapsed) -> real {
            real t;
            if (down) {
                t = 1.0 - RMinBJ(1.0, elapsed / 0.07);
                return 0.92 + (start - 0.92) * t * t;
            }
            t = RMinBJ(1.0, elapsed / 0.15) - 1.0;
            return 1.0 + (1.0 - start) * t * t * (2.70158 * t + 1.70158);
        }
        // 位移与速度必须使用同一步的旧状态，response 须为正数，下一次步进前读取两个结果。
        static method dampStep(real value, real target, real velocity, real response, real dt) {
            real omega = 2.0 / response;
            real offset = value - target;
            real bound = -omega * offset;
            real decay = Pow(2.718281828, -omega * dt);
            real travel;
            velocity = RMaxBJ(RMinBJ(0.0, bound), RMinBJ(RMaxBJ(0.0, bound), velocity));
            travel = (velocity + omega * offset) * dt;
            dampVelocity = (velocity - omega * travel) * decay;
            dampValue = target + (offset + travel) * decay;
        }
        // 兼容只取位移或速度的调用方。
        static method smoothDamp(real value, real target, real velocity, real response, real dt, boolean getVelocity) -> real {
            dampStep(value, target, velocity, response, dt);
            if (getVelocity) {return dampVelocity;}
            return dampValue;
        }
    }
}
//! endzinc
#endif
