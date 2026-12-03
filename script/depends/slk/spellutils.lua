local slk   = require 'jass.slk'
local jass  = require 'jass.common'
local g     = require 'jass.globals'

-- 与 JASS 侧 SpellUtils 通信用：
--  JASS 全局：
--      public trigger spellutilsUberTip_tr
--      public integer spellutilsUberTip_id
--      public integer spellutilsUberTip_level
--      public string  spellutilsUberTip_result
--
--  JASS 调用流程：
--      spellutilsUberTip_id    = id
--      spellutilsUberTip_level = level
--      spellutilsUberTip_result = ""
--      TriggerEvaluate(spellutilsUberTip_tr)
--      // Lua 在这里写回 spellutilsUberTip_result

local storm = require 'jass.storm'
local tooltip_numbers = require 'depends.slk.tooltip_numbers'
local tooltip_objects = tooltip_numbers.parse(storm.load('war3map.w3a'))
local item_objects = tooltip_numbers.parse(storm.load('war3map.w3t'), true)
local profiles = {}
local uber_cache = {}

-- 打包器将各级相同的正文压成一个字段，SLK 又会去掉最外层引号。
-- 读取原始 TXT，保留正文标点与等级分隔符的区别。
for _, race in ipairs({'Common', 'Human', 'Orc', 'Undead', 'NightElf', 'Neutral', 'Item', 'Campaign'}) do
    local profile = storm.load('Units\\' .. race .. 'AbilityStrings.txt')
    if profile then
        local id
        for line in profile:gmatch('[^\r\n]+') do
            if line:sub(1, 1) == '[' then
                local key = line:match('^%[(....)%]')
                id = key and string.unpack('>I4', key)
            elseif id and line:sub(1, 8):lower() == 'ubertip=' then
                profiles[id] = line:sub(9)
            end
        end
    end
end

local function parse_levels(raw)
    local entries = {}
    local start = 1
    local quoted = false
    for pos = 1, #raw do
        local char = raw:sub(pos, pos)
        if char == '"' then
            quoted = not quoted
        elseif char == ',' and not quoted then
            entries[#entries + 1] = raw:sub(start, pos - 1):gsub('^"', ''):gsub('"$', '')
            start = pos + 1
        end
    end
    entries[#entries + 1] = raw:sub(start):gsub('^"', ''):gsub('"$', '')
    return entries
end

local function get_level_text(id, raw, level, levels)
    if levels <= 1 and not raw:find('","', 1, true) then
        return raw
    end
    local entries = uber_cache[id]
    if not entries then
        local field = profiles[id]
        if field then
            entries = parse_levels(field)
        else
            if raw:find('","', 1, true) and raw:sub(1, 1) ~= '"' then raw = '"' .. raw .. '"' end
            entries = parse_levels(raw)
        end
        uber_cache[id] = entries
    end
    return entries[level] or entries[#entries]
end

g.spellutilsUberTip_tr = jass.CreateTrigger()

jass.TriggerAddCondition(g.spellutilsUberTip_tr, jass.Condition(function ()
    local id    = g.spellutilsUberTip_id or 0
    local level = g.spellutilsUberTip_level or 1

    local result = ""

    if g.spellutilsUberTip_item then
        local object = item_objects[id]
        local entry = slk.item[id]
        local value = object and object.Ubertip and object.Ubertip[1]
        if value == nil and entry then value = entry.Ubertip end
        if value == ',' then value = '' end
        g.spellutilsUberTip_result = value or ""
        return
    end
    local object = tooltip_objects[id]
    local ability = slk.ability[id]
    local override = object and object.Ubertip and object.Ubertip[level]
    if override ~= nil then
        result = override
    elseif ability then
        local v = ability.Ubertip
        local t = type(v)

        if t == "table" then
            -- 多等级：按 level 取第 N 个；容错：取不到时退回第 1 个
            local val = v[level] or v[tostring(level)] or v[1] or v["1"]
            if val ~= nil then
                result = tostring(val)
            end
        elseif t == "string" then
            result = get_level_text(id, v, level, tonumber(ability.levels) or 1)
        elseif v ~= nil then
            -- 其他类型，做一次 tostring 兜底
            result = tostring(v)
        end
    end

    -- 写回 JASS 全局变量
    g.spellutilsUberTip_result = result or ""
end))

print("初始化 SLK SpellUtils 扩展 [Ubertip by level]")




-- 和现有Ubertip桥接一样在模块初始化时全端注册；本地查询不分配触发器。
g.spellutilsTooltipNumber_tr = jass.CreateTrigger()
jass.TriggerAddCondition(g.spellutilsTooltipNumber_tr, jass.Condition(function()
    local value = tooltip_numbers.get(slk.ability, tooltip_objects, g.spellutilsTooltipNumber_id,
        g.spellutilsTooltipNumber_field, g.spellutilsTooltipNumber_level)
    g.spellutilsTooltipNumber_result = math.max(0, value)
end))
