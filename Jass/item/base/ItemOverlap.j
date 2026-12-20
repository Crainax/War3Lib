#ifndef ItemOverlapIncluded
#define ItemOverlapIncluded

#include "Crainax/core/table/Hash_ItemDefine.j"

//! zinc
/*
物品叠加系统
*/
library ItemOverlap requires HashTable {

    public type itemOverlapSize extends function(unit) -> integer;

    public struct itemOverlap [] {
        private static itemOverlapSize sizeQuery = 0;

        // 同步回调只读有效格数。未接入逻辑背包的地图仍使用原生容量。
        public static method setSizeQuery(itemOverlapSize query) {
            sizeQuery = query;
        }

        // 注册表：记录可叠加的物品类型
        private static integer regTypeIds[];
        private static integer regCount = 0;

        // 在注册表中查找 typeId，返回索引（未找到返回 0）
        private static method findIndexByType(integer typeId) -> integer {
            integer i;
            for (1 <= i <= itemOverlap.regCount) {
                if (itemOverlap.regTypeIds[i] == typeId) {
                    return i;
                }
            }
            return 0;
        }

        // 对外接口：注册可叠加物品类型（无限叠加）
        public static method register(integer typeId) -> boolean {
            if (typeId == 0) { return false; }
            if (itemOverlap.findIndexByType(typeId) != 0) { return true; }
            itemOverlap.regCount += 1;
            itemOverlap.regTypeIds[itemOverlap.regCount] = typeId;
            return true;
        }

        // 仅返回允许合并的既有槽号（从 1 开始）。发物预检和原生拾取共用同一规则。
        public static method stackSlot(unit u, item it) -> integer {
            integer i;
            integer n;
            integer id;
            item other;
            if (u == null || it == null || GetItemType(it) != ITEM_TYPE_CHARGED
                || LoadBoolean(HASH_ITEM, GetHandleId(it), HASH_KEY_ITEM_HIDDEN_STORAGE)
                || (GetItemPlayer(it) != Player(PLAYER_NEUTRAL_PASSIVE) && GetItemPlayer(it) != GetOwningPlayer(u))) { return 0; }
            id = GetItemTypeId(it);
            if (id == 0 || findIndexByType(id) == 0) { return 0; }
            n = UnitInventorySize(u);
            if (sizeQuery != 0) { n = IMinBJ(n, sizeQuery.evaluate(u)); }
            for (0 <= i < n) {
                other = UnitItemInSlot(u, i);
                if (other != null && other != it && GetItemTypeId(other) == id) {
                    other = null;
                    return i + 1;
                }
            }
            other = null;
            return 0;
        }

        // 调用者负责验证来源。物理槽全满时脚本可在卸下来源后走同一合并路径。
        public static method merge(unit u, item it) -> boolean {
            integer pos = stackSlot(u, it);
            item other;
            if (pos == 0) { return false; }
            other = UnitItemInSlot(u, pos - 1);
            SetItemCharges(other, GetItemCharges(other) + IMaxBJ(1, GetItemCharges(it)));
            RemoveItem(it);
            other = null;
            return true;
        }

        static method onInit () {
            trigger tr = CreateTrigger();
            integer i;
            for (0 <= i < MAX_PLAYER_COUNT) {
                TriggerRegisterPlayerUnitEvent(tr, Player(i), EVENT_PLAYER_UNIT_PICKUP_ITEM, null);
            }
            TriggerAddCondition(tr, Condition(function () {
                itemOverlap.merge(GetManipulatingUnit(), GetManipulatedItem());
            }));
            tr = null;
        }
    }
}
//! endzinc
#endif
