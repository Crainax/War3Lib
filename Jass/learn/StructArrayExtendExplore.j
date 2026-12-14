#ifndef StructArrayExtendExploreIncluded
#define StructArrayExtendExploreIncluded

//! zinc
// 仅供 learn 研究。保留原始容量声明，让每次换编译器都能重新比对生成代码。
library StructArrayExtendExplore {
    public struct BenchStd {
        integer v;
        real r;
    }
    public struct Bench16K[16384] {
        integer v;
        real r;
    }
    public struct Bench32K[32768] {
        integer v;
        real r;
    }
    public struct Bench64K[65536] {
        integer v;
        real r;
    }
    public struct BenchHash [] {
        // 独立的同步测试表，结束时整表清空。计时循环直接调用原生函数。
        static hashtable data = InitHashtable();
    }

    // vjassc 0.23.3 忽略上面的容量。以下为手写对照，单独标记结果。
    // 编号 0 留空。释放时复用整数槽保存下一空闲编号，取出后由测试写入新值。
    public struct BenchSplit16 [] {
        private static integer a[], b[];
        private static real x[], y[];
        private static integer head = 0;
        private static integer last = 0;

        // 访问两个 8192 格的整数数组。
        static method read(integer id) -> integer {
            if (id < 8192) { return a[id]; }
            return b[id - 8192];
        }
        static method write(integer id, integer value) {
            if (id < 8192) { a[id] = value; }
            else { b[id - 8192] = value; }
        }
        // 实数字段采用完全相同的映射。
        static method readR(integer id) -> real {
            if (id < 8192) { return x[id]; }
            return y[id - 8192];
        }
        static method writeR(integer id, real value) {
            if (id < 8192) { x[id] = value; }
            else { y[id - 8192] = value; }
        }
        // 优先弹出空闲链，容量耗尽时返回 0。
        static method take() -> integer {
            integer id = head;
            if (id > 0) {
                head = thistype.read(id);
                return id;
            }
            if (last >= 16383) { return 0; }
            last += 1;
            return last;
        }
        // 仅传入持有中的编号。
        static method release(integer id) {
            thistype.write(id, head);
            head = id;
        }
    }

    public struct BenchSplit32 [] {
        private static integer a[], b[], c[], d[];
        private static real x[], y[], z[], w[];
        private static integer head = 0;
        private static integer last = 0;

        // 四段二分，所有有效编号都经过两次比较。
        static method read(integer id) -> integer {
            if (id < 16384) {
                if (id < 8192) { return a[id]; }
                return b[id - 8192];
            }
            if (id < 24576) { return c[id - 16384]; }
            return d[id - 24576];
        }
        static method write(integer id, integer value) {
            if (id < 16384) {
                if (id < 8192) { a[id] = value; }
                else { b[id - 8192] = value; }
            } else {
                if (id < 24576) { c[id - 16384] = value; }
                else { d[id - 24576] = value; }
            }
        }
        // 实数字段与整数分开存储，验证跨段写入不串位。
        static method readR(integer id) -> real {
            if (id < 16384) {
                if (id < 8192) { return x[id]; }
                return y[id - 8192];
            }
            if (id < 24576) { return z[id - 16384]; }
            return w[id - 24576];
        }
        static method writeR(integer id, real value) {
            if (id < 16384) {
                if (id < 8192) { x[id] = value; }
                else { y[id - 8192] = value; }
            } else {
                if (id < 24576) { z[id - 16384] = value; }
                else { w[id - 24576] = value; }
            }
        }
        // 与两段对照使用相同的空闲链策略。
        static method take() -> integer {
            integer id = head;
            if (id > 0) {
                head = thistype.read(id);
                return id;
            }
            if (last >= 32767) { return 0; }
            last += 1;
            return last;
        }
        // 仅传入持有中的编号。
        static method release(integer id) {
            thistype.write(id, head);
            head = id;
        }
    }
}
//! endzinc

#endif
