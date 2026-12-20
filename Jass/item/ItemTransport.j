#ifndef ItemTransportIncluded
#define ItemTransportIncluded

#include "Crainax/core/table/Hash_UnitDefine.j"
#include "Crainax/core/table/Hash_ItemDefine.j"

//! zinc
/*
物品栏双击转移协议。库只投递经过复核的同步事件，不移动物品。
各模式均使用 1 基槽号。所有客户端应按相同顺序注册。每名玩家同时保留一份候选。
旧图只需 registerCallBack 和 registerEvent，按原生命令识别同格操作，下一拍检查实物。
enableManaged 使用 KK 同格事件和来自同步通道的双击意图，允许到达顺序不同，配对窗口为 0.65 秒。
enableRequestMode 由地图监听同步换位命令并调用 invalidate，发送并核实物品 ticket 后直接确认双击。

示例（同步初始化和单位创建时）
    // 托管图在 DzStartManageInventory 成功后先调用 itemTransport.enableManaged()
    itemTransport.registerCallBack(function onTransfer);
    itemTransport.registerEvent(hero);
    itemTransport.registerEvent(pet);
    // onTransfer 读取 getCallbackUnit()、getCallbackPosition() 和 getCallbackItem() 后处理业务。

托管图在本地第二次右键后发送槽号和当时的 revision(u)，由同步接收端解析所属单位。
    itemTransport.confirmDoubleClick(sender, u, slot, rev);
程序批量换位必须成对调用，允许嵌套。
    itemTransport.setSuppress(u, true);
    // 执行同步换位
    itemTransport.setSuppress(u, false);
本模块不读取本地鼠标、选择、UI、帧时钟或跨端句柄数值。
*/
library ItemTransport requires HashTable, UnitHashTable {

    public struct itemTransport [] {
        private static trigger trMain = null; // 两种模式共用的命令或换位监听器
        private static trigger callback = null; // 同步转移订阅者列表
        private static unit uArgs = null; // 派发中的持有者，兼作重入锁
        private static integer posArgs = 0; // 当前回调的 1 基槽号
        private static item itArgs = null; // 派发前核实的实物

        private static boolean managed = false; // 首次注册单位前决定监听模式
        private static boolean requestMode = false; // 地图自行核实双击请求，不订阅平台换位事件
        private static integer serial = 0; // 全局同步递增的背包版本
        private static timer deadline[]; // 按玩家槽位复用的超时或延后派发计时器
        private static unit source[]; // 候选来源单位
        private static integer position[]; // 候选所在的 1 基槽号
        private static item cargo[]; // 两次信号必须指向的同一实物
        private static integer stamp[]; // 记录候选时的背包版本
        private static integer signal[]; // 0 空闲，1 同格，2 双击意图，3 配对完成

        // 同步追加监听器，回调内读取下列三项参数。
        static method registerCallBack(code func) {
            if (callback == null) { callback = CreateTrigger(); }
            TriggerAddCondition(callback, Condition(func));
        }
        // 只在回调期间返回持有者。
        static method getCallbackUnit() -> unit { return uArgs; }
        // 返回事件槽号，回调外为零。
        static method getCallbackPosition() -> integer { return posArgs; }
        // 返回复核通过的物品，回调外为空。
        static method getCallbackItem() -> item { return itArgs; }

        // 同步复核当前槽位后通知订阅者，期间拒绝重入。
        private static method dispatch(unit u, integer pos, item it) {
            if (callback == null || uArgs != null || GetUnitTypeId(u) == 0 || GetItemTypeId(it) == 0
                || pos < 1 || pos > UnitInventorySize(u) || UnitItemInSlot(u, pos - 1) != it) { return; }
            uArgs = u;
            posArgs = pos;
            itArgs = it;
            TriggerEvaluate(callback);
            uArgs = null;
            posArgs = 0;
            itArgs = null;
        }

        // 哈希仅以句柄查本机记录，网络只传同步递增的版本。
        // 只读同步版本，未托管或未登记时返回零。
        static method revision(unit u) -> integer {
            if (!managed || u == null || GetUnitTypeId(u) == 0) { return 0; }
            return LoadInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_REVISION);
        }

        // 同步更新持有者版本，使在途请求失效。
        private static method bump(unit u) {
            serial += 1;
            SaveInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_REVISION, serial);
        }

        // 只读单位级嵌套抑制深度。
        static method isSuppressed(unit u) -> boolean {
            return managed && LoadInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_DEPTH) > 0;
        }

        // 同步命令确认不同格后失效旧请求。批量整理在进入抑制期时已更新版本。
        static method invalidate(unit u) {
            if (revision(u) > 0 && !isSuppressed(u)) { bump(u); }
        }

        // 只在同步拾取或注册时编号。句柄仅作本端表索引，网络传递同步序号。
        private static method mark(item it) {
            if (it == null || GetItemTypeId(it) == 0) { return; }
            serial += 1;
            SaveInteger(HASH_ITEM, GetHandleId(it), HASH_KEY_ITEM_TRANSPORT_TICKET, serial);
        }

        // 对同类型的两件装备也能区分。零表示尚未登记。
        static method ticket(item it) -> integer {
            if (!requestMode || it == null || GetItemTypeId(it) == 0) { return 0; }
            return LoadInteger(HASH_ITEM, GetHandleId(it), HASH_KEY_ITEM_TRANSPORT_TICKET);
        }

        // 按单位嵌套，整理不会吞掉其他玩家的请求。开始时使排队中的旧意图失效。
        // 同步批量操作入口和出口配对调用，首次进入即换版本。
        static method setSuppress(unit u, boolean value) {
            integer depth;
            if (revision(u) == 0) { return; }
            depth = LoadInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_DEPTH);
            if (value) {
                if (depth == 0) { bump(u); }
                depth += 1;
            } else if (depth > 0) { depth -= 1; }
            SaveInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_DEPTH, depth);
        }

        // 计时到期先清空候选，再派发仍匹配的同步请求。
        private static method resolve() {
            integer pid = LoadInteger(HASH_TIMER, GetHandleId(GetExpiredTimer()), 1);
            unit u = source[pid];
            item it = cargo[pid];
            integer pos = position[pid];
            boolean ready = signal[pid] == 3 && revision(u) == stamp[pid] && !isSuppressed(u)
                && GetOwningPlayer(u) == Player(pid);
            source[pid] = null;
            cargo[pid] = null;
            position[pid] = 0;
            stamp[pid] = 0;
            signal[pid] = 0;
            if (ready) { dispatch(u, pos, it); }
            u = null;
            it = null;
        }

        // 仅接收调用方已核实的非零版本和未抑制的同步信号。
        private static method accept(unit u, integer pos, integer kind, integer rev) {
            integer pid;
            item it;
            if (uArgs != null || pos < 1 || pos > UnitInventorySize(u)) { return; }
            pid = GetPlayerId(GetOwningPlayer(u));
            if (pid < 0 || pid >= MAX_PLAYER_COUNT || signal[pid] == 3) { return; }
            it = UnitItemInSlot(u, pos - 1);
            if (it == null) { return; }
            if (source[pid] == u && position[pid] == pos && cargo[pid] == it && stamp[pid] == rev
                && signal[pid] != kind && signal[pid] > 0) {
                signal[pid] = 3;
                TimerStart(deadline[pid], 0.0, false, function thistype.resolve);
            } else {
                source[pid] = u;
                position[pid] = pos;
                cargo[pid] = it;
                stamp[pid] = rev;
                signal[pid] = kind;
                TimerStart(deadline[pid], 0.65, false, function thistype.resolve);
            }
            it = null;
        }

        // 仅在同步接收端调用。rev 必须来自右键输入时的 revision(u)。
        static method confirmDoubleClick(player sender, unit u, integer pos, integer rev) {
            if (sender == null || rev <= 0 || revision(u) != rev || isSuppressed(u) || GetOwningPlayer(u) != sender) { return; }
            if (requestMode) {
                if (pos >= 1 && pos <= UnitInventorySize(u)) { dispatch(u, pos, UnitItemInSlot(u, pos - 1)); }
            } else { accept(u, pos, 2, rev); }
        }

        // 托管成功后同步安装全局监听，必须早于首次单位注册。
        static method enableManaged() {
            integer i;
            trigger changed;
            if (managed || trMain != null) { return; }
            managed = true;
            if (!requestMode) { trMain = CreateTrigger(); }
            changed = CreateTrigger();
            for (0 <= i < MAX_PLAYER_COUNT) {
                if (!requestMode) {
                    source[i] = null;
                    cargo[i] = null;
                    position[i] = 0;
                    stamp[i] = 0;
                    signal[i] = 0;
                    deadline[i] = CreateTimer();
                    SaveInteger(HASH_TIMER, GetHandleId(deadline[i]), 1, i);
                    DzTriggerRegisterPlayerUnitSwapItemSlotEvent(trMain, Player(i));
                }
                TriggerRegisterPlayerUnitEvent(changed, Player(i), EVENT_PLAYER_UNIT_PICKUP_ITEM, null);
                TriggerRegisterPlayerUnitEvent(changed, Player(i), EVENT_PLAYER_UNIT_DROP_ITEM, null);
                TriggerRegisterPlayerUnitEvent(changed, Player(i), EVENT_PLAYER_UNIT_USE_ITEM, null);
            }
            TriggerAddCondition(changed, Condition(function() {
                unit u = GetTriggerUnit();
                if (revision(u) != 0) {
                    bump(u);
                    if (requestMode && GetTriggerEventId() == EVENT_PLAYER_UNIT_PICKUP_ITEM) { mark(GetManipulatedItem()); }
                }
                u = null;
            }));
            changed = null;
            if (requestMode) { return; }
            TriggerAddCondition(trMain, Condition(function() {
                unit u = GetTriggerUnit();
                integer fromSlot = DzGetSwapItemSlotEventFromSlotID();
                integer rev = revision(u);
                if (rev > 0 && !isSuppressed(u)) {
                    if (fromSlot == DzGetSwapItemSlotEventToSlotID()) { accept(u, fromSlot + 1, 1, rev); }
                    else { bump(u); }
                }
                u = null;
            }));
        }

        // 替代 enableManaged，必须早于首次单位注册。
        static method enableRequestMode() {
            if (managed || trMain != null) { return; }
            requestMode = true;
            enableManaged();
        }

        // 旧图按 dropitem 命令基准解出槽号，延后至原生命令完成再核实。
        private static method legacyOrder() {
            unit u = GetTriggerUnit();
            item it = GetOrderTargetItem();
            integer pos = GetIssuedOrderId() - OrderId("dropitem");
            timer t;
            if (it != null && pos > 0 && pos <= UnitInventorySize(u) && UnitItemInSlot(u, pos - 1) == it) {
                t = CreateTimer();
                SaveInteger(HASH_TIMER, GetHandleId(t), 1, pos);
                SaveItemHandle(HASH_TIMER, GetHandleId(t), 2, it);
                SaveUnitHandle(HASH_TIMER, GetHandleId(t), 3, u);
                TimerStart(t, 0.0, false, function() {
                    timer expired = GetExpiredTimer();
                    integer id = GetHandleId(expired);
                    dispatch(LoadUnitHandle(HASH_TIMER, id, 3), LoadInteger(HASH_TIMER, id, 1), LoadItemHandle(HASH_TIMER, id, 2));
                    FlushChildHashtable(HASH_TIMER, id);
                    PauseTimer(expired);
                    DestroyTimer(expired);
                    expired = null;
                });
                t = null;
            }
            u = null;
            it = null;
        }

        // 同步登记持有者，托管时分配新版本，旧图安装单位监听。
        static method registerEvent(unit u) {
            integer i;
            integer n;
            if (u == null) { return; }
            if (managed) {
                SaveInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_DEPTH, 0);
                bump(u);
                if (requestMode) {
                    n = UnitInventorySize(u);
                    for (0 <= i < n) { mark(UnitItemInSlot(u, i)); }
                }
                return;
            }
            if (trMain == null) {
                trMain = CreateTrigger();
                TriggerAddCondition(trMain, Condition(function thistype.legacyOrder));
            }
            TriggerRegisterUnitEvent(trMain, u, EVENT_UNIT_ISSUED_TARGET_ORDER);
        }
    }
}
//! endzinc
#endif
