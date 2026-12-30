-- Project-owned terrain policy; other projects keep their original build path.
local lfs = require 'lfs'
local M = {}
local Session = {}
Session.__index = Session

local function norm(s) return (s:gsub('\\','/'):gsub('/+$','')) end
function M.enabled(project)
    return lfs.attributes(norm(project)..'/terrain/profiles.json', 'mode') == 'file'
end

local function readDefine(root, key)
    local f = assert(io.open(root..'/config/rewave.h','rb'))
    local s = f:read('*a')
    f:close()
    return assert(s:match('#define%s+'..key..'%s+([%w_]+)'), key)
end

function M.default(project)
    local names = { TERRAIN_CLASSIC = 'Classic', TERRAIN_WORLD = 'World' }
    return assert(names[readDefine(norm(project), 'CURRENT_TERRAIN')], 'Invalid CURRENT_TERRAIN')
end

function M.options(args)
    local result = {}
    for i = #args, 1, -1 do
        local key, value = args[i]:match('^%-%-(%a+)=(.+)$')
        if args[i] == '--terrain' or args[i] == '--version' then
            key = args[i]:sub(3)
            value = assert(args[i+1], 'Missing '..key)
            table.remove(args, i+1)
        end
        if key == 'terrain' or key == 'version' then
            assert(not result[key], 'Duplicate option '..key)
            result[key] = value
            table.remove(args, i)
        end
    end
    return result
end

local function quote(s)
    assert(not s:find('["%%\r\n]'), 'Invalid shell argument')
    return '"'..s..'"'
end

function Session:run(action, slot)
    local cmd = 'python -B -X utf8 '..quote(self.root..'/script/terrain/workspace.py')
        ..' '..action..' '..self.mode..' '..self.version..' '..self.platform
    if slot then cmd = cmd..' '..quote(slot) end
    local ok, _, code = os.execute(cmd)
    assert(ok == true or ok == 0, 'Terrain '..action..' failed ('..tostring(code)..')')
end

function Session:slot(map)
    return self.root..'/Output/launcher/slk/'..self.version..'/'..self.mode..'/'..map..'_slk.w3x'
end

-- 本地 path.lua 绑定的是地形工作目录。已有图启动时 path.project 仍是源项目。
function Session:depends(libRoot, verifyOnly)
    local cmd = 'python -B -X utf8 '..quote(libRoot..'/script/TerrainDepends.py')
        ..' '..quote(self.stage)..(verifyOnly and ' --check' or '')
    local ok = os.execute(cmd)
    assert(ok == true or ok == 0, '地形运行依赖校验失败，已停止: '..self.stage..'/script/depends')
    return true
end

function Session:close()
    if self.lock then self.lock:close(); self.lock = nil end
end

function M.open(project, options, action)
    if not M.enabled(project) then
        assert(not options.terrain, 'Terrain profiles disabled for this project')
        return nil
    end
    local root = norm(project)
    local mode = options.terrain or M.default(root)
    local version = options.version or readDefine(root, 'CURRENT_BUILD_VERSION')
    local platform = options.platform or (readDefine(root, 'CURRENT_BUILD_PLATFORM') == 'PLATFORM_11' and '11' or 'kk')
    assert(mode == 'Classic' or mode == 'World', 'Unknown terrain')
    assert(version:match('^VERSION_%u+$') and (platform == 'kk' or platform == '11'), 'Invalid build route')
    local parent = root..'/.local/terrain'
    lfs.mkdir(root..'/.local')
    lfs.mkdir(parent)
    local lock = assert(io.open(parent..'/build.lock', 'a+b'))
    assert(lfs.lock(lock, 'w', 0, 1), 'Another terrain build is running')
    local stage = parent..'/'..mode..'/'..root:match('[^/]+$')
    local session = setmetatable({root=root, stage=stage, lock=lock, mode=mode,
                                  version=version, platform=platform}, Session)
    if action ~= 'existing' then session:run(action or 'prepare') end
    return session
end
return M
