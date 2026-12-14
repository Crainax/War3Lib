#ifndef UTStructArrayExtendExploreIncluded
#define UTStructArrayExtendExploreIncluded

#undef OriginMapUnitTestMode
#include "Crainax/learn/StructArrayExtendExplore.j"

//! zinc
// TaskCreateUT.lua 生成测试壳。所有分配、回收、TriggerExecute 及阶段切换均为同步逻辑。
library UTStructArrayExtendExplore requires StructArrayExtendExplore, UnitTestFramwork, Logger {
    private constant integer NATIVE_MAX = 8190;
    private constant integer COUNT16 = 10000;
    private constant integer COUNT32 = 26000;
    private constant integer CHUNK = 192;
    private constant integer OP_CAP = 200000;
    private constant integer BATCH = 1000;
    private constant integer WARMUP = 50;
    private constant integer SAMPLES = 150;
    private constant integer SETTLE = 200; // 熔断阶段结束后先空载，排除 FPS 统计窗口中的重负载。
    private constant integer LAST_CASE = 9;

    private integer phase = 1;
    private integer cursor = 0;
    private integer firstBad = 0;
    private integer failures = 0;
    private integer checks = 0;
    private integer nativeRows = 0;
    private integer rejected16 = 0;
    private integer rejected32 = 0;
    private integer testCase = 0;
    private integer tick = 0;
    private integer base[];
    private string label[];
    private integer focus = 0;
    private integer completed = 0;
    private integer sink = 0;
    private real sinkR = 0.;
    private integer counts[];
    private integer prior = 0;

    // 客户端独有的统计量，仅用于本机 Trace，不参与同步流程或确定性断言。
    private integer minFps;
    private integer maxFps;
    private real meanFps;
    private real sumSq;

    // YDLua 将框架断言写入每个客户端的日志。
    private function Check(boolean ok, string msg) {
        checks += 1;
        assert.Boolean(ok, "[SAE] " + msg);
        if (!ok) { failures += 1; }
    }

    // 第一轮先尝试 10000 / 26000 次原生分配。只访问合法实例，不对拒绝的编号强转读写。
    private function Fill(integer i, integer seed) -> boolean {
        integer n = seed + i;
        real r = n + 0.5;
        BenchStd a;
        Bench16K b;
        Bench32K c;
        Bench64K e;
        if (i <= NATIVE_MAX) {
            a = BenchStd.create();
            b = Bench16K.create();
            c = Bench32K.create();
            e = Bench64K.create();
            if (a != i || b != i || c != i || e != i) { return false; }
            if (phase == 1) { nativeRows += 1; }
            a.v = n; a.r = r;
            b.v = n; b.r = r;
            c.v = n; c.r = r;
            e.v = n; e.r = r;
        } else if (phase == 1) {
            // 0.23.3 的预期行为。若后端升级导致上限改变，此探针必须报错。
            if (i == NATIVE_MAX + 1) {
                a = BenchStd.create();
                e = Bench64K.create();
                if (a != 0 || e != 0) { return false; }
            }
            if (i <= COUNT16) {
                if (Bench16K.create() != 0) { return false; }
                rejected16 += 1;
            }
            if (Bench32K.create() != 0) { return false; }
            rejected32 += 1;
        }
        if (i <= COUNT16) {
            if (BenchSplit16.take() != i) { return false; }
            BenchSplit16.write(i, n);
            BenchSplit16.writeR(i, r);
        }
        if (BenchSplit32.take() != i) { return false; }
        BenchSplit32.write(i, n);
        BenchSplit32.writeR(i, r);
        SaveInteger(BenchHash.data, i, 0, n);
        SaveReal(BenchHash.data, i, 1, r);
        return true;
    }

    // 所有编号写完再全量读回，能检出跨段别名和复用后的旧值。
    private function Verify(integer i, integer seed) -> boolean {
        integer n = seed + i;
        real r = n + 0.5;
        BenchStd a = i;
        Bench16K b = i;
        Bench32K c = i;
        Bench64K e = i;
        if (i <= NATIVE_MAX) {
            if (a.v != n || b.v != n || c.v != n || e.v != n) { return false; }
            if (a.r != r || b.r != r || c.r != r || e.r != r) { return false; }
        }
        if (i <= COUNT16 && (BenchSplit16.read(i) != n || BenchSplit16.readR(i) != r)) { return false; }
        if (BenchSplit32.read(i) != n || BenchSplit32.readR(i) != r) { return false; }
        return LoadInteger(BenchHash.data, i, 0) == n && LoadReal(BenchHash.data, i, 1) == r;
    }

    // 降序回收全部编号，下一轮应按 1..N 从空闲链取回。
    private function ReleaseRow(integer i) {
        BenchStd a = i;
        Bench16K b = i;
        Bench32K c = i;
        Bench64K e = i;
        if (i <= NATIVE_MAX) {
            a.destroy(); b.destroy(); c.destroy(); e.destroy();
        }
        if (i <= COUNT16) { BenchSplit16.release(i); }
        BenchSplit32.release(i);
        FlushChildHashtable(BenchHash.data, i);
    }

    // 一帧仅处理 CHUNK 行。第一轮种子为 0，第二轮写入完全不同的值。
    private function AllocationStep() {
        integer i;
        integer endRow = IMinBJ(cursor + CHUNK, COUNT32);
        boolean ok = true;
        for (cursor + 1 <= i <= endRow) {
            if (phase == 1) { ok = Fill(i, 0); }
            else if (phase == 2) { ok = Verify(i, 0); }
            else if (phase == 4) { ok = Fill(i, 100000); }
            else if (phase == 5) { ok = Verify(i, 100000); }
            else { ReleaseRow(COUNT32 + 1 - i); }
            if (!ok && firstBad == 0) { firstBad = i; }
        }
        cursor = endRow;
        if (cursor == COUNT32) {
            Check(firstBad == 0, "allocation phase=" + I2S(phase) + " firstBad=" + I2S(firstBad));
            if (phase == 1 && firstBad == 0) {
                Trace("[SAE] NATIVE A/B/C/E64K accepted=" + I2S(nativeRows) + " firstRejected=" + I2S(nativeRows + 1) + " B.rejected=" + I2S(rejected16) + " C.rejected=" + I2S(rejected32));
            }
            if (phase == 5 && failures == 0) {
                Trace("[SAE] REUSE native=8190 manual16=10000 manual32=26000 hash=26000 integer+real");
            }
            phase += 1;
            firstBad = 0;
            cursor = 0;
        }
    }

    // 一次 TriggerExecute 只运行一个循环。所有循环共享同一计数逻辑，先执行被测操作再计数。
    // 上限仅为熔断失效时的保险，跑满上限视为失败。每次读取写入全局 sink，纯写使用常量。
    #define SAE_OP(FN, TYPE, BODY) private function FN() { TYPE i = focus; for (0 <= completed < OP_CAP) { BODY; } }
    SAE_OP(ARead, BenchStd, sink = i.v)
    SAE_OP(AWrite, BenchStd, i.v = 42)
    SAE_OP(AAdd, BenchStd, i.v = i.v + 1)
    SAE_OP(AReadR, BenchStd, sinkR = i.r)
    SAE_OP(AWriteR, BenchStd, i.r = 42.)
    SAE_OP(AAddR, BenchStd, i.r = i.r + 1.)

    SAE_OP(BRead, Bench16K, sink = i.v)
    SAE_OP(BWrite, Bench16K, i.v = 42)
    SAE_OP(BAdd, Bench16K, i.v = i.v + 1)
    SAE_OP(BReadR, Bench16K, sinkR = i.r)
    SAE_OP(BWriteR, Bench16K, i.r = 42.)
    SAE_OP(BAddR, Bench16K, i.r = i.r + 1.)

    SAE_OP(CRead, Bench32K, sink = i.v)
    SAE_OP(CWrite, Bench32K, i.v = 42)
    SAE_OP(CAdd, Bench32K, i.v = i.v + 1)
    SAE_OP(CReadR, Bench32K, sinkR = i.r)
    SAE_OP(CWriteR, Bench32K, i.r = 42.)
    SAE_OP(CAddR, Bench32K, i.r = i.r + 1.)

    SAE_OP(MRead, integer, sink = BenchSplit16.read(i))
    SAE_OP(MWrite, integer, BenchSplit16.write(i, 42))
    SAE_OP(MAdd, integer, BenchSplit16.write(i, BenchSplit16.read(i) + 1))
    SAE_OP(MReadR, integer, sinkR = BenchSplit16.readR(i))
    SAE_OP(MWriteR, integer, BenchSplit16.writeR(i, 42.))
    SAE_OP(MAddR, integer, BenchSplit16.writeR(i, BenchSplit16.readR(i) + 1.))

    SAE_OP(NRead, integer, sink = BenchSplit32.read(i))
    SAE_OP(NWrite, integer, BenchSplit32.write(i, 42))
    SAE_OP(NAdd, integer, BenchSplit32.write(i, BenchSplit32.read(i) + 1))
    SAE_OP(NReadR, integer, sinkR = BenchSplit32.readR(i))
    SAE_OP(NWriteR, integer, BenchSplit32.writeR(i, 42.))
    SAE_OP(NAddR, integer, BenchSplit32.writeR(i, BenchSplit32.readR(i) + 1.))

    SAE_OP(DRead, integer, sink = LoadInteger(BenchHash.data, i, 0))
    SAE_OP(DWrite, integer, SaveInteger(BenchHash.data, i, 0, 42))
    SAE_OP(DAdd, integer, SaveInteger(BenchHash.data, i, 0, LoadInteger(BenchHash.data, i, 0) + 1))
    SAE_OP(DReadR, integer, sinkR = LoadReal(BenchHash.data, i, 1))
    SAE_OP(DWriteR, integer, SaveReal(BenchHash.data, i, 1, 42.))
    SAE_OP(DAddR, integer, SaveReal(BenchHash.data, i, 1, LoadReal(BenchHash.data, i, 1) + 1.))
    #undef SAE_OP

    // 同步执行两条独立子线程，检验两次熔断的位置一致，保留原始计数。
    private function Probe(code work) -> integer {
        integer n;
        trigger t = CreateTrigger();
        triggeraction ta = TriggerAddAction(t, work);
        completed = 0;
        TriggerExecute(t);
        n = completed;
        completed = 0;
        TriggerExecute(t);
        TriggerRemoveAction(t, ta);
        DestroyTrigger(t);
        ta = null;
        t = null;
        if (n != completed || n <= 0 || n >= OP_CAP) {
            Check(false, "invalid limit case=" + label[testCase] + " step=" + I2S(tick) + " n=" + I2S(n) + "/" + I2S(completed));
        }
        return n;
    }

    // 先分派到本轮唯一的被测操作，避免按后端选择的分支进入测量循环。
    private function SelectProbe(code readI, code writeI, code addI, code readR, code writeR, code addR) -> integer {
        if (tick == 1) { return Probe(readI); }
        if (tick == 2) { return Probe(writeI); }
        if (tick == 3) { return Probe(addI); }
        if (tick == 4) { return Probe(readR); }
        if (tick == 5) { return Probe(writeR); }
        return Probe(addR);
    }

    // 在被测循环外取回整数，检查写入和高频负载确实执行。
    private function Value(integer i) -> integer {
        BenchStd a = i;
        Bench16K b = i;
        Bench32K c = i;
        if (testCase == 1) { return a.v; }
        if (testCase == 2) { return b.v; }
        if (testCase == 3) { return c.v; }
        if (testCase <= 5) { return BenchSplit16.read(i); }
        if (testCase <= 8) { return BenchSplit32.read(i); }
        return LoadInteger(BenchHash.data, i, 0);
    }

    // 在循环外验证实数读改写，防止只测到空循环。
    private function ValueR(integer i) -> real {
        BenchStd a = i;
        Bench16K b = i;
        Bench32K c = i;
        if (testCase == 1) { return a.r; }
        if (testCase == 2) { return b.r; }
        if (testCase == 3) { return c.r; }
        if (testCase <= 5) { return BenchSplit16.readR(i); }
        if (testCase <= 8) { return BenchSplit32.readR(i); }
        return LoadReal(BenchHash.data, i, 1);
    }

    // 每组输出整数和实数各三项。每次熔断都可能落在写回与计数之间，最多多写一次。
    private function OpStep() {
        integer n;
        real r;
        tick += 1;
        focus = base[testCase] + 500;
        if (tick == 1) { sink = 0; sinkR = 0.; }
        if (testCase == 1) { counts[tick] = SelectProbe(function ARead, function AWrite, function AAdd, function AReadR, function AWriteR, function AAddR); }
        else if (testCase == 2) { counts[tick] = SelectProbe(function BRead, function BWrite, function BAdd, function BReadR, function BWriteR, function BAddR); }
        else if (testCase == 3) { counts[tick] = SelectProbe(function CRead, function CWrite, function CAdd, function CReadR, function CWriteR, function CAddR); }
        else if (testCase <= 5) { counts[tick] = SelectProbe(function MRead, function MWrite, function MAdd, function MReadR, function MWriteR, function MAddR); }
        else if (testCase <= 8) { counts[tick] = SelectProbe(function NRead, function NWrite, function NAdd, function NReadR, function NWriteR, function NAddR); }
        else { counts[tick] = SelectProbe(function DRead, function DWrite, function DAdd, function DReadR, function DWriteR, function DAddR); }
        if (tick == 6) {
            n = Value(focus) - 42 - 2 * counts[3];
            r = ValueR(focus) - 42. - 2 * counts[6];
            Check(sink == 100000 + focus && sinkR == 100000.5 + focus && n >= 0 && n <= 2 && r >= 0. && r <= 2., "op read/write/rmw " + label[testCase]);
            Trace("[SAE] OP case=" + label[testCase] + " index=" + I2S(focus) + " int=" + I2S(counts[1]) + "/" + I2S(counts[2]) + "/" + I2S(counts[3]) + " real=" + I2S(counts[4]) + "/" + I2S(counts[5]) + "/" + I2S(counts[6]));
            testCase += 1;
            tick = 0;
            if (testCase > LAST_CASE) {
                phase = 7;
                testCase = 0;
                tick = -SETTLE;
            }
        }
    }

    // 每次 0.02 秒回调连续更新 1000 个不同的整数。0 组保留空载参照。
    private function Batch() {
        integer first = base[testCase] + 1;
        integer stop = first + BATCH;
        integer i;
        BenchStd a;
        Bench16K b;
        Bench32K c;
        if (testCase == 0) { return; }
        if (testCase == 1) { for (first <= a < stop) { a.v = a.v + 1; } }
        else if (testCase == 2) { for (first <= b < stop) { b.v = b.v + 1; } }
        else if (testCase == 3) { for (first <= c < stop) { c.v = c.v + 1; } }
        else if (testCase <= 5) { for (first <= i < stop) { BenchSplit16.write(i, BenchSplit16.read(i) + 1); } }
        else if (testCase <= 8) { for (first <= i < stop) { BenchSplit32.write(i, BenchSplit32.read(i) + 1); } }
        else { for (first <= i < stop) { SaveInteger(BenchHash.data, i, 0, LoadInteger(BenchHash.data, i, 0) + 1); } }
    }

    // DzGetFPS 返回百分之一帧/秒。Welford 用原始值累计，输出时统一换算。
    private function Sample() {
        integer fps = DzGetFPS();
        real delta = I2R(fps) - meanFps;
        if (fps < minFps) { minFps = fps; }
        if (fps > maxFps) { maxFps = fps; }
        meanFps += delta / (tick - WARMUP);
        sumSq += delta * (fps - meanFps);
    }

    // 预热 1 秒，记录 3 秒，检查每批最后一项的增量是否覆盖全部回调。
    private function FpsStep() {
        integer tail = base[testCase] + BATCH;
        if (tick < 0) { tick += 1; return; }
        if (tick == 0) {
            minFps = 100000;
            maxFps = 0;
            meanFps = 0.;
            sumSq = 0.;
            if (testCase > 0) { prior = Value(tail); }
        }
        Batch();
        tick += 1;
        if (tick > WARMUP) { Sample(); }
        if (tick == WARMUP + SAMPLES) {
            Trace("[SAE] FPS case=" + label[testCase] + " samples=" + I2S(SAMPLES) + " mean=" + R2S(meanFps / 100.0) + " min=" + R2S(minFps / 100.0) + " max=" + R2S(maxFps / 100.0) + " sd=" + R2S(SquareRoot(sumSq / SAMPLES) / 100.0));
            if (testCase > 0) { Check(Value(tail) == prior + tick, "fps batch tail " + label[testCase]); }
            testCase += 1;
            tick = 0;
            if (testCase > LAST_CASE) { phase = 8; }
        }
    }

    // 由同一个同步计时器推进阶段。结束标记在所有测试行清理之后发出。
    private function Step() {
        if (phase <= 5 || phase == 8) { AllocationStep(); }
        else if (phase == 6) { OpStep(); }
        else if (phase == 7) { FpsStep(); }
        if (phase == 9) {
            PauseTimer(GetExpiredTimer());
            DestroyTimer(GetExpiredTimer());
            FlushParentHashtable(BenchHash.data);
            BenchHash.data = null;
            Trace("[SAE] END checks=" + I2S(checks) + " failures=" + I2S(failures));
        }
    }

    // 自动入口，无需手工交互。B/C 为原始声明，M16/M32 为手写二分对照。
    private function Init() {
        label[0] = "Idle";
        label[1] = "A";
        label[2] = "B";
        label[3] = "C";
        label[4] = "M16-1";
        label[5] = "M16-2"; base[5] = 9000;
        label[6] = "M32-1";
        label[7] = "M32-2"; base[7] = 9000;
        label[8] = "M32-4"; base[8] = 25000;
        label[9] = "D";
        testCase = 1;
        Trace("[SAE] BEGIN step=0.02 batch=" + I2S(BATCH) + " warmup=" + I2S(WARMUP) + " samples=" + I2S(SAMPLES));
        TimerStart(CreateTimer(), 0.02, true, function Step);
    }

    // 等待日志框架和地图初始化完成。
    function onInit() {
        UnitTestAutoTimer(0.5, 0.1, function Init, null);
    }
}
//! endzinc
#endif
