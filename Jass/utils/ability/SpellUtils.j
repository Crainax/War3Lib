#ifndef SpellUtilsIncluded
#define SpellUtilsIncluded

#include "Crainax/core/constant/HashTable.j"
#include "japi/YDWEAbilityState.j"
#include "Crainax/core/constant/JapiConstant.j"
#include "Crainax/core/table/Hash_AbilityDefine.j"
#include "Crainax/ui/native/AbilityDecorateData.j"
#include "Crainax/utils/ability/AbilityBinding.j"

//! zinc
/*
技能相关的工具类
*/
library SpellUtils requires HashTable, MathUtils, PlayerHeroAttr, AbilityDecorateData, AbilityBinding {

	// ====== Lua 交互：Ubertip 扩展 ======
	// 通过全局变量 + 触发器与 Lua 通信：
	// 对应脚本：script/depends/slk/spellutils.lua
	public trigger spellutilsUberTip_tr = null;
	public integer spellutilsUberTip_id = 0;
	public integer spellutilsUberTip_level = 0;
	public boolean spellutilsUberTip_item = false;
	public string spellutilsUberTip_result = "";
    // Tooltip数值只读桥接，Lua初始化时全端注册，查询不创建同步句柄。
    public trigger spellutilsTooltipNumber_tr = null;
    public integer spellutilsTooltipNumber_id = 0;
    public integer spellutilsTooltipNumber_level = 1;
    public string spellutilsTooltipNumber_field = "";
    public real spellutilsTooltipNumber_result = 0;


	// ====== 技能属性：被动强化变更回调 ======
	private trigger spellPassiveRateChangedTr = null;
	private player spellPassiveRateChangedPlayer = null;
	private unit spellPassiveRateChangedUnit = null;
	private integer spellPassiveRateChangedAbilityID = 0;
	private boolean spellPassiveRateChangedAll = false;

	private real playerSpellPassiveRate[];

	private function LoadAbilityReal(unit u, integer abilityID, integer childKey, real defaultValue) -> real {
		integer parentKey;
        abilityID = ResolveAbilityBinding(u, abilityID);

		if (u == null || abilityID == 0) { return defaultValue; }

		parentKey = GetAbilityHashKey(u, abilityID);
		if (parentKey == 0 || !HaveSavedReal(HASH_ABILITY, parentKey, childKey)) {
			return defaultValue;
		}
		return LoadReal(HASH_ABILITY, parentKey, childKey);
	}

	private function SaveAbilityReal(unit u, integer abilityID, integer childKey, real value, real emptyValue) {
		integer parentKey;
        abilityID = ResolveAbilityBinding(u, abilityID);

		if (u == null || abilityID == 0) { return; }

		parentKey = GetAbilityHashKey(u, abilityID);
		if (parentKey == 0) { return; }

		if (value == emptyValue) {
			if (HaveSavedReal(HASH_ABILITY, parentKey, childKey)) {
				RemoveSavedReal(HASH_ABILITY, parentKey, childKey);
			}
		} else {
			SaveReal(HASH_ABILITY, parentKey, childKey, value);
		}
	}

	private function LoadAbilityInteger(unit u, integer abilityID, integer childKey, integer defaultValue) -> integer {
		integer parentKey;
        abilityID = ResolveAbilityBinding(u, abilityID);

		if (u == null || abilityID == 0) { return defaultValue; }

		parentKey = GetAbilityHashKey(u, abilityID);
		if (parentKey == 0 || !HaveSavedInteger(HASH_ABILITY, parentKey, childKey)) {
			return defaultValue;
		}
		return LoadInteger(HASH_ABILITY, parentKey, childKey);
	}

	private function SaveAbilityInteger(unit u, integer abilityID, integer childKey, integer value, integer emptyValue) {
		integer parentKey;
        abilityID = ResolveAbilityBinding(u, abilityID);

		if (u == null || abilityID == 0) { return; }

		parentKey = GetAbilityHashKey(u, abilityID);
		if (parentKey == 0) { return; }

		if (value == emptyValue) {
			if (HaveSavedInteger(HASH_ABILITY, parentKey, childKey)) {
				RemoveSavedInteger(HASH_ABILITY, parentKey, childKey);
			}
		} else {
			SaveInteger(HASH_ABILITY, parentKey, childKey, value);
		}
	}

	private function FireSpellPassiveRateChanged(player p, unit u, integer abilityID, boolean isAll) {
		if (spellPassiveRateChangedTr == null) { return; }

		spellPassiveRateChangedPlayer = p;
		spellPassiveRateChangedUnit = u;
		spellPassiveRateChangedAbilityID = abilityID;
		spellPassiveRateChangedAll = isAll;
		TriggerEvaluate(spellPassiveRateChangedTr);
		spellPassiveRateChangedPlayer = null;
		spellPassiveRateChangedUnit = null;
		spellPassiveRateChangedAbilityID = 0;
		spellPassiveRateChangedAll = false;
	}

	private function GetRoundedPercent(real value) -> integer {
		return R2I(RAbsBJ(value) * 100.0 + 0.5);
	}

	private function FormatAbilityDecoratePercentLine(string label, real value) -> string {
		string sign;

		if (value >= 0.0) {
			sign = "+";
		} else {
			sign = "-";
		}

		return "|cFFFACC15" + label + ":|r|cFF00FFFB" + sign + I2S(GetRoundedPercent(value)) + "%|r";
	}

	private function RefreshAbilityDecorateCustomPercent(unit u, integer abilityID, integer childKey, string label, real value) {
		integer parentKey; integer stringId; integer newStringId;

		abilityID = ResolveAbilityBinding(u, abilityID);
		if (u == null || abilityID == 0) { return; }

		parentKey = GetAbilityHashKey(u, ResolveAbilityBinding(u, abilityID));
		if (parentKey == 0) { return; }

		if (HaveSavedInteger(HASH_ABILITY, parentKey, childKey)) {
			stringId = LoadInteger(HASH_ABILITY, parentKey, childKey);
		} else {
			stringId = 0;
		}

		if (GetRoundedPercent(value) == 0) {
			if (stringId != 0) {
				RemoveAbilityDecorateCustomString(u, abilityID, stringId);
				RemoveSavedInteger(HASH_ABILITY, parentKey, childKey);
			}
			return;
		}

		if (stringId != 0 && SetAbilityDecorateCustomStringById(u, abilityID, stringId, FormatAbilityDecoratePercentLine(label, value))) {
			return;
		}

		newStringId = AddAbilityDecorateCustomString(u, abilityID, FormatAbilityDecoratePercentLine(label, value));
		if (newStringId != 0) {
			SaveInteger(HASH_ABILITY, parentKey, childKey, newStringId);
		}
	}

	//异步获取当前单位的指定xy位置的技能id
	// param x    x坐标
	// param y    y坐标
	// return 技能id
	public function GetCurrentXYAbility (integer x,integer y)    -> integer {
		return S2I(EXExecuteScript("(require 'jass.message').button("+I2S(x)+", "+I2S(y)+")"));
	}

	//异步获取当前单位的指定xy位置的指令id（Lua 第二返回值）
	// param x    x坐标
	// param y    y坐标
	// return 指令id
	public function GetCurrentXYAbilityOrder (integer x,integer y)    -> integer {
		return S2I(EXExecuteScript("select(2, (require 'jass.message').button("+I2S(x)+", "+I2S(y)+"))"));
	}


	//获取技能提示工具 - 扩展
	//获取技能图标
	public function GetAbilityArt (integer id)    -> string {
		return YDWEGetObjectPropertyString(YDWE_OBJECT_TYPE_ABILITY, id, "Art");
	}

	//获取提示工具 - 学习
	public function GetAbilityResearchTip (integer id)    -> string {
		return YDWEGetObjectPropertyString(YDWE_OBJECT_TYPE_ABILITY, id, "ResearchTip");
	}

	//获取冷却数值
	public function GetAbilityCool (integer id,integer level)    -> real {
		return YDWEGetObjectPropertyReal(YDWE_OBJECT_TYPE_ABILITY, id, "Cool1");
	}

    // Tooltip只读物编快照：Lua合并SLK四级列与W3A覆盖，支持正式多等级技能。
    private function TooltipAbilityNumber(integer id, integer level, string field) -> real {
        integer maximum;
        if (id == 0) { return 0.0; }
        level=IMaxBJ(1,level);
        if (spellutilsTooltipNumber_tr != null) {
            spellutilsTooltipNumber_id=id; spellutilsTooltipNumber_level=level;
            spellutilsTooltipNumber_field=field; spellutilsTooltipNumber_result=0;
            TriggerEvaluate(spellutilsTooltipNumber_tr);
            return RMaxBJ(0,spellutilsTooltipNumber_result);
        }
        // 无Lua桥接的原生探针仍支持平铺字段；不改旧玩法查询语义。
        maximum=YDWEGetObjectPropertyInteger(YDWE_OBJECT_TYPE_ABILITY,id,"levels");
        if (maximum>0) { level=IMinBJ(level,maximum); }
        return RMaxBJ(0,YDWEGetObjectPropertyReal(YDWE_OBJECT_TYPE_ABILITY,id,field+I2S(level)));
    }
    public function GetAbilityManaCostAtLevel(integer id, integer level) -> integer {
        return R2I(TooltipAbilityNumber(id,level,"Cost"));
    }
    public function GetAbilityCooldownAtLevel(integer id, integer level) -> real {
        return TooltipAbilityNumber(id,level,"Cool");
    }
    // 有施法距离时显示距离；无距离的光环/范围技能显示影响区域。
    public function GetAbilityRangeAtLevel(integer id, integer level) -> real {
        real value=TooltipAbilityNumber(id,level,"Rng");
        if (value<=0) { value=TooltipAbilityNumber(id,level,"Area"); }
        return value;
    }

	//获取1级魔法消耗
	public function GetAbilityManaCost(integer id) -> integer {
		integer cost;

		cost = YDWEGetObjectPropertyInteger(YDWE_OBJECT_TYPE_ABILITY, id, "Cost1");
		if (cost <= 0) {
			cost = YDWEGetObjectPropertyInteger(YDWE_OBJECT_TYPE_ABILITY, id, "Cost");
		}
		return cost;
	}

	public function SetAbilityVirtualLevel(unit u, integer abilityID, integer level) {
		SaveAbilityInteger(u, abilityID, HASH_CHILD_SALT_ABILITY_VIRTUAL_LEVEL, level, 0);
	}

	public function GetAbilityVirtualLevel(unit u, integer abilityID) -> integer {
		return LoadAbilityInteger(u, abilityID, HASH_CHILD_SALT_ABILITY_VIRTUAL_LEVEL, 0);
	}

	public function ClearAbilityVirtualLevel(unit u, integer abilityID) {
		SaveAbilityInteger(u, abilityID, HASH_CHILD_SALT_ABILITY_VIRTUAL_LEVEL, 0, 0);
	}

	//获取技能介绍（支持按等级获取）
	// param id     技能id
	// param level  技能等级（从1开始），当 SLK 中为 table 时，取第 level 个元素
	// return       对应等级的 Ubertip 文本；不存在则返回空字符串
	private function ReadObjectUberTip(integer id, integer level, boolean itemType) -> string {
		spellutilsUberTip_item = itemType;
		// 设置参数，触发 Lua 侧逻辑
		spellutilsUberTip_id = id;
		spellutilsUberTip_level = level;
		spellutilsUberTip_result = "";

		if (spellutilsUberTip_tr != null) {
			TriggerEvaluate(spellutilsUberTip_tr);
		}

		return spellutilsUberTip_result;
	}
    public function GetAbilityUberTip(integer id, integer level) -> string {
        return ReadObjectUberTip(id,level,false);
    }
    public function GetItemTypeUberTip(integer id) -> string {
        return ReadObjectUberTip(id,1,true);
    }

    // 最大冷却按单位/按钮保存；保留当前剩余值，切换来源不会免费重置CD。
    public function SetAbilityDynamicMaxCooldown(unit u, integer abilityID, real maximum) -> boolean {
        integer key = GetAbilityHashKey(u, abilityID);
        SaveReal(HASH_ABILITY, key, HASH_CHILD_SALT_COOL_BASE_MAX, RMaxBJ(0.0, maximum));
        return DzSetUnitAbilityCool(u, abilityID, DzGetUnitAbilityCool(u, abilityID), RMaxBJ(0.0, maximum));
    }

	// 刷新技能CD
	public function RefreshAbility (unit u,integer id)    -> nothing {
		integer level;
        integer key;
        integer manaCost;
        boolean bound;
        id = ResolveAbilityBinding(u, id);
        level = GetUnitAbilityLevel(u, id);
		if (level < 1) {return ;}
        bound = GetAbilityBindingSource(u, id) != id;
        manaCost = YDWEGetUnitAbilityDataInteger(u, id, level, ABILITY_DATA_COST);
		UnitRemoveAbility(u,id);
		UnitAddAbility(u,id);
		SetUnitAbilityLevel(u,id,level);
        // 镜像模板的物编耗蓝为0，重建按钮必须恢复实例的动态耗蓝。
        if (bound) { DzSetUnitAbilityCost(u, id, manaCost); }
        key = GetAbilityHashKey(u, id);
        if (HaveSavedReal(HASH_ABILITY, key, HASH_CHILD_SALT_COOL_BASE_MAX)) {
            DzSetUnitAbilityCool(u, id, 0.0, LoadReal(HASH_ABILITY, key, HASH_CHILD_SALT_COOL_BASE_MAX));
        }
	}

	// 给英雄加技能永久性
	public function UnitAddAbilityP(unit u, integer i) {
		UnitAddAbility(u, i);
		UnitMakeAbilityPermanent(u, true, i);
	}

	// ====== 技能最终伤害 ======
	private function GetAbilitySpellFinalDamageRateUp(unit u, integer abilityID) -> real {
		return LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_UP, 1.0);
	}

	private function GetAbilitySpellFinalDamageRateDown(unit u, integer abilityID) -> real {
		return LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_DOWN, 1.0);
	}

	public function GetAbilitySpellFinalDamageRate(unit u, integer abilityID) -> real {
		if (u == null || abilityID == 0) { return 1.0; }
		return RMaxBJ(0.0, GetAbilitySpellFinalDamageRateUp(u, abilityID) * GetAbilitySpellFinalDamageRateDown(u, abilityID));
	}

	public function AddAbilitySpellFinalDamageRateUp(unit u, integer abilityID, real value) {
		real multiplier; real v;

		if (u == null || abilityID == 0 || value == 0.0) { return; }

		multiplier = GetAbilitySpellFinalDamageRateUp(u, abilityID);
		if (value > 0.0) {
			multiplier = multiplier * (1.0 + value);
		} else {
			v = -value;
			multiplier = multiplier / (1.0 + v);
		}
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_UP, multiplier, 1.0);
		RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_STRING_ID, "技能最终伤害", GetAbilitySpellFinalDamageRate(u, abilityID) - 1.0);
	}

	public function AddAbilitySpellFinalDamageRateDown(unit u, integer abilityID, real value) {
		real multiplier; real v; real denom;

		if (u == null || abilityID == 0 || value == 0.0) { return; }
		if (value >= 1.0 || value <= -1.0) { return; }

		multiplier = GetAbilitySpellFinalDamageRateDown(u, abilityID);
		if (value > 0.0) {
			multiplier = multiplier * (1.0 - value);
		} else {
			v = -value;
			denom = 1.0 - v;
			if (denom <= 0.0) { return; }
			multiplier = multiplier / denom;
		}
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_DOWN, multiplier, 1.0);
		RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_STRING_ID, "技能最终伤害", GetAbilitySpellFinalDamageRate(u, abilityID) - 1.0);
	}

	public function GetTotalSpellFinalDamageRate(unit u, integer abilityID) -> real {
		if (u == null) { return 1.0; }
		return plyaerHeroAttr.getTotalSpellFinalDamageRate(GetOwningPlayer(u)) * GetAbilitySpellFinalDamageRate(u, abilityID);
	}

	// ====== 技能范围 ======
	public function GetAbilitySpellRangeRate(unit u, integer abilityID) -> real {
		real up; real down;

		if (u == null || abilityID == 0) { return 1.0; }

		up = LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_UP, 0.0);
		down = LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_DOWN, 0.0);
		return RMaxBJ(0.0, (1.0 + up) * (1.0 - down));
	}

	public function AddAbilitySpellRangeRateUp(unit u, integer abilityID, real value) {
		real rate;

		if (u == null || abilityID == 0 || value == 0.0) { return; }

		rate = LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_UP, 0.0) + value;
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_UP, rate, 0.0);
		RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_STRING_ID, "技能范围增加", GetAbilitySpellRangeRate(u, abilityID) - 1.0);
	}

	public function AddAbilitySpellRangeRateDown(unit u, integer abilityID, real value) {
		real rate;

		if (u == null || abilityID == 0 || value == 0.0) { return; }

		rate = RealAdd(LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_DOWN, 0.0), value);
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_DOWN, rate, 0.0);
		RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_STRING_ID, "技能范围增加", GetAbilitySpellRangeRate(u, abilityID) - 1.0);
	}

	// ====== 被动强化 ======
	public function AddPlayerSpellPassiveRate(player p, real value) {
		integer pid;

		if (p == null || value == 0.0) { return; }

		pid = GetConvertedPlayerId(p);
		playerSpellPassiveRate[pid] += value;
		FireSpellPassiveRateChanged(p, null, 0, true);
	}

	public function GetPlayerSpellPassiveRate(player p) -> real {
		if (p == null) { return 0.0; }
		return playerSpellPassiveRate[GetConvertedPlayerId(p)];
	}

	public function GetAbilitySpellPassiveRate(unit u, integer abilityID) -> real {
		return LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_RATE, 0.0);
	}

	public function AddAbilitySpellPassiveRate(unit u, integer abilityID, real value) {
		real rate;

		if (u == null || abilityID == 0 || value == 0.0) { return; }

		rate = LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_RATE, 0.0) + value;
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_RATE, rate, 0.0);
		RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_STRING_ID, "技能被动强化", GetAbilitySpellPassiveRate(u, abilityID));
		FireSpellPassiveRateChanged(GetOwningPlayer(u), u, abilityID, false);
	}

	public function GetTotalSpellPassiveRate(unit u, integer abilityID) -> real {
		if (u == null) { return 1.0; }
		return RMaxBJ(0.01, 1.0 + GetPlayerSpellPassiveRate(GetOwningPlayer(u)) + GetAbilitySpellPassiveRate(u, abilityID));
	}

	public function HasAbilitySpellPassiveAppliedRate(unit u, integer abilityID) -> boolean {
		integer parentKey;

		if (u == null || abilityID == 0) { return false; }

		parentKey = GetAbilityHashKey(u, ResolveAbilityBinding(u, abilityID));
		if (parentKey == 0) { return false; }
		return HaveSavedReal(HASH_ABILITY, parentKey, HASH_CHILD_SALT_SPELL_PASSIVE_APPLIED_RATE);
	}

	public function SetAbilitySpellPassiveAppliedRate(unit u, integer abilityID, real value) {
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_APPLIED_RATE, value, 0.0);
	}

	public function GetAbilitySpellPassiveAppliedRate(unit u, integer abilityID) -> real {
		return LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_APPLIED_RATE, 0.0);
	}

	public function ClearAbilitySpellPassiveAppliedRate(unit u, integer abilityID) {
		SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_APPLIED_RATE, 0.0, 0.0);
	}

	// 只迁移外部持久属性。调用方须先撤销旧技能自身效果及独立等级强化。
	// restoreBeforeInit 仅用于尚未初始化的目标；不触发被动回调、不复制 applied/CD/UI 缓存。
	public struct abilityAttributeSnapshot {
		private real finalUp;
		private real finalDown;
		private real rangeUp;
		private real rangeDown;
		private real passive;

		static method capture(unit u, integer abilityID) -> thistype {
			thistype this = thistype.allocate();
			this.captureFrom(u, abilityID);
			return this;
		}

		method captureFrom(unit u, integer abilityID) {
			this.finalUp = GetAbilitySpellFinalDamageRateUp(u, abilityID);
			this.finalDown = GetAbilitySpellFinalDamageRateDown(u, abilityID);
			this.rangeUp = LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_UP, 0.0);
			this.rangeDown = LoadAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_DOWN, 0.0);
			this.passive = GetAbilitySpellPassiveRate(u, abilityID);
		}

		method restoreBeforeInit(unit u, integer abilityID) {
			SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_UP, this.finalUp, 1.0);
			SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_DOWN, this.finalDown, 1.0);
			SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_UP, this.rangeUp, 0.0);
			SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_DOWN, this.rangeDown, 0.0);
			SaveAbilityReal(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_RATE, this.passive, 0.0);
			ClearAbilitySpellPassiveAppliedRate(u, abilityID);
			RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_FINAL_DAMAGE_STRING_ID, "技能最终伤害", GetAbilitySpellFinalDamageRate(u, abilityID) - 1.0);
			RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_RANGE_STRING_ID, "技能范围增加", GetAbilitySpellRangeRate(u, abilityID) - 1.0);
			RefreshAbilityDecorateCustomPercent(u, abilityID, HASH_CHILD_SALT_SPELL_PASSIVE_STRING_ID, "技能被动强化", this.passive);
		}
	}

	public function RegisterSpellPassiveRateChanged(code func) {
		if (spellPassiveRateChangedTr == null) {
			spellPassiveRateChangedTr = CreateTrigger();
		}
		TriggerAddCondition(spellPassiveRateChangedTr, Condition(func));
	}

	public function GetSpellPassiveRateChangedPlayer() -> player { return spellPassiveRateChangedPlayer; }
	public function GetSpellPassiveRateChangedUnit() -> unit { return spellPassiveRateChangedUnit; }
	public function GetSpellPassiveRateChangedAbilityID() -> integer { return spellPassiveRateChangedAbilityID; }
	public function IsSpellPassiveRateChangedAll() -> boolean { return spellPassiveRateChangedAll; }

	function onInit () {
		// 初始化 Lua 侧的 spellutils.lua（通过 Cheat 调用）
		// 对应脚本路径：script/depends/slk/spellutils.lua
		#if defined(WAR3_INNER_JAPI)
		AbilityId("exec-lua:depends.slk.spellutils");
		#else
		Cheat("exec-lua:depends.slk.spellutils");
		#endif
	}

}

//! endzinc
#endif
