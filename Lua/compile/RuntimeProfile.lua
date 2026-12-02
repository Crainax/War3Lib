-- Only the War3Lib GUI uses this disposable packaging tree.
local path = require 'Lua.path'
local lfs = require 'lfs'
local fu = require 'Lua.utils.FileUtils'
local M = {}
function M.key(engine)
    -- 引擎和测试入口由产物清单校验；工作目录只保留当前一份。
    return 'current'
end
local assets = {'callback', 'wenhao_plugin.tga', '(key)'}
local function mkdir(dir)
    if lfs.attributes(dir, 'mode') == 'directory' then return end
    local parent = dir:match('(.+)/[^/]+$')
    if parent then mkdir(parent) end
    assert(lfs.mkdir(dir))
end
local function empty(dir)
    if lfs.attributes(dir, 'mode') ~= 'directory' then return end
    for name in lfs.dir(dir) do
        if name ~= '.' and name ~= '..' then
            local full = dir .. '/' .. name
            assert(lfs.symlinkattributes(full, 'mode') ~= 'link', 'staging must not contain links')
            if lfs.attributes(full, 'mode') == 'directory' then empty(full); assert(lfs.rmdir(full))
            else assert(os.remove(full)) end
        end
    end
end
local function copyTree(src, dst, relative)
    mkdir(dst)
    for name in lfs.dir(src) do
        if name ~= '.' and name ~= '..' then
            local a, b = src .. '/' .. name, dst .. '/' .. name
            local entry = (relative or '') .. name
            local runtime_asset = false
            for _, asset in ipairs(assets) do
                if entry == asset or entry == 'map/' .. asset or entry == 'resource/' .. asset then
                    runtime_asset = true
                end
            end
            -- 不先复制再删除原图运行库，避免 Windows 延迟释放导致无法重新写入。
            if not runtime_asset then
                if lfs.attributes(a, 'mode') == 'directory' then copyTree(a, b, entry .. '/')
                else assert(fu.copyFile(a,b)) end
            end
        end
    end
end
function M.stage(engine)
    assert(path.project == path.libRoot and path.buildVersion == '单元测试')
    assert(engine == 'ydlua' or engine == 'innerjapi')
    local rel = 'Output/launcher/work/UnitTestMap'
    local dst = path.project .. '/' .. rel
    -- Exact generated subtree, never the source UnitTestMap.
    local check = path.project
    for part in rel:gmatch('[^/]+') do
        check = check .. '/' .. part
        assert(lfs.symlinkattributes(check, 'mode') ~= 'link', 'staging must not be a link')
    end
    empty(dst)
    copyTree(path.project .. '/UnitTestMap', dst)
    for _, name in ipairs(assets) do
        for _, sub in ipairs({'map/', 'resource/', ''}) do
            local file = dst .. '/' .. sub .. name
            if lfs.attributes(file, 'mode') == 'file' then assert(os.remove(file)) end
        end
    end
    local imp = dst .. '/table/imp.ini'
    local f = io.open(imp, 'rb')
    if f then
        local text = f:read('*a'); f:close()
        for _, name in ipairs(assets) do
            local escaped = name:gsub('([^%w])', '%%%1')
            text = text:gsub('[ \t]*"' .. escaped .. '"[ \t]*,?[^\r\n]*[\r\n]*', '')
        end
        f = assert(io.open(imp, 'wb')); f:write(text); f:close()
    end
    path.setMapName(rel)
    path.luaEngine = engine
    path.runtimeProfile = M.key(engine)
    print('[Lua引擎]独立打包目录: ' .. dst)
end
function M.files()
    if path.luaEngine ~= 'innerjapi' then return {} end
    assert(path.project == path.libRoot and path.buildVersion == '单元测试')
    local root = path.libRoot .. '/runtime/innerjapi/1.49-9/'
    local result = {}
    -- 字体兼容子集来自 LuaLib 内容锁；本地与封包启动都带上同一份源码。
    local command = 'py -X utf8 "' .. path.libRoot .. '/tools/font_compat_package.py" --verify'
    local ok = os.execute(command)
    assert(ok == true or ok == 0, '字体兼容快照校验失败')
    for _, name in ipairs({'font_compat', 'game_build', 'font_size', 'text_font'}) do
        local archive = 'script/lualib/ui/innerjapi/' .. name .. '.lua'
        result[#result + 1] = {archive=archive,
            source=path.libRoot .. '/deps/lualib/lib/ui/innerjapi/' .. name .. '.lua',
            target=path.package .. '/map/' .. archive, replace=true}
    end
    for _, name in ipairs(assets) do
        assert(lfs.attributes(root .. name, 'mode') == 'file', '缺少内置运行库: ' .. name)
        result[#result+1] = { archive=name, source=root .. name, target=path.package .. (name == 'wenhao_plugin.tga' and '/resource/' or '/map/') .. name, replace=true }
    end
    return result
end
return M
