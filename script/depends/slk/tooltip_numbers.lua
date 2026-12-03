-- Tooltip静态数值：SLK仅有1~4级，高等级沿用第4级，W3A按等级覆盖。
-- 只在Lua初始化时解析地图数据；查询不创建句柄，也不修改游戏技能。
local M = {}
local fields = {amcs = 'Cost', acdn = 'Cool', aran = 'Rng', aare = 'Area', alev = 'levels', aub1 = 'Ubertip', utub = 'Ubertip'}

---@param buffer string|nil # 地图内war3map.w3a，缺失表示没有对象覆盖
---@return table<integer, table>
function M.parse(buffer, simple_object)
    local objects = {}
    if not buffer then
        return objects
    end
    local position = 1
    local function warn(message)
        print(('[tooltip_numbers] W3A offset %d: %s'):format(position, message))
    end
    local function read(format)
        local value
        value, position = string.unpack('<' .. format, buffer, position)
        return value
    end
    local function parse_objects()
        local version = read('i4')
        if version ~= 1 and version ~= 2 then
            warn('unsupported version ' .. version .. ', use SLK values')
            return
        end
        for _ = 1, 2 do
            local count = read('i4')
            if count < 0 then
                warn('negative object count, stop parsing')
                return
            end
            for _ = 1, count do
                local parent = string.unpack('>I4', read('c4'))
                local id = string.unpack('>I4', read('c4'))
                if id == 0 then
                    id = parent
                end
                local object = {parent = parent}
                local changes = read('i4')
                if changes < 0 then
                    warn('negative change count, stop parsing')
                    return
                end
                for _ = 1, changes do
                    local field = fields[read('c4')]
                    local kind = read('i4')
                    local level = 1
                    if not simple_object then
                        level = math.max(1, read('i4'))
                        read('i4') -- W3A 等级和数据列，W3T 无这两列
                    end
                    if kind < 0 or kind > 3 then
                        -- 未知类型没有可靠字节边界，不能猜长度继续；保留此前完整对象。
                        warn('unsupported value type ' .. kind .. ', stop at object ' .. id)
                        return
                    end
                    local value = read(kind == 0 and 'i4' or kind == 3 and 'z' or 'f')
                    read('c4')
                    if field == 'Ubertip' and kind == 3 then
                        object.Ubertip = object.Ubertip or {}
                        object.Ubertip[level] = value
                    elseif field then
                        local number = tonumber(value)
                        if not number or number ~= number or math.abs(number) == math.huge then
                            warn('skip nonnumeric ' .. field .. ' on object ' .. id)
                        elseif field == 'levels' then
                            object.levels = number
                        else
                            object[field] = object[field] or {}
                            object[field][level] = number
                        end
                    end
                end
                -- 仅发布完整对象，截断数据不会留下半个覆盖表。
                objects[id] = object
            end
        end
        if position ~= #buffer + 1 then
            warn('ignore trailing bytes: ' .. (#buffer + 1 - position))
        end
    end
    local ok, message = pcall(parse_objects)
    if not ok then
        warn('stop malformed data, keep complete objects: ' .. tostring(message))
    end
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
