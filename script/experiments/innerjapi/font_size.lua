-- 仅限本地域使用：面向锁定版本 1.27 Game.dll 的进程级 UI 字号 32px 上限解锁扩展。
-- 修改作用于本进程渲染管线，不得影响同步玩法；调用方卸载时应显式调用 restore()（可交给本地 scope:defer），
-- 同时保留 Lua VM 退出时的 __gc 兜底恢复。
local M = {}
local ffi = require('ffi')
local verify_build = require('lualib.ui.innerjapi.game_build')
local font_compat = require('lualib.ui.innerjapi.font_compat')
local kernel = ffi.load('kernel32')

-- 两处字号上限钳制指令块（cmp eax, 0x20; jle +7; mov eax, 0x20; jmp +0x1d），解锁仅将第 4 字节 jle(0x7E) 改为 jmp(0xEB)。
local original = string.char(0x83, 0xF8, 0x20, 0x7E, 0x07, 0xB8, 0x20, 0, 0, 0, 0xEB, 0x1D)
local unlocked = original:sub(1, 3) .. string.char(0xEB) .. original:sub(5)
local sites = { 0xDA5AD, 0xE125E }
local game, limit, guard
-- 只声明实验日志和退图观察器专用 API；版本校验、页保护与 BCrypt 声明由 game_build 共享。
ffi.cdef([[
unsigned long __stdcall GetCurrentProcessId(void);
unsigned long __stdcall GetEnvironmentVariableA(const char*,char*,unsigned long);
int __stdcall CreateDirectoryA(const char*,void*);
void* __stdcall CreateFileA(const char*,unsigned long,unsigned long,void*,unsigned long,unsigned long,void*);
int __stdcall WriteFile(void*,const void*,unsigned long,unsigned long*,void*);
int __stdcall CloseHandle(void*);
int __stdcall FlushFileBuffers(void*);
void* __stdcall OpenProcess(unsigned long,int,unsigned long);
int __stdcall DuplicateHandle(void*,void*,void*,void**,unsigned long,int,unsigned long);
]])
local pid = tonumber(kernel.GetCurrentProcessId())

