-- 用例：启动期字体兼容安装、FDF 字宽一致、缓存调用与默认 32ppem 上限回归
-- 只读取本地字形，不参与玩法；本用例拥有帧和定时器，stop() 逆序释放。
local M = {}
local print = require('jass.log').info
local api = require('jass.japi')
local jass = require('jass.common')
local storm = require('jass.storm')
local compat = require('lualib.ui.innerjapi.font_compat')
local ffi = require('ffi')
---@type integer[] # 本用例创建并拥有的 TEXT 帧
local frames = {}
local timer
local sample = string.rep('智', 24)
local path = 'Fonts\\dfst-m3u.ttf'
local checks = 0

---@param ok boolean # 当前原生断言结果
---@param message string # 失败定位文本
---@return nil # 失败抛错，成功计数
local function check(ok, message)
    assert(ok, message)
    checks = checks + 1
end

--- 由各宿主在 UI 初始化后调用，仅读取本地字形指标。
---@return integer # 本端完成的原生断言数
function M.probe()
    checks = 0
    check(api.FrameSetTextFont == compat.set, 'bootstrap installed before test module load')
    check(not package.loaded['lualib.ui.innerjapi.font_size'], 'ordinary fonts do not load the unlock module')
    local cached = api.FrameSetTextFont
    check(compat.install(api) == cached and compat.install(api) == cached, 'idempotent installation')
    check(compat.get_original(api) ~= cached, 'original native retained for diagnostics')
    local definitions = {}
    local sizes = { 0.0076153846, 0.011, 0.04 }
    for index, size in ipairs(sizes) do
        definitions[#definitions + 1] = ('Frame "TEXT" "FontCompat%d" { FrameFont "%s", %.10f, "", }')
            :format(index, path, size)
    end
    -- 同环境多客户端共享文件目录；按玩家区分，避免同时写入和加载同一 FDF。
    local file = 'ui\\font_compat-P' .. (jass.GetPlayerId(jass.GetLocalPlayer()) + 1)
    storm.save(file .. '.fdf', table.concat(definitions, '\n'))
    storm.save(file .. '.toc', file .. '.fdf\r\n')
    api.LoadToc(file .. '.toc')
    for index, size in ipairs(sizes) do
        local reference_width, reference_ppem
        for mode = 1, 3 do
            local frame = api.CreateFrameByTagName('TEXT', 'FontCompatSample' .. #frames,
                api.GetGameUI(), 'FontCompat' .. index, #frames)
            check(frame ~= 0, 'TEXT allocation')
            frames[#frames + 1] = frame
            if mode == 2 then
                api.FrameSetTextFont(frame, path, size)
            elseif mode == 3 then
                cached(frame, path, size)
            end
            api.FrameSetText(frame, sample)
            api.FrameSetAbsolutePoint(frame, 0, 0.03 + (mode - 1) * 0.26, 0.51 - (index - 1) * 0.09)
            -- 1.27 TEXT +0x30 指向字体引用，引用 +0x20 指向字体对象，+0xA4 保存 ppem。
            local ref = assert(tonumber(ffi.cast('unsigned int*', ffi.cast('unsigned char*', frame) + 0x30)[0]))
            local font = assert(tonumber(ffi.cast('unsigned int*', ffi.cast('unsigned char*', ref) + 0x20)[0]))
            local pixels = assert(tonumber(ffi.cast('unsigned int*', ffi.cast('unsigned char*', font) + 0xA4)[0]))
            local width = api.FrameGetTextWidth(frame)
            check(width > 0 and pixels > 0, 'nonempty glyphs')
            if mode == 1 then
                reference_width, reference_ppem = width, pixels
            else
                check(math.abs(width - reference_width) < 0.000001 and pixels == reference_ppem,
                    'installed and cached setter match FDF')
            end
            check(index ~= 3 or pixels == 32, 'default 32ppem cap retained')
            print(('FONT_COMPAT size=%.10f mode=%d ppem=%d width=%.8f'):format(size, mode, pixels, width))
            if index == 3 then
                api.FrameShow(frame, false)
            end
        end
    end
    local game = ffi.cast('unsigned char*', ffi.load('kernel32').GetModuleHandleA('Game.dll'))
    -- 两处字号钳制的分支操作码 0x7E 为 jle；普通 setter 不得将其改成解锁用的 jmp。
    check(game[0xDA5B0] == 0x7E and game[0xE1261] == 0x7E, 'both cap branches untouched')
    print('PASS: font compatibility assertions=' .. checks)
    print('[FONT_COMPAT_READY]')
    return checks
end

--- 释放本用例拥有的本地帧和定时器；支持重复调用。
---@return nil # 不改变字体上限
function M.stop()
    if timer then
        jass.PauseTimer(timer)
        jass.DestroyTimer(timer)
        timer = nil
    end
    for i = #frames, 1, -1 do
        api.DestroyFrame(frames[i])
    end
    frames = {}
end

--- UI 就绪后启动一次本地比较，完成标记仅写日志。
---@return nil # 定时器由 stop 释放
function M.start()
    timer = jass.CreateTimer()
    jass.TimerStart(timer, 1.5, false, function()
        local ok, err = xpcall(M.probe, debug.traceback)
        if ok then
            print('[UT_DONE] font_compat')
        else
            print('FAIL: ' .. tostring(err))
        end
    end)
end
return M
