-- 仅限本地域使用：面向锁定版本 1.27 Game.dll 的进程级 UI 字号 32px 上限解锁扩展。
-- 修改作用于本进程渲染管线，不得影响同步玩法；调用方卸载时应显式调用 restore()（可交给本地 scope:defer），
-- 同时保留 Lua VM 退出时的 __gc 兜底恢复。
local M = {}
local ffi = require('ffi')
local verify_build = require((...):match('^(.*)%.') .. '.game_build')
local font_compat = require((...):match('^(.*)%.') .. '.font_compat')
local kernel = ffi.load('kernel32')

-- 两处字号上限钳制指令块（cmp eax, 0x20; jle +7; mov eax, 0x20; jmp +0x1d），解锁仅将第 4 字节 jle(0x7E) 改为 jmp(0xEB)。
local original = string.char(0x83, 0xF8, 0x20, 0x7E, 0x07, 0xB8, 0x20, 0, 0, 0, 0xEB, 0x1D)
local unlocked = original:sub(1, 3) .. string.char(0xEB) .. original:sub(5)
local sites = { 0xDA5AD, 0xE125E }
local game, limit, guard
local logger

---@param message string # 退出恢复时的本地诊断文本
local function record(message)
    if logger then
        pcall(logger, message)
    end
end

---@param bytes string # 两处字号钳制点应具有的字节序列
---@return boolean # 两处是否均与预期一致
local function same(bytes)
    for _, rva in ipairs(sites) do
        if ffi.string(game + rva, 12) ~= bytes then
            return false
        end
    end
    return true
end

-- 切换两处钳制指令前先校验所有权字节，避免覆盖第三方补丁；写入后还原页保护并刷新指令缓存。
---@param target integer # 0 表示解锁，32 表示还原
local function change(target)
    assert(game, 'Font module not initialized')
    assert(same(limit == 0 and unlocked or original), 'Font patch ownership conflict')
    if target == limit then
        return
    end

    local protections = { ffi.new('unsigned long[1]'), ffi.new('unsigned long[1]') }
    assert(kernel.VirtualProtect(game + sites[1], 12, 0x40, protections[1]) ~= 0, 'Protect first clamp failed')
    if kernel.VirtualProtect(game + sites[2], 12, 0x40, protections[2]) == 0 then
        local ignored = ffi.new('unsigned long[1]')
        kernel.VirtualProtect(game + sites[1], 12, protections[1][0], ignored)
        error('Protect second clamp failed')
    end

    for _, rva in ipairs(sites) do
        game[rva + 3] = target == 0 and 0xEB or 0x7E
    end
    limit = target

    local success = true
    for i, rva in ipairs(sites) do
        local ignored = ffi.new('unsigned long[1]')
        success = (kernel.VirtualProtect(game + rva, 12, protections[i][0], ignored) ~= 0) and success
        success = (kernel.FlushInstructionCache(kernel.GetCurrentProcess(), game + rva, 12) ~= 0) and success
    end
    assert(success and same(target == 0 and unlocked or original), 'Font patch verification failed')
end

--- 校验 Game.dll 门禁、指令签名与函数入口，仅初始化模块但不主动开启解锁；可重复调用。
---@param log? fun(message: string) # 可选本地诊断日志回调，用于记录 VM 退出恢复状态
function M.init(log)
    if game then
        return
    end
    logger = log

    local module = verify_build()
    local candidate = ffi.cast('unsigned char*', module)
    for _, rva in ipairs(sites) do
        assert(ffi.string(candidate + rva, 12) == original, 'Original clamp blocks do not match')
    end
    assert(
        ffi.string(candidate + 0x9CE60, 6) == string.char(0x55, 0x8b, 0xec, 0x56, 0x8b, 0xf1),
        'Font entry does not match'
    )

    game = candidate
    limit = 32
    -- 退图销毁 Lua VM 时兜底还原两处指令块，避免污染同一进程内的下一局。
    guard = setmetatable({}, {
        __gc = function()
            local before = limit
            local ok, err = pcall(change, 32)
            if ok and same(original) then
                record(('[INNER_FONT_LUA_RESTORED] Lua VM finalizer restored both blocks; previous=%d'):format(before))
            else
                record('FAIL: Lua VM font restore ' .. tostring(err))
            end
        end,
    })
    M._exit_guard = guard
end

--- 解除本进程 32px 字号上限；仅限本地域在 init() 成功后调用。
function M.enable()
    change(0)
end

--- 恢复原始 32px 字号上限指令；支持幂等调用，建议通过本地 scope:defer 注册清理。
function M.restore()
    if game then
        change(32)
    end
end

--- 按 Game.dll 真实 __fastcall 签名设置 TEXT 字体并补传 flags=0（绕过旧封装漏参问题）；仅限本地域调用。
---@param frame integer # 有效的本地 TEXT 句柄
---@param path string # 字体资源路径
---@param size number # 传给 TEXT 的正数字号
function M.set(frame, path, size)
    assert(game, 'Font module not initialized')
    font_compat.set(frame, path, size)
end

---@param address userdata # 指向四字节字段的本地 FFI 指针
local function u32(address)
    return tonumber(ffi.cast('unsigned int*', address)[0])
end

--- 读取有效本地 TEXT 当前的实际像素字号（ppem）与内在布局宽高；仅作本地排版与诊断。
---@param frame integer # 有效的本地 TEXT
---@return number ppem # 当前实际像素字号
---@return number width # TEXT 内在布局宽度
---@return number height # TEXT 内在布局高度
function M.measure(frame)
    local address = ffi.cast('unsigned char*', frame)
    local ref = u32(address + 0x30)
    assert(ref ~= 0)
    local font = u32(ffi.cast('unsigned char*', ref) + 0x20)
    assert(font ~= 0)
    local ppem = u32(ffi.cast('unsigned char*', font) + 0xA4)

    local layout = address + 0xB4
    local vtable = ffi.cast('unsigned char*', u32(layout))
    local width = ffi.cast('float (__fastcall *)(void*,void*)', ffi.cast('uintptr_t', u32(vtable + 0x18)))(layout, nil)
    local height = ffi.cast('float (__fastcall *)(void*,void*)', ffi.cast('uintptr_t', u32(vtable + 0x1C)))(layout, nil)
    return ppem, assert(tonumber(width)), assert(tonumber(height))
end

return M
