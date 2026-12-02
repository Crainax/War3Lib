-- 构建进程专用：维护可丢弃的打包树与引擎文件清单，不修改源地图。
-- 字体快照校验成功后只在本进程缓存；打包模块无游戏运行时资源所有权。
local path = require 'Lua.path'
local lfs = require 'lfs'
local fu = require 'Lua.utils.FileUtils'
local M = {}
---@type string? # 当前构建进程已校验的库根目录；失败不缓存
local verified_font_root
--- 获取本构建进程复用的可丢弃产物目录标识。
---@param engine string # 已由调用方选择的引擎
---@return string # 当前单份构建目录键
function M.key(engine)
    -- 引擎和测试入口由产物清单校验；工作目录只保留当前一份。
    return 'current'
end
local assets = { 'callback', 'wenhao_plugin.tga', '(key)' }
---@param dir string # 当前打包树内的目录
---@return nil # 递归创建缺失父目录
local function mkdir(dir)
    if lfs.attributes(dir, 'mode') == 'directory' then
        return
    end
    local parent = dir:match('(.+)/[^/]+$')
    if parent then
        mkdir(parent)
    end
    assert(lfs.mkdir(dir))
end
---@param dir string # 已确认归属本轮构建的目录
---@return nil # 清除目录内容，拒绝符号链接
local function empty(dir)
    if lfs.attributes(dir, 'mode') ~= 'directory' then
        return
    end
    for name in lfs.dir(dir) do
        if name ~= '.' and name ~= '..' then
            local full = dir .. '/' .. name
            assert(lfs.symlinkattributes(full, 'mode') ~= 'link', 'staging must not contain links')
            if lfs.attributes(full, 'mode') == 'directory' then
                empty(full)
                assert(lfs.rmdir(full))
            else
                assert(os.remove(full))
            end
        end
    end
end
---@param src string # 源地图目录，只读
---@param dst string # 本轮拥有的打包树目录
---@param relative? string # 递归中的归档路径前缀
---@return nil # 复制时跳过待替换的引擎运行库
local function copy_tree(src, dst, relative)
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
                if lfs.attributes(a, 'mode') == 'directory' then
                    copy_tree(a, b, entry .. '/')
                else
                    assert(fu.copyFile(a, b))
                end
            end
        end
    end
end
--- 重建本轮独立打包树，保留源地图与人工运行环境。
---@param engine string # ydlua 或 innerjapi
---@return nil # 更新本构建进程的路径配置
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
    copy_tree(path.project .. '/UnitTestMap', dst)
    for _, name in ipairs(assets) do
        for _, sub in ipairs({ 'map/', 'resource/', '' }) do
            local file = dst .. '/' .. sub .. name
            if lfs.attributes(file, 'mode') == 'file' then
                assert(os.remove(file))
            end
        end
    end
    local imp = dst .. '/table/imp.ini'
    local f = io.open(imp, 'rb')
    if f then
        local text = f:read('*a')
        f:close()
        for _, name in ipairs(assets) do
            local escaped = name:gsub('([^%w])', '%%%1')
            text = text:gsub('[ \t]*"' .. escaped .. '"[ \t]*,?[^\r\n]*[\r\n]*', '')
        end
        f = assert(io.open(imp, 'wb'))
        f:write(text)
        f:close()
    end
    path.setMapName(rel)
    path.luaEngine = engine
    path.runtimeProfile = M.key(engine)
    print('[Lua引擎]独立打包目录: ' .. dst)
end
---@class RuntimeFontFile
---@field archive string # MPQ 内部路径
---@field source string # 校验过的磁盘源文件
---@field target string # 本次打包树目标
---@field replace boolean # 允许替换打包树中旧的运行库副本
--- 获取当前引擎实际使用的运行库文件；兼容层只需 setter 与版本门禁。
---@return RuntimeFontFile[] # 由本次构建复制的文件清单
function M.files()
    if path.luaEngine ~= 'innerjapi' then
        return {}
    end
    assert(path.project == path.libRoot and path.buildVersion == '单元测试')
    local root = path.libRoot .. '/runtime/innerjapi/1.49-9/'
    local result = {}
    -- 字体兼容子集来自 LuaLib 内容锁；本地与封包启动都带上同一份源码。
    if verified_font_root ~= path.libRoot then
        local command = 'py -X utf8 "' .. path.libRoot .. '/tools/font_compat_package.py" --verify'
        local ok = os.execute(command)
        assert(ok == true or ok == 0, '字体兼容快照校验失败')
        verified_font_root = path.libRoot
    end
    for _, name in ipairs({ 'font_compat', 'game_build' }) do
        local archive = 'script/lualib/ui/innerjapi/' .. name .. '.lua'
        result[#result + 1] = {
            archive = archive,
            source = path.libRoot .. '/deps/lualib/lib/ui/innerjapi/' .. name .. '.lua',
            target = path.package .. '/map/' .. archive,
            replace = true,
        }
    end
    for _, name in ipairs(assets) do
        assert(lfs.attributes(root .. name, 'mode') == 'file', '缺少内置运行库: ' .. name)
        result[#result + 1] = {
            archive = name,
            source = root .. name,
            target = path.package .. (name == 'wenhao_plugin.tga' and '/resource/' or '/map/') .. name,
            replace = true,
        }
    end
    return result
end
return M
