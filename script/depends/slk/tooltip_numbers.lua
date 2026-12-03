-- Tooltip静态数值：SLK仅有1~4级，高等级沿用第4级，W3A按等级覆盖。
-- 只在Lua初始化时解析地图数据；查询不创建句柄，也不修改游戏技能。
local M = {}
local fields = {amcs = 'Cost', acdn = 'Cool', aran = 'Rng', aare = 'Area', alev = 'levels'}

---@param buffer string|nil # 地图内war3map.w3a，缺失表示没有对象覆盖
---@return table<integer, table>
function M.parse(buffer)
    local objects = {}
    if not buffer then
        return objects
    end
    local position = 1
    local function read(format)
        local value
        value, position = string.unpack('<' .. format, buffer, position)
        return value
    end
    local version = read('i4')
    assert(version == 1 or version == 2, 'Tooltip W3A version unsupported: ' .. version)
    for _ = 1, 2 do
        local count = read('i4')
        for _ = 1, count do
            local parent = string.unpack('>I4', read('c4'))
            local id = string.unpack('>I4', read('c4'))
            if id == 0 then
                id = parent
            end
            local object = {parent = parent}
            objects[id] = object
            local changes = read('i4')
            for _ = 1, changes do
                local field = fields[read('c4')]
                local kind = read('i4')
                local level = math.max(1, read('i4'))
                read('i4') -- 数据列，仅Data字段使用
                assert(kind >= 0 and kind <= 3, 'Tooltip W3A value type unsupported')
                local value = read(kind == 0 and 'i4' or kind == 3 and 'z' or 'f')
                read('c4')
                if field == 'levels' then
                    object.levels = value
                elseif field then
                    object[field] = object[field] or {}
                    object[field][level] = value
                end
            end
        end
    end
    assert(position == #buffer + 1, 'Tooltip W3A trailing data')
    return objects
end

---@param abilities table
---@param objects table<integer, table>
---@param id integer
---@param field string
---@param level integer
---@return number
function M.get(abilities, objects, id, field, level)
    local object = objects[id]
    local ability = abilities[id]
    if not ability and object then
        ability = abilities[object.parent]
    end
    if not ability then
        return 0
    end
    local maximum = tonumber(object and object.levels or ability.levels)
    level = math.max(1, math.floor(level))
    if maximum and maximum > 0 then
        level = math.min(level, math.floor(maximum))
    end
    local overrides = object and object[field]
    if overrides and overrides[level] ~= nil then
        return tonumber(overrides[level]) or 0
    end
    local values = ability[field]
    if type(values) == 'table' then
        return tonumber(values[level] or values[tostring(level)]) or 0
    end
    local flat = tonumber(ability[field .. level])
    if flat ~= nil then
        return flat
    end
    if type(values) == 'string' and values:find(',', 1, true) then
        local index = 0
        for value in (values .. ','):gmatch('(.-),') do
            index = index + 1
            if index == level then
                return tonumber(value:match('^%s*"?(.-)"?%s*$')) or 0
            end
        end
        return 0
    end
    if values ~= nil then
        return tonumber(values) or 0
    end
    -- 平铺SLK没有第5级以上列；缺省的第4级是0，不可回退到非零第1级。
    return tonumber(ability[field .. math.min(level, 4)]) or 0
end

return M
