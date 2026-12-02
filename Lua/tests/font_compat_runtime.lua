-- 宿主回归：只模拟验证子进程与引导加载，不启动游戏、不写地图；进程内缓存随本用例退出。
local path = require('Lua.path')
path.init('D:/War3', 'D:/War3/Library/War3Lib', 'D:/WE/KKWE_Plugin')
path.initUnitTest()
path.luaEngine = 'innerjapi'
local launches, success = 0, false
local environment = setmetatable({
    os = setmetatable({
        execute = function(command)
            assert(command:find('font_compat_package.py" --verify', 1, true))
            launches = launches + 1
            return success
        end,
    }, { __index = os }),
}, { __index = _G })
local profile = assert(loadfile('Lua/compile/RuntimeProfile.lua', 't', environment))()
assert(not pcall(profile.files), 'failed verification must reject')
success = true
local files = profile.files()
profile.files()
assert(launches == 2, 'failed check retries; successful check is cached')
local names = {}
for _, file in ipairs(files) do
    names[file.archive] = true
end
assert(names['script/lualib/ui/innerjapi/font_compat.lua'])
assert(names['script/lualib/ui/innerjapi/game_build.lua'])
assert(not names['script/lualib/ui/innerjapi/font_size.lua'])
assert(not names['script/lualib/ui/innerjapi/text_font.lua'])
assert(#files == 5, 'exactly two compatibility modules and three engine assets')

package.loaded['Lua.compile.RuntimeProfile'] = profile
local runtime = require('Lua.compile.LuaRuntime')
local entry = runtime.getPackageFiles()[1].content
for _, local_mode in ipairs({ true, false }) do
    local previous = local_mode and 'disk/?.lua;disk/?/init.lua' or '?.lua;?/init.lua'
    local local_package = { path = previous }
    local installed, script_loaded = false, false
    local local_api = { SetOwner = function() end }
    local loader_environment = setmetatable({
        package = local_package,
        require = function(name)
            if name == 'path' then
                return local_mode
            elseif name == 'jass.console' then
                return { write = function() end }
            elseif name == 'jass.japi' then
                return local_api
            elseif name == 'lualib.ui.innerjapi.font_compat' then
                return { install = function(api)
                    assert(api == local_api)
                    installed = true
                end }
            elseif name == 'script' then
                assert(installed, 'install must precede business modules')
                assert(local_package.path == previous .. ';script\\?.lua;script\\?\\init.lua')
                script_loaded = true
            else
                assert(name == 'script.experiments.innerjapi')
            end
            return true
        end,
    }, { __index = _G })
    assert(load(entry, '@generated-font-bootstrap', 't', loader_environment))()
    assert(installed and script_loaded, 'bootstrap must reach business loader')
end
assert(launches == 2)
print('PASS: font package verification cache, minimal modules, local path priority and early installation')
