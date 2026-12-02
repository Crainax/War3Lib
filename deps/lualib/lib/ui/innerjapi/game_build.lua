-- 仅限本地域使用：校验运行环境为 x86 InnerJAPI 1.49-9 且 Game.dll 匹配目标 1.27.0.52240 版本，
-- 拒绝未验证的引擎版本或冲突的外部字体 DLL；同时注册公共 Win32 FFI 声明供同目录模块复用。
-- 只读校验；成功句柄缓存至本 Lua VM 退出，借用系统模块且不承担卸载所有权。
local ffi = require('ffi')

ffi.cdef([[
void* __stdcall GetModuleHandleA(const char*);
unsigned long __stdcall GetModuleFileNameA(void*,char*,unsigned long);
void* __stdcall GetCurrentProcess(void);
int __stdcall VirtualProtect(void*,unsigned long,unsigned long,unsigned long*);
int __stdcall FlushInstructionCache(void*,const void*,unsigned long);
long __stdcall BCryptOpenAlgorithmProvider(void**,const unsigned short*,const unsigned short*,unsigned long);
long __stdcall BCryptHash(void*,unsigned char*,unsigned long,const unsigned char*,unsigned long,unsigned char*,unsigned long);
long __stdcall BCryptCloseAlgorithmProvider(void*,unsigned long);
]])

local kernel = ffi.load('kernel32')
local crypto = ffi.load('bcrypt')
---@type userdata? # 当前 VM 已验证的 Game.dll 模块句柄
local verified_module

-- 读取当前进程已加载的 Game.dll 原始磁盘字节，通过 Win32 BCrypt 校验 SHA-256 指纹。
---@param module userdata # 已加载的 Game.dll 模块句柄
---@return nil # 指纹不匹配时抛错，不发布缓存
local function fingerprint(module)
    local path = ffi.new('char[260]')
    assert(kernel.GetModuleFileNameA(module, path, 260) > 0)
    local file = assert(io.open(ffi.string(path), 'rb'))
    local bytes = file:read('a')
    file:close()

    local algorithm = ffi.new('void*[1]')
    local name = ffi.new('unsigned short[7]', { 83, 72, 65, 50, 53, 54, 0 })
    assert(crypto.BCryptOpenAlgorithmProvider(algorithm, name, nil, 0) >= 0, 'SHA256 provider unavailable')
    local digest = ffi.new('unsigned char[32]')
    local status = crypto.BCryptHash(algorithm[0], nil, 0, bytes, #bytes, digest, 32)
    crypto.BCryptCloseAlgorithmProvider(algorithm[0], 0)
    assert(status >= 0, 'Game hash failed')

    local hash = (ffi.string(digest, 32):gsub('.', function(c)
        return ('%02x'):format(c:byte())
    end))
    assert(hash == 'e04d1716603c075eb0c8e1e21cf1093a664adc5249efab396bfa08d7b09d0c3a', 'Unsupported Game.dll ' .. hash)
end

--- 验证当前进程为已锁定的 x86 InnerJAPI 与目标 Game.dll，通过后返回模块基址。
---@return userdata # 已校验的 Game.dll 模块句柄
return function()
    if verified_module then
        return verified_module
    end
    assert(ffi.sizeof('void*') == 4 and type(require('jass.japi').LoadToc) == 'function', 'Requires x86 InnerJAPI')
    assert(kernel.GetModuleHandleA('inner_font_size.dll') == ffi.NULL, 'Custom font DLL must not be loaded')
    local module = kernel.GetModuleHandleA('Game.dll')
    assert(module ~= ffi.NULL, 'Game.dll unavailable')
    fingerprint(module)
    verified_module = module
    return module
end
