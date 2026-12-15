#ifndef ItemTransportIncluded
#define ItemTransportIncluded

#include "Crainax/core/table/Hash_UnitDefine.j"

//! zinc
/*
注册和回调槽号从 1 开始。旧图保留原始命令监听。
托管图在 DzStartManageInventory 成功后、注册单位前调用 enableManaged。
同格事件和业务层同步送达的两次右键意图必须在短窗口内配对，顺序不限。
本模块不读取本地鼠标、选择、UI、帧时钟或跨端句柄数值。
*/
library ItemTransport requires HashTable, UnitHashTable {

    public struct itemTransport [] {
        private static trigger trMain = null;
        private static trigger callback = null;
        private static unit uArgs = null;
        private static integer posArgs = 0;
        private static item itArgs = null;

        private static boolean managed = false;
        private static integer serial = 0;
        private static timer deadline[];
        private static unit source[];
        private static integer position[];
        private static item cargo[];
        private static integer stamp[];
        private static integer signal[]; // 1 同格，2 双击意图，3 已匹配

        static method registerCallBack(code func) {
            if (callback == null) { callback = CreateTrigger(); }
            TriggerAddCondition(callback, Condition(func));
        }
        static method getCallbackUnit() -> unit { return uArgs; }
        static method getCallbackPosition() -> integer { return posArgs; }
        static method getCallbackItem() -> item { return itArgs; }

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
        static method revision(unit u) -> integer {
            if (!managed || u == null || GetUnitTypeId(u) == 0) { return 0; }
            return LoadInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_REVISION);
        }

        private static method bump(unit u) {
            serial += 1;
            SaveInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_REVISION, serial);
        }

        static method isSuppressed(unit u) -> boolean {
            return managed && LoadInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_DEPTH) > 0;
        }

        // 按单位嵌套，整理不会吞掉其他玩家的请求。开始时使排队中的旧意图失效。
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

        private static method accept(unit u, integer pos, integer kind) {
            integer pid;
            integer rev = revision(u);
            item it;
            if (rev == 0 || uArgs != null || isSuppressed(u) || pos < 1 || pos > UnitInventorySize(u)) { return; }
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
            if (sender == null || rev <= 0 || revision(u) != rev || GetOwningPlayer(u) != sender) { return; }
            accept(u, pos, 2);
        }

        static method enableManaged() {
            integer i;
            trigger changed;
            if (managed || trMain != null) { return; }
            managed = true;
            trMain = CreateTrigger();
            changed = CreateTrigger();
            for (0 <= i < MAX_PLAYER_COUNT) {
                source[i] = null;
                cargo[i] = null;
                position[i] = 0;
                stamp[i] = 0;
                signal[i] = 0;
                deadline[i] = CreateTimer();
                SaveInteger(HASH_TIMER, GetHandleId(deadline[i]), 1, i);
                DzTriggerRegisterPlayerUnitSwapItemSlotEvent(trMain, Player(i));
                TriggerRegisterPlayerUnitEvent(changed, Player(i), EVENT_PLAYER_UNIT_PICKUP_ITEM, null);
                TriggerRegisterPlayerUnitEvent(changed, Player(i), EVENT_PLAYER_UNIT_DROP_ITEM, null);
                TriggerRegisterPlayerUnitEvent(changed, Player(i), EVENT_PLAYER_UNIT_USE_ITEM, null);
            }
            TriggerAddCondition(changed, Condition(function() {
                unit u = GetTriggerUnit();
                if (revision(u) != 0) { bump(u); }
                u = null;
            }));
            TriggerAddCondition(trMain, Condition(function() {
                unit u = GetTriggerUnit();
                integer fromSlot = DzGetSwapItemSlotEventFromSlotID();
                if (revision(u) > 0 && !isSuppressed(u)) {
                    if (fromSlot == DzGetSwapItemSlotEventToSlotID()) { accept(u, fromSlot + 1, 1); }
                    else { bump(u); }
                }
                u = null;
            }));
            changed = null;
        }

        // 旧图只装原来的单位命令监听。经典拖拽命令紧跟 dropitem，按实际源槽核对。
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

        static method registerEvent(unit u) {
            if (u == null) { return; }
            if (managed) {
                SaveInteger(HASH_UNIT, GetHandleId(u), KEY_UNIT_TRANSPORT_DEPTH, 0);
                bump(u);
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
