#ifndef UISmoothAnimIncluded
#define UISmoothAnimIncluded
//! zinc
library UISmoothAnim {
    // 本地纯数值运算。与 LuaLib 的 follow、spring_step 共用时间单位（秒）。
    public struct uiSmooth [] {
        static method follow(real value, real target, real dt) -> real {
            real nextValue = target + (value - target) * Pow(0.65, dt / 0.02);
            if (RAbsBJ(nextValue - target) <= 0.002) {return target;}
            return nextValue;
        }
        static method press(real start, boolean down, real elapsed) -> real {
            real t;
            if (down) {
                t = 1.0 - RMinBJ(1.0, elapsed / 0.07);
                return 0.92 + (start - 0.92) * t * t;
            }
            t = RMinBJ(1.0, elapsed / 0.15) - 1.0;
            return 1.0 + (1.0 - start) * t * t * (2.70158 * t + 1.70158);
        }
        // 位移与速度必须使用同一步的旧状态，改道时截断反向速度。
        static method smoothDamp(real value, real target, real velocity, real response, real dt, boolean getVelocity) -> real {
            real omega = 2.0 / response;
            real offset = value - target;
            real bound = -omega * offset;
            real decay = Pow(2.718281828, -omega * dt);
            real travel;
            velocity = RMaxBJ(RMinBJ(0.0, bound), RMinBJ(RMaxBJ(0.0, bound), velocity));
            travel = (velocity + omega * offset) * dt;
            if (getVelocity) {return (velocity - omega * travel) * decay;}
            return target + (offset + travel) * decay;
        }
    }
}
//! endzinc
#endif
