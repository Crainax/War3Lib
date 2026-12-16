#ifndef ItemDecorateIncluded
#define ItemDecorateIncluded

//! zinc
/*
物品栏装饰。图标按实例保存，流光按实例优先、类型兜底。
各端一致写入装饰数据，本地仅重绘选中单位的常驻槽，并通知扩展面板自行刷新。
*/
#include "Crainax/core/table/Hash_ItemDefine.j"
#include "Crainax/core/constant/TypeConstant.j"
#include "Crainax/ui/constants/UIConstants.j" // UI常量


library ItemDecorate requires ItemBtns,HashTable {


    private trigger decorChanged = null; // 同步注册的装饰变更通知，不保存本地选择
    // 所有客户端初始化时按相同顺序注册。回调仅标记本地显示变化，禁止改同步状态或创建同步句柄。
    public function RegisterItemDecorateRefresh(code listener) {
        if (decorChanged == null) { decorChanged = CreateTrigger(); }
        TriggerAddCondition(decorChanged, Condition(listener));
    }

    // 同一解析顺序供常驻槽和扩展槽共用，实例流光优先。
    // 只读解析实例和类型流光，空物品或无装饰返回零。
    public function GetItemDecorateGrow(item it) -> growdata {
        integer id;
        if (it == null) { return 0; }
        id = LoadInteger(HASH_ITEM, GetHandleId(it), HASH_KEY_ITEM_GLOW);
        if (id == 0) { id = LoadInteger(HASH_TYPEID, GetItemTypeId(it), KEY_ITEM_TYPE_GROW); }
        return id;
    }

    // 本地应用常驻槽装饰，空槽清除旧图与流光。
    private function ApplyItemDecorToSlot (integer pos, item it) {
        integer id; string iconPath; integer gdId; growdata gd;
        if (pos < 1 || pos > 6) { return; }
        if (it != null) {
            id = GetHandleId(it);
            iconPath = LoadStr(HASH_ITEM, id, HASH_KEY_ITEM_ICON);
            if (iconPath != null && StringLength(iconPath) > 0) {
                itemBtns.icons[pos].setTexture(iconPath).show(true);
            } else {
                itemBtns.icons[pos].setTexture(UI_STRING_PATH_BLANK).show(false);
            }
            gdId = GetItemDecorateGrow(it);
            if (gdId != 0) {
                gd = gdId;
                itemBtns.icons[pos].grow(gd);
            } else {
                itemBtns.icons[pos].unGrow();
            }
        } else {
            itemBtns.icons[pos].setTexture(UI_STRING_PATH_BLANK);
            itemBtns.icons[pos].unGrow();
        }
    }


    // 同步设置实例贴图并通知显示层，空路径恢复默认。
    public function SetItemDecorateIcon (item it, string path) {
        integer id; unit sel; integer i; item cur;
        if (it == null) { return; }
        id = GetHandleId(it);
        if (path == null) {
            RemoveSavedString(HASH_ITEM, id, HASH_KEY_ITEM_ICON);
        } else {
            SaveStr(HASH_ITEM, id, HASH_KEY_ITEM_ICON, path);
        }

        // 即时刷新：若当前选中单位物品栏包含该物品，则更新对应槽位(注意,这是异步操作)
        sel = DzGetSelectedLeaderUnit();
        if (sel != null) {
            for (1 <= i <= 6) {
                cur = UnitItemInSlot(sel, i - 1);
                if (cur == it) {
                    ApplyItemDecorToSlot(i, it);
                }
            }
        }
        cur = null; sel = null;
        if (decorChanged != null) { TriggerEvaluate(decorChanged); }
    }

    // 同步写入实例流光，零值恢复类型默认并刷新。
    public function SetItemDecorateGrow (item it, growdata gd) {
        integer id; unit sel; integer i; item cur;
        if (it == null) { return; }
        id = GetHandleId(it);
        if (gd == 0) {
            RemoveSavedInteger(HASH_ITEM, id, HASH_KEY_ITEM_GLOW);
        } else {
            SaveInteger(HASH_ITEM, id, HASH_KEY_ITEM_GLOW, gd);
        }

        // 即时刷新(注意,这是异步操作)
        sel = DzGetSelectedLeaderUnit();
        if (sel != null) {
            for (1 <= i <= 6) {
                cur = UnitItemInSlot(sel, i - 1);
                if (cur == it) {
                    ApplyItemDecorToSlot(i, it);
                }
            }
        }
        cur = null; sel = null;
        if (decorChanged != null) { TriggerEvaluate(decorChanged); }
    }

    // 同步设置同类型物品的默认流光，零值清除。
    public function SetItemTypeDecorateGrow (integer itemTypeId, growdata gd) {
        unit sel; integer i; item cur;
        if (itemTypeId == 0) { return; }
        if (gd == 0) {
            RemoveSavedInteger(HASH_TYPEID, itemTypeId, KEY_ITEM_TYPE_GROW);
        } else {
            SaveInteger(HASH_TYPEID, itemTypeId, KEY_ITEM_TYPE_GROW, gd);
        }

        // 即时刷新当前选中单位上同类型物品的槽位(注意,这是异步操作)
        sel = DzGetSelectedLeaderUnit();
        if (sel != null) {
            for (1 <= i <= 6) {
                cur = UnitItemInSlot(sel, i - 1);
                if (cur != null && GetItemTypeId(cur) == itemTypeId) {
                    ApplyItemDecorToSlot(i, cur);
                }
            }
        }
        cur = null; sel = null;
        if (decorChanged != null) { TriggerEvaluate(decorChanged); }
    }

    // 同步将旧实例装饰转交新实例，通知可见槽重新取值。
    public function TransferItemDecorate (item fromItem, item toItem) {
        integer fromId; integer toId; string iconPath; integer gdId; unit sel; integer i; item cur;

        if (fromItem == null || toItem == null) { return; }

        fromId = GetHandleId(fromItem);
        toId = GetHandleId(toItem);

        // 读取源物品的装饰数据
        iconPath = LoadStr(HASH_ITEM, fromId, HASH_KEY_ITEM_ICON);
        gdId = LoadInteger(HASH_ITEM, fromId, HASH_KEY_ITEM_GLOW);

        // 将装饰数据写入目标物品
        if (iconPath != null) {
            SaveStr(HASH_ITEM, toId, HASH_KEY_ITEM_ICON, iconPath);
        } else {
            SaveStr(HASH_ITEM, toId, HASH_KEY_ITEM_ICON, "");
        }

        SaveInteger(HASH_ITEM, toId, HASH_KEY_ITEM_GLOW, gdId);

        // 清除源物品的装饰数据
        RemoveSavedString(HASH_ITEM, fromId, HASH_KEY_ITEM_ICON);
        RemoveSavedInteger(HASH_ITEM, fromId, HASH_KEY_ITEM_GLOW);

        // 即时刷新：若当前选中单位上有这两个物品，则更新对应槽位(注意,这是异步操作)
        sel = DzGetSelectedLeaderUnit();
        if (sel != null) {
            for (1 <= i <= 6) {
                cur = UnitItemInSlot(sel, i - 1);
                if (cur == fromItem) { ApplyItemDecorToSlot(i, fromItem); }
                if (cur == toItem)   { ApplyItemDecorToSlot(i, toItem); }
            }
        }
        cur = null; sel = null;
        if (decorChanged != null) { TriggerEvaluate(decorChanged); }
    }

    // 初始化常驻槽变更监听，只依据本地选择绘制。
    function onInit ()  {
        // 监听物品栏变化，更新对应槽位的装饰
        itemBtns.onItemUIChange(function () {
            integer pos; item it;
            pos = itemBtns.getCallbackPos();
            it  = itemBtns.getCallbackItem();
            if (pos < 1 || pos > 6) { it = null; return; }
            ApplyItemDecorToSlot(pos, it);
            it = null;
        });
    }
}

//! endzinc
#endif
