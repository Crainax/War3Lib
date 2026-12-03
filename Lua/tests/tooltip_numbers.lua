-- 宿主回归：SLK四级继承、W3A精确覆盖和显式零值，不依赖游戏句柄。
local numbers = dofile('script/depends/slk/tooltip_numbers.lua')
local function raw_id(text)
    return (string.unpack('>I4', text))
end
local function change(field, kind, level, value)
    return string.pack('<c4i4i4i4', field, kind, level, 0)
        .. string.pack(kind == 0 and '<i4' or kind == 3 and 'z' or '<f', value) .. '\0\0\0\0'
end
local original_changes = change('amcs', 0, 10, 0) .. change('acdn', 1, 10, 2.5)
    .. change('atp1', 3, 1, '说明文本，仅跳过')
local custom_changes = change('aare', 2, 6, 900) .. change('alev', 0, 0, 20)
local packed = string.pack('<i4i4c4c4i4', 2, 1, 'A001', '\0\0\0\0', 3) .. original_changes
    .. string.pack('<i4c4c4i4', 1, 'A001', 'A002', 2) .. custom_changes
local objects = numbers.parse(packed)
local abilities = {[raw_id('A001')] = {levels = 20, Cost1 = 50, Cost4 = 100, Cool4 = 8, Area4 = 600}}
local checks = 0
local function check(id, field, level, expected)
    assert(numbers.get(abilities, objects, id, field, level) == expected,
        field .. ' level ' .. level .. ': unexpected value')
    checks = checks + 1
end
check(raw_id('A001'), 'Cost', 9, 100)
check(raw_id('A001'), 'Cost', 10, 0)
check(raw_id('A001'), 'Cost', 11, 100)
check(raw_id('A001'), 'Cool', 10, 2.5)
check(raw_id('A001'), 'Cost', 100, 100)
check(raw_id('A001'), 'Cost', 0, 50)
check(raw_id('A001'), 'Rng', 10, 0)
check(raw_id('A002'), 'Area', 6, 900)
check(raw_id('A002'), 'Area', 7, 600)
check(0, 'Cost', 10, 0)
abilities[1] = {levels = 3, Cost = {50, 0, 125}}
check(1, 'Cost', 2, 0)
check(1, 'Cost', 20, 125)
abilities[1] = {levels = 3, Area = '"0","350","700"'}
check(1, 'Area', 2, 350)
abilities[1] = {levels = 20, Cost1 = 100} -- 第4级缺省0，不能回退第1级
check(1, 'Cost', 10, 0)
local function verify(value, label)
    assert(value, label)
    checks = checks + 1
end
verify(next(numbers.parse(nil)) == nil, 'missing W3A falls back to SLK')
verify(next(numbers.parse('')) == nil, 'empty W3A does not raise')
verify(next(numbers.parse(string.pack('<i4', 3))) == nil, 'unsupported version falls back')
local partial = numbers.parse(packed:sub(1, -3))
verify(partial[raw_id('A001')].Cost[10] == 0, 'truncated tail retains preceding complete object')
verify(partial[raw_id('A002')] == nil, 'truncated object is not published')
verify(numbers.parse(packed .. 'trailing')[raw_id('A002')].Area[6] == 900, 'trailing bytes preserve parsed table')
local original = string.pack('<i4i4c4c4i4', 2, 1, 'A001', '\0\0\0\0', 3) .. original_changes
local unknown = original .. string.pack('<i4c4c4i4c4i4i4i4', 1, 'A001', 'A002', 1, 'amcs', 9, 1, 0)
verify(numbers.parse(unknown)[raw_id('A001')].Cost[10] == 0, 'unknown type preserves preceding objects')
local nonnumeric = string.pack('<i4i4c4c4i4', 2, 1, 'A001', '\0\0\0\0', 2)
    .. change('amcs', 3, 10, 'bad') .. change('acdn', 1, 10, 3.5) .. string.pack('<i4', 0)
local skipped = numbers.parse(nonnumeric)[raw_id('A001')]
verify(skipped.Cost == nil and skipped.Cool[10] == 3.5, 'skip malformed numeric entry and keep later valid field')
verify(next(numbers.parse(string.pack('<i4i4', 2, -1))) == nil, 'negative count does not raise')
print('PASS: tooltip_numbers ' .. checks .. ' values and graceful malformed-input cases')
