-- 宿主执行真实的 JASS/Lua 桥接回调，覆盖标点、空等级和不同 SLK 表示。
local globals = {}
local abilities = {}
package.loaded['jass.slk'] = {ability = abilities}
package.loaded['jass.globals'] = globals
package.loaded['jass.storm'] = {load = function(path)
    if path == 'Units\\CampaignAbilityStrings.txt' then
        return '[AJZ0]\nUbertip="第一句,中间|n|n职业加成"\n[AJZ9]\nUbertip="甲,乙",丙,"丁,戊"'
    end
end}
package.loaded['jass.common'] = {
    CreateTrigger = function() return {} end,
    Condition = function(cb) return cb end,
    TriggerAddCondition = function(tr, cb) tr.run = cb end,
}
package.path = 'script/?.lua;' .. package.path
dofile('script/depends/slk/spellutils.lua')
local function check(id, levels, value, expected)
    abilities[id] = {levels = levels, Ubertip = value}
    for level, text in ipairs(expected) do
        globals.spellutilsUberTip_id = id
        globals.spellutilsUberTip_level = level
        globals.spellutilsUberTip_tr.run()
        assert(globals.spellutilsUberTip_result == text, ('id=%d level=%d'):format(id, level))
    end
end
check(1, '1', '开头,中间|n|n结尾', {'开头,中间|n|n结尾'})
check(2, 3, '"首,尾",,"末,尾"', {'首,尾', '', '末,尾'})
check(3, 2, '首,尾","末,尾', {'首,尾', '末,尾'})
check(4, 3, '甲,乙,丙', {'甲','乙','丙'})
check(5, 2, {'甲,乙','丙'}, {'甲,乙','丙'})
check(string.unpack('>I4', 'AJZ0'), 20, '第一句,中间|n|n职业加成', {'第一句,中间|n|n职业加成','第一句,中间|n|n职业加成'})
check(string.unpack('>I4', 'AJZ9'), 3, '甲,乙",丙,"丁,戊', {'甲,乙','丙','丁,戊'})
print('PASS spellutils_ubertip')
