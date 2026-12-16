#ifndef KKPREINCLUDE
#define KKPREINCLUDE

#include "BlizzardAPI.j"
#include "KKAPI.j"

library LBKKPRE

    native DzSetUnitInventorySize                  takes unit whichUnit, integer size returns boolean

    native DzUnitAddBuffBHcaV2                      takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real damage, real moveSpeed, real attackSpeed, integer stackType returns boolean
    native DzUnitAddBuffBcri                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed, real attackReduce returns boolean
    native DzUnitAddBuffBcy2                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBcyc                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBroa                        takes unit target, integer buffId, integer level, integer priority, real duration, real attack, real armor, real lifeRegen, real manaRegen returns boolean
    native DzUnitAddBuffBNbr                        takes unit target, integer buffId, integer level, integer priority, real duration, real attack, real armor, real lifeRegen, real manaRegen returns boolean
    native DzUnitAddBuffBEst                        takes unit target, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBEsh                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real damage, real interval, real moveSpeed, real attackSpeed, real decay returns boolean
    native DzUnitAddBuffBNsi                        takes unit target, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed, integer disableType, real missChance returns boolean
    native DzUnitAddBuffBUsl                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBUsp                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBNdc                        takes unit target, unit source, integer buffId, integer level, integer priority, integer unitId returns boolean
    native DzUnitAddBuffBslo                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed returns boolean
    native DzUnitAddBuffBspe                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed returns boolean
    native DzUnitAddBuffBNss                        takes unit target, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBspl                        takes unit target, integer buffId, integer level, integer priority, real duration, real damageShare returns boolean
    native DzUnitAddBuffBEsv                        takes unit target, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBvng                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBOsf                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBIsh                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBstt                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBBAR                        takes unit target, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBsha                        takes unit target, integer buffId, integer level, integer priority, real duration, player owner, integer detectionType returns boolean
    native DzUnitAddBuffBdvv                        takes unit target, integer buffId, integer level, integer priority, real duration, player owner, integer detectionType returns boolean
    native DzUnitAddBuffBbar2                       takes unit target, integer buffId, integer level, integer priority, real duration, real armor returns boolean
    native DzUnitAddBuffBprv                        takes unit target, integer buffId, integer level, integer priority, real duration, integer playerMask returns boolean
    native DzUnitAddBuffBHav                        takes unit target, integer buffId, integer level, integer priority, real duration, real armor, real life, integer attack, real magicReduce returns boolean
    native DzUnitAddBuffBrpl                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBrpm                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration returns boolean
    native DzUnitAddBuffBoar                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer percentage, real regen returns boolean
    native DzUnitAddBuffBarm                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer percentage, real regen returns boolean
    native DzUnitAddBuffBabr                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer percentage, real regen returns boolean
    native DzUnitAddBuffBHab                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer percentage, real regen returns boolean
    native DzUnitAddBuffBOac                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer melee, integer ranged, integer percentage, real attack returns boolean
    native DzUnitAddBuffBakb                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer melee, integer ranged, integer percentage, real attack returns boolean
    native DzUnitAddBuffBEar                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer melee, integer ranged, integer percentage, real attack returns boolean
    native DzUnitAddBuffBHad                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer percentage, real armor returns boolean
    native DzUnitAddBuffBOae                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed returns boolean
    native DzUnitAddBuffBasl                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed returns boolean
    native DzUnitAddBuffBEah                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real reflected, integer percentage returns boolean
    native DzUnitAddBuffBUau                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, integer percentage, real moveSpeed, real lifeRegen returns boolean
    native DzUnitAddBuffBUav                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real lifeSteal returns boolean
    native DzUnitAddBuffBNtm                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, player owner, real gold, real lumber, integer bonus returns boolean
    native DzUnitAddBuffBHbd                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real damage returns boolean
    native DzUnitAddBuffBpxf                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real damage returns boolean
    native DzUnitAddBuffBapl                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real damage returns boolean
    native DzUnitAddBuffBchd                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveUpdates, real attackUpdates, real unitParalyze, real heroParalyze returns boolean
    native DzUnitAddBuffBdbb                        takes unit target, integer buffId, integer level, integer priority, real duration, real lifeLimit, real manaLimit, real lifeDecay, real manaDecay, real lifeOffset, real manaOffset, integer lifePercentage, integer manaPercentage, real lifeBonus, real manaBonus returns boolean
    native DzUnitAddBuffBdbl                        takes unit target, integer buffId, integer level, integer priority, real duration, real lifeLimit, real manaLimit, real lifeDecay, real manaDecay, real lifeOffset, real manaOffset, integer lifePercentage, integer manaPercentage, real lifeBonus, real manaBonus returns boolean
    native DzUnitAddBuffBdbm                        takes unit target, integer buffId, integer level, integer priority, real duration, real lifeLimit, real manaLimit, real lifeDecay, real manaDecay, real lifeOffset, real manaOffset, integer lifePercentage, integer manaPercentage, real lifeBonus, real manaBonus returns boolean
    native DzUnitAddBuffBcrs                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real missChance returns boolean
    native DzUnitAddBuffBHca                        takes unit target, unit source, integer buffId, integer level, integer priority, real duration, real moveSpeed, real attackSpeed, integer stackType returns boolean

    native DzCommandBarResize                       takes integer row, integer col returns nothing
    native DzGetCommandBarButton                    takes integer x, integer y returns integer
    native DzConvertForce2PlayerIdMark              takes force whichForce returns integer

    native DzTriggerRegisterPlayerUnitBuffAcquireEvent takes trigger whichTrigger, player whichPlayer returns event
    native DzTriggerRegisterPlayerUnitBuffLoseEvent    takes trigger whichTrigger, player whichPlayer returns event
    native DzGetTriggerBuffId                       takes nothing returns integer
    native DzGetTriggerBuffLevel                    takes nothing returns integer
    native DzGetTriggerBuffUnit                     takes nothing returns unit

    native DzSetItemArt takes item whichItem, string art returns boolean
    native DzGetItemArt takes item whichItem returns string
    native DzSetItemTip takes item whichItem, string tip returns boolean
    native DzGetItemTip takes item whichItem returns string
    native DzSetItemUberTip takes item whichItem, string ubertip returns boolean
    native DzGetItemUberTip takes item whichItem returns string
    native DzSetItemUpdate takes item whichItem returns nothing
    native DzSetItemAbilityRange takes item whichItem, integer slot_index, real range returns boolean
    native DzGetItemAbilityRange takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityArea takes item whichItem, integer slot_index, real area returns boolean
    native DzGetItemAbilityArea takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataA takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataA takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataB takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataB takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataC takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataC takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataD takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataD takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataE takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataE takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataF takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataF takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataG takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataG takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataH takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataH takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDataI takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDataI takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityCastTime takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityCastTime takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityDuration takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityDuration takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityHeroDuration takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityHeroDuration takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityCastPoint takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityCastPoint takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityBackSwing takes item whichItem, integer slot_index, real value returns boolean
    native DzGetItemAbilityBackSwing takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityCool takes item whichItem, integer slot_index, real cool, real max_cool returns boolean
    native DzGetItemAbilityCool takes item whichItem, integer slot_index returns real
    native DzGetItemAbilityMaxCool takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityTargs takes item whichItem, integer slot_index, integer target_flags returns boolean
    native DzGetItemAbilityTargs takes item whichItem, integer slot_index returns integer
    native DzSetItemAbilityCost takes item whichItem, integer slot_index, integer cost returns boolean
    native DzGetItemAbilityCost takes item whichItem, integer slot_index returns integer
    native DzSetItemAbilityReqLevel takes item whichItem, integer slot_index, integer required_level returns boolean
    native DzGetItemAbilityReqLevel takes item whichItem, integer slot_index returns integer

    native DzSetItemAbilitySpellBookList takes item whichItem, integer slot_index, string abil_list, boolean save_cooldown returns boolean
    native DzGetItemAbilitySpellBookList takes item whichItem, integer slot_index returns string
    native DzSetItemAbilitySpellBookAddAbility takes item whichItem, integer slot_index, integer add_abil_id returns boolean
    native DzSetItemAbilitySpellBookRemoveAbility takes item whichItem, integer slot_index, integer remove_abil_id returns boolean
    native DzSetItemAbilityMissileArt takes item whichItem, integer slot_index, string missile_art returns boolean
    native DzGetItemAbilityMissileArt takes item whichItem, integer slot_index returns string
    native DzSetItemAbilityMissileSpeed takes item whichItem, integer slot_index, real missile_speed returns boolean
    native DzGetItemAbilityMissileSpeed takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityMissileArc takes item whichItem, integer slot_index, real missile_arc returns boolean
    native DzGetItemAbilityMissileArc takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityMissileHoming takes item whichItem, integer slot_index, boolean missile_homing returns boolean
    native DzGetItemAbilityMissileHoming takes item whichItem, integer slot_index returns boolean
    native DzSetItemAbilityMissileCount takes item whichItem, integer slot_index, integer missile_count returns boolean
    native DzGetItemAbilityMissileCount takes item whichItem, integer slot_index returns integer
    native DzSetItemAbilityMissileDamage takes item whichItem, integer slot_index, real damage, real max_damage, attacktype atktp, damagetype dmgtp returns boolean
    native DzGetItemAbilityMissileDamage takes item whichItem, integer slot_index returns real
    native DzGetItemAbilityMissileMaxDamage takes item whichItem, integer slot_index returns real
    native DzSetItemAbilityEnable takes item whichItem, integer slot_index returns boolean
    native DzSetItemAbilityDisable takes item whichItem, integer slot_index returns boolean
    native DzGetItemAbilityIsDisabled takes item whichItem, integer slot_index returns boolean
    native DzGetItemAbilityCount takes item whichItem returns integer
    native DzGetItemAbilityId takes item whichItem, integer slot_index returns integer
    native DzItemAddAbility takes item whichItem, integer ability_id, boolean allow_duplicate returns boolean
    native DzItemAddAbilityByTargetItem takes item whichItem, item targetItem, integer slot_index, boolean allow_duplicate returns boolean
    native DzItemRemoveAbility takes item whichItem, integer slot_index returns boolean
    native DzItemRemoveAbilityById takes item whichItem, integer ability_id returns boolean
    native DzSetItemSellPrice takes item whichItem, integer gold, integer lumber returns boolean
    native DzCloneItem takes item whichItem, real x, real y returns item
    globals
        private constant real KKPRE_TEXT_FONT_SCALE = 0.0012
        private constant real KKPRE_TEXT_TICK = 0.03
        private constant real KKPRE_TEXT_FADE_TIME = 1.0
        private integer KKPRE_TextIndex = 0
        private integer array KKPRE_TextFrames
        private integer KKPRE_TextCount = 0
        private timer KKPRE_TextTimer = null
        private boolean KKPRE_TextRunning = false
        // 1=x 2=y 3=z 4=vx 5=vy 6=下标 7=剩余时间 11=alpha
        private hashtable KKPRE_TextHash = InitHashtable()
    endglobals

    function KKDestroyUnitText takes integer frame returns nothing
        local integer idx
        local integer last
        local integer txt
        if frame == 0 then
            return
        endif

        set idx = LoadInteger(KKPRE_TextHash, frame, 6)
        if idx < 1 or idx > KKPRE_TextCount then
            return
        endif

        set last = KKPRE_TextCount
        if idx != last then
            set KKPRE_TextFrames[idx] = KKPRE_TextFrames[last]
            call SaveInteger(KKPRE_TextHash, KKPRE_TextFrames[idx], 6, idx)
        endif
        set KKPRE_TextFrames[last] = 0
        set KKPRE_TextCount = last - 1
        call FlushChildHashtable(KKPRE_TextHash, frame)

        call DzFrameUnBind(frame)
        set txt = DzFrameGetChild(frame, 0)
        if txt != 0 then
            call DzDestroyFrame(txt)
        endif
        call DzDestroyFrame(frame)
    endfunction

    private function KKPRE_TextUpdate takes nothing returns nothing
        local integer i = 1
        local integer f
        local integer txt
        local real vx
        local real vy
        local real x
        local real y
        local real remain
        local boolean dead
        loop
            exitwhen i > KKPRE_TextCount
            set f = KKPRE_TextFrames[i]
            set dead = false
            set remain = LoadReal(KKPRE_TextHash, f, 7)

            if remain > 0.0 then
                set remain = remain - KKPRE_TEXT_TICK
                if remain <= 0.0 then
                    call KKDestroyUnitText(f)
                    set dead = true
                else
                    call SaveReal(KKPRE_TextHash, f, 7, remain)
                    if remain <= KKPRE_TEXT_FADE_TIME then
                        set txt = DzFrameGetChild(f, 0)
                        if txt != 0 then
                            call DzFrameSetAlpha(txt, R2I(LoadInteger(KKPRE_TextHash, f, 11) * (remain / KKPRE_TEXT_FADE_TIME)))
                        endif
                    endif
                endif
            endif

            if not dead then
                set vx = LoadReal(KKPRE_TextHash, f, 4)
                set vy = LoadReal(KKPRE_TextHash, f, 5)
                if vx != 0.0 or vy != 0.0 then
                    set x = LoadReal(KKPRE_TextHash, f, 1) + vx * KKPRE_TEXT_TICK
                    set y = LoadReal(KKPRE_TextHash, f, 2) + vy * KKPRE_TEXT_TICK
                    call SaveReal(KKPRE_TextHash, f, 1, x)
                    call SaveReal(KKPRE_TextHash, f, 2, y)
                    call DzFrameBindWorldPos(f, x, y, LoadReal(KKPRE_TextHash, f, 3), 0.0, 0.0, false)
                endif
                set i = i + 1
            endif
        endloop
        if KKPRE_TextCount < 1 then
            set KKPRE_TextRunning = false
            call PauseTimer(KKPRE_TextTimer)
        endif
    endfunction

    // 创建漂浮文字（不跟随单位）
    // p 可见玩家：null 或 GetLocalPlayer() = 所有人，其他玩家 = 仅他可见，非该玩家客户端返回 0
    // u 单位；text 文本；font 字体路径；offsetZ 头顶额外 Z 偏移
    // fontSize 字号（漂浮文字默认 10.00）；r,g,b 颜色 0~100；transparency 透明度 0~100
    // speedX,speedY 每秒飘出距离；lifeTime 持续秒数，<= 0 永久
    // 返回句柄，用完调 KKDestroyUnitText 释放
    function KKCreateUnitText takes player p, unit u, string text, string font, real offsetZ, real fontSize, real r, real g, real b, real transparency, real speedX, real speedY, real lifeTime returns integer
        local integer frame
        local integer txt
        local real alpha
        local integer ar
        local integer ag
        local integer ab
        local integer aa
        local real x
        local real y
        local real z

        if p != null and p != GetLocalPlayer() then
            return 0
        endif
        if u == null then
            return 0
        endif

        set alpha = (100.0 - transparency) * 2.55
        if alpha < 0.0 then
            set alpha = 0.0
        elseif alpha > 255.0 then
            set alpha = 255.0
        endif
        set ar = R2I(r * 2.55 + 0.5)
        set ag = R2I(g * 2.55 + 0.5)
        set ab = R2I(b * 2.55 + 0.5)
        set aa = R2I(alpha + 0.5)

        set x = GetUnitX(u)
        set y = GetUnitY(u)
        set z = DzGetUnitZ(u) + DzGetUnitOverheadOffset(u) + offsetZ

        set KKPRE_TextIndex = KKPRE_TextIndex + 1
        set frame = DzCreateFrameByTagName("FRAME", "KKUnitText" + I2S(KKPRE_TextIndex), DzFrameGetLowerLevelFrame(), "", 0)
        if frame == 0 then
            return 0
        endif
        call DzFrameSetSize(frame, 0.05, 0.01)
        call DzFrameBindWorldPos(frame, x, y, z, 0.0, 0.0, false)

        set txt = DzCreateFrameByTagName("TEXT", "KKUnitTextChild" + I2S(KKPRE_TextIndex), frame, "", 0)
        if txt == 0 then
            call DzFrameUnBind(frame)
            call DzDestroyFrame(frame)
            return 0
        endif
        call DzFrameSetPoint(txt, 4, frame, 4, 0.0, 0.0)
        call DzFrameSetFont(txt, font, fontSize * KKPRE_TEXT_FONT_SCALE, 0)
        call DzFrameSetText(txt, text)
        call DzFrameSetTextAlignment(txt, 16)
        call DzFrameSetTextColor(txt, DzGetColor(255, ar, ag, ab))
        call DzFrameSetAlpha(txt, aa)
        call DzFrameSetIgnoreTrackEvents(txt, true)

        set KKPRE_TextCount = KKPRE_TextCount + 1
        set KKPRE_TextFrames[KKPRE_TextCount] = frame
        call SaveInteger(KKPRE_TextHash, frame, 6, KKPRE_TextCount)
        call SaveReal(KKPRE_TextHash, frame, 1, x)
        call SaveReal(KKPRE_TextHash, frame, 2, y)
        call SaveReal(KKPRE_TextHash, frame, 3, z)
        call SaveReal(KKPRE_TextHash, frame, 4, speedX)
        call SaveReal(KKPRE_TextHash, frame, 5, speedY)
        call SaveReal(KKPRE_TextHash, frame, 7, lifeTime)
        call SaveInteger(KKPRE_TextHash, frame, 11, aa)

        if speedX != 0.0 or speedY != 0.0 or lifeTime > 0.0 then
            if KKPRE_TextTimer == null then
                set KKPRE_TextTimer = CreateTimer()
            endif
            if not KKPRE_TextRunning then
                set KKPRE_TextRunning = true
                call TimerStart(KKPRE_TextTimer, KKPRE_TEXT_TICK, true, function KKPRE_TextUpdate)
            endif
        endif

        return frame
    endfunction

endlibrary

#endif
