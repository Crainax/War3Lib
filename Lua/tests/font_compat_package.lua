-- 宿主封包回读：只读检查字体子集与引导路径，归档句柄由本脚本关闭。
local root, map, project = assert(arg[1]), assert(arg[2]), assert(arg[3])
package.path = root .. '/script/?.lua;' .. root .. '/script/?/init.lua;' .. package.path
package.cpath = root .. '/bin/?.dll;' .. package.cpath
local archive = assert(require('ffi.stormlib').open(require('bee.filesystem').path(map), true))
local entry = assert(archive:load_file('plugin_main.lua'))
assert(entry:find("package.path = package.path .. ';script\\\\?.lua;script\\\\?\\\\init.lua'", 1, true))
for _, name in ipairs({ 'font_compat', 'game_build' }) do
    local file = assert(io.open(project .. '/deps/lualib/lib/ui/innerjapi/' .. name .. '.lua', 'rb'))
    local expected = file:read('*a')
    file:close()
    assert(archive:load_file('script\\lualib\\ui\\innerjapi\\' .. name .. '.lua') == expected,
        'packed font module differs from verified source: ' .. name)
end
assert(not archive:load_file('script\\lualib\\ui\\innerjapi\\font_size.lua'))
assert(not archive:load_file('script\\lualib\\ui\\innerjapi\\text_font.lua'))
assert(archive:load_file('script\\experiments\\innerjapi\\font_size.lua'))
archive:close()
print('PASS: packed font bytes, two-module subset, local-first fallback and experiment dependency')