--- 实验日志按 PID 标记；每次借用文件句柄并在写入后立即关闭。
---@param message string # 本地诊断信息
---@return boolean # 全部日志字节是否写入
local function record(message)
    kernel.CreateDirectoryA('War3Lib', nil)
    -- FILE_APPEND_DATA=4、共享读写=3、OPEN_ALWAYS=4、FILE_ATTRIBUTE_NORMAL=0x80。
    local file = kernel.CreateFileA('War3Lib\\font-lua.log', 4, 3, nil, 4, 0x80, nil)
    local written = ffi.new('unsigned long[1]')
    local text = ('[pid=%d] %s\r\n'):format(pid, message)
    local ok = kernel.WriteFile(file, text, #text, written, nil)
    kernel.FlushFileBuffers(file)
    kernel.CloseHandle(file)
    return ok ~= 0 and tonumber(written[0]) == #text
end

--- 对外复用同一进程标识的实验日志入口，不持有长期文件句柄。
---@param message string # 需要追加的诊断文本
---@return boolean # 是否完整写入
function M.record(message)
    return record(message)
end

---@param bytes string # 两处字号钳制点应具有的字节序列
---@return boolean # 两处是否均与预期一致
---@return boolean # 两处当前指令是否均与目标字节一致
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
---@return nil # 写入并验证当前进程的两处跳转
local function change(target)
    assert(game, 'Font module not initialized')
    assert(target == 0 or target == 32, 'Unsupported limit')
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
---@return nil # 成功后持有当前 VM 的恢复守卫，未开启解锁
function M.init()
    if game then
        return
    end
    font_compat.init()
    local module = verify_build()
    local candidate = ffi.cast('unsigned char*', module)
    for _, rva in ipairs(sites) do
        assert(ffi.string(candidate + rva, 12) == original, 'Original clamp blocks do not match')
    end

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
    assert(record('PASS: pinned Game.dll; original bytes; pure Lua exit guard installed'))
    record(('game_base=%d ydbase=%s kkapi=%s'):format(tonumber(ffi.cast('uintptr_t', game)),
        tostring(kernel.GetModuleHandleA('ydbase.dll') ~= ffi.NULL),
        tostring(kernel.GetModuleHandleA('kkapi_local_plugin.dll') ~= ffi.NULL)))
    -- 可选退图观察器只获读取与查询权限，不启动外部进程；目标句柄在复制后立即关闭。
    local observer = ffi.new('char[16]')
    if kernel.GetEnvironmentVariableA('WAR3_INNER_FONT_VERIFY_PID', observer, 16) > 0 then
        -- PROCESS_DUP_HANDLE=0x40；复制给观察器的 0x410 为 QUERY_INFORMATION|VM_READ。
        local target = kernel.OpenProcess(0x40, 0, assert(tonumber(ffi.string(observer))))
        assert(target ~= ffi.NULL, 'Observer unavailable')
        local remote = ffi.new('void*[1]')
        local success = kernel.DuplicateHandle(kernel.GetCurrentProcess(), kernel.GetCurrentProcess(),
            target, remote, 0x410, 0, 0)
        kernel.CloseHandle(target)
        assert(success ~= 0, 'Read-only observer handle unavailable')
        record(('verify_handle=%d'):format(tonumber(ffi.cast('uintptr_t', remote[0]))))
    end
end

--- 解除本进程 32px 字号上限；仅限本地域在 init() 成功后调用。
---@return nil # 显式解除本进程上限
function M.enable()
    change(0)
end

--- 恢复原始 32px 字号上限指令；支持幂等调用，建议通过本地 scope:defer 注册清理。
---@return nil # 重复恢复无额外写入
function M.restore()
    if game then
        change(32)
    end
end

--- 按 Game.dll 真实 __fastcall 签名设置 TEXT 字体并补传 flags=0（绕过旧封装漏参问题）；仅限本地域调用。
---@param frame integer # 有效的本地 TEXT 句柄
---@param path string # 字体资源路径
---@param size number # 传给 TEXT 的正数字号
---@return nil # 使用顶层缓存的兼容 setter 更新 TEXT
function M.set(frame, path, size)
    assert(game, 'Font module not initialized')
    font_compat.set(frame, path, size)
end

---@param address userdata # 指向四字节字段的本地 FFI 指针
---@return number? # 无符号四字节字段值
local function u32(address)
    return tonumber(ffi.cast('unsigned int*', address)[0])
end

--- 读取有效本地 TEXT 当前的实际像素字号（ppem）与内在布局宽高；仅作本地排版与诊断。
---@param frame integer # 有效的本地 TEXT
---@return number ppem # 当前实际像素字号
---@return number width # TEXT 内在布局宽度
---@return number height # TEXT 内在布局高度
function M.measure(frame)
    -- TEXT +0x30 为字体引用，引用 +0x20 为字体对象，字体 +0xA4 为 ppem。
    local address = ffi.cast('unsigned char*', frame)
    local ref = u32(address + 0x30)
    assert(ref ~= 0)
    local font = u32(ffi.cast('unsigned char*', ref) + 0x20)
    assert(font ~= 0)
    local ppem = u32(ffi.cast('unsigned char*', font) + 0xA4)

    -- TEXT +0xB4 为布局子对象；虚表 +0x18/+0x1C 分别读取内在宽高。
    local layout = address + 0xB4
    local vtable = ffi.cast('unsigned char*', u32(layout))
    local width = ffi.cast('float (__fastcall *)(void*,void*)', ffi.cast('uintptr_t', u32(vtable + 0x18)))(layout, nil)
    local height = ffi.cast('float (__fastcall *)(void*,void*)', ffi.cast('uintptr_t', u32(vtable + 0x1C)))(layout, nil)
    return ppem, assert(tonumber(width)), assert(tonumber(height))
end

--- 退图观察前确认两处补丁仍处于解锁状态；实际恢复由 VM 守卫完成。
---@return nil # 仅校验并记录本地诊断
function M.arm_exit()
    assert(limit == 0 and same(unlocked), 'Exit verification must begin while unlocked')
    record('PASS: exit armed while both clamps remain unlocked')
end

--- 查询本次实验的退图测试模式，不参与同步玩法。
---@return number # 未设置时为 0，否则为一位环境变量数值
function M.exit_test()
    local value = ffi.new('char[8]')
    local n = kernel.GetEnvironmentVariableA('WAR3_INNER_FONT_LUA_TEST', value, 8)
    return n == 1 and tonumber(ffi.string(value)) or 0
end

return M
