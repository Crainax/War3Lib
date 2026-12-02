-- 仅限本地域：修正锁定版本 TEXT setter 的漏参；不修改 DLL 指令，不开启字号突破。
-- 借用调用者的有效 TEXT；安装状态与原生指针由本 Lua VM 持有，不负责帧的释放。
local M = {}
local prefix = (...):match('^(.*)%.')
local ffi, native_set

---@alias TextFontSetter fun(frame: integer, path: string, size: number)
---@class InnerJapiFontApi
---@field FrameSetTextFont TextFontSetter # 宿主 TEXT 字体设置入口
---@type table<InnerJapiFontApi, TextFontSetter>
local originals = setmetatable({}, { __mode = 'k' })

-- 1.27 TEXT setter 的 RVA；入口为 push ebp / mov ebp,esp / push esi / mov esi,ecx。
local SETTER_RVA = 0x9CE60
local SETTER_ENTRY = string.char(0x55, 0x8B, 0xEC, 0x56, 0x8B, 0xF1)

--- 首次使用前校验目标 Game.dll 和字体入口；初始化成功后只保留原生函数指针。
---@return nil # 成功后允许本 VM 设置字体；失败可重试
function M.init()
    if native_set then
        return
    end
    local candidate_ffi = require('ffi')
    local game = candidate_ffi.cast('unsigned char*', require(prefix .. '.game_build')())
    assert(candidate_ffi.string(game + SETTER_RVA, #SETTER_ENTRY) == SETTER_ENTRY,
        'Font entry does not match')
    -- 用标量地址转换函数指针，避免此版 luaffi 把代码开头当作指针再次解引用。
    local address = candidate_ffi.cast('uintptr_t', game + SETTER_RVA)
    local setter = candidate_ffi.cast('void (__fastcall *)(void*,void*,const char*,float,unsigned int)', address)
    ffi, native_set = candidate_ffi, setter
end

--- 借用有效 TEXT，以完整 ABI 传入 flags=0；保留引擎当前字号上限。
---@param frame integer # 借用的非零 TEXT 句柄，允许有符号 32 位高地址
---@param path string # 非空字体资源路径
---@param size number # 有限正数字号
---@return nil # 只更新本地字形状态
function M.set(frame, path, size)
    assert(math.type(frame) == 'integer' and frame ~= 0, 'Expected a live TEXT handle')
    assert(type(path) == 'string' and path ~= '', 'Invalid font path')
    assert(type(size) == 'number' and size > 0 and size < math.huge, 'Invalid font size')
    if not native_set then
        M.init()
    end
    native_set(ffi.cast('void*', frame), nil, path, size, 0)
end

--- 在任何 UI 模块缓存 setter 前安装；属于本 Lua VM，重复安装不叠加包装。
---@param api InnerJapiFontApi # 本 VM 的 jass.japi 表
---@return TextFontSetter # 已安装且可缓存的兼容入口
function M.install(api)
    assert(type(api) == 'table' and type(api.FrameSetTextFont) == 'function', 'Missing FrameSetTextFont')
    if originals[api] then
        assert(api.FrameSetTextFont == M.set, 'Font compatibility ownership conflict')
        return M.set
    end
    M.init()
    local original = api.FrameSetTextFont
    assert(original ~= M.set, 'Font compatibility state missing')
    -- jass.japi 的 __newindex 不保存普通赋值；显式写入 Lua 表槽以覆盖原生惰性查找。
    rawset(api, 'FrameSetTextFont', M.set)
    assert(api.FrameSetTextFont == M.set, 'Font setter replacement rejected')
    originals[api] = original
    return M.set
end

--- 仅供版本诊断和旧接口对照；业务不得绕回存在漏参的原始接口。
---@param api InnerJapiFontApi # 已由本模块安装兼容入口的 API 表
---@return TextFontSetter # 仅用于诊断对照的原始漏参接口
function M.get_original(api)
    return assert(originals[api], 'Font compatibility is not installed')
end

return M
