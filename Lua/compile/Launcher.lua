local fu = require "lua.utils.FileUtils"
local path = require "Lua.path"

local launcher = {}

local function normalize(value)
	return tostring(value or ""):gsub("\\", "/"):gsub("/+", "/"):gsub("/+$", "")
end

local function powershellString(value)
	return "'" .. tostring(value or ""):gsub("'", "''") .. "'"
end

local function utf8ToUtf16Le(value)
	local bytes = {}
	for _, code in utf8.codes(tostring(value or "")) do
		if code <= 0xFFFF then
			table.insert(bytes, string.char(code % 256, math.floor(code / 256) % 256))
		else
			code = code - 0x10000
			local high = 0xD800 + math.floor(code / 0x400)
			local low = 0xDC00 + (code % 0x400)
			table.insert(bytes, string.char(high % 256, math.floor(high / 256) % 256))
			table.insert(bytes, string.char(low % 256, math.floor(low / 256) % 256))
		end
	end
	return table.concat(bytes)
end

local function base64Encode(data)
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local result = {}
	for i = 1, #data, 3 do
		local b1 = data:byte(i) or 0
		local b2 = data:byte(i + 1)
		local b3 = data:byte(i + 2)
		local n = b1 * 65536 + (b2 or 0) * 256 + (b3 or 0)
		local c1 = math.floor(n / 262144) % 64
		local c2 = math.floor(n / 4096) % 64
		local c3 = math.floor(n / 64) % 64
		local c4 = n % 64
		table.insert(result, alphabet:sub(c1 + 1, c1 + 1))
		table.insert(result, alphabet:sub(c2 + 1, c2 + 1))
		table.insert(result, b2 and alphabet:sub(c3 + 1, c3 + 1) or "=")
		table.insert(result, b3 and alphabet:sub(c4 + 1, c4 + 1) or "=")
	end
	return table.concat(result)
end

local function powershellCommand(script)
	local wrapped = "$ProgressPreference='SilentlyContinue'; " .. script
	return "powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand " .. base64Encode(utf8ToUtf16Le(wrapped))
end

local function commandSucceeded(ok, exitType, exitCode)
	if ok == true or ok == 0 then
		return true
	end
	return exitType == "exit" and exitCode == 0
end

local function toWinPath(value)
	return tostring(value or ""):gsub("/", "\\")
end

local function openWithAntigravity(filePath)
	local target = filePath:gsub("/", "\\")
	local quotedTarget = '"' .. target:gsub('"', '\\"') .. '"'
	local ps = table.concat({
		"$cmd=(Get-Command antigravity.cmd -ErrorAction SilentlyContinue).Source",
		"if(-not $cmd){$cmd=(Get-Command antigravity -ErrorAction Stop).Source}",
		"Start-Process -FilePath $cmd -ArgumentList @(" .. powershellString(quotedTarget) .. ") -WindowStyle Hidden"
	}, "; ")
	return os.execute(powershellCommand(ps))
end

launcher.OpenWithAntigravity = openWithAntigravity

local function openWithPowerShellTail(filePath)
	local target = filePath:gsub("/", "\\")
	local tailScript = table.concat({
		"[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)",
		"$OutputEncoding=[System.Text.UTF8Encoding]::new($false)",
		"chcp 65001 > $null",
		"$path=" .. powershellString(target),
		"$Host.UI.RawUI.WindowTitle='War3 Log Tail - ' + [System.IO.Path]::GetFileName($path)",
		"Write-Host ('[日志追踪] ' + $path)",
		"Get-Content -LiteralPath $path -Encoding UTF8 -Wait -Tail 80"
	}, "; ")
	local encodedTail = base64Encode(utf8ToUtf16Le(tailScript))
	local ps = table.concat({
		"$p=Start-Process -FilePath powershell.exe -ArgumentList @('-NoExit','-NoProfile','-ExecutionPolicy','Bypass','-EncodedCommand'," .. powershellString(encodedTail) .. ") -PassThru",
		"try{$null=$p.WaitForInputIdle(5000)}catch{}",
		"for($i=0;$i -lt 50 -and $p.MainWindowHandle -eq 0;$i++){Start-Sleep -Milliseconds 100;$p.Refresh()}",
		"if($p.MainWindowHandle -ne 0){",
		"Add-Type -AssemblyName System.Windows.Forms",
		"$sig='[DllImport(\"user32.dll\")] public static extern bool SetProcessDPIAware(); [DllImport(\"user32.dll\")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint); [DllImport(\"user32.dll\")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect); public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }'",
		"Add-Type -Namespace War3Lib -Name NativeWindow -MemberDefinition $sig",
		"[War3Lib.NativeWindow]::SetProcessDPIAware()|Out-Null",
		"$area=[System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea",
		"$width=1186",
		"$height=773",
		"$x=[Math]::Max($area.Left,$area.Right-$width)",
		"$y=$area.Top",
		"[War3Lib.NativeWindow]::MoveWindow($p.MainWindowHandle,$x,$y,$width,$height,$true)|Out-Null",
		"Start-Sleep -Milliseconds 200",
		"$rect=New-Object War3Lib.NativeWindow+RECT",
		"if([War3Lib.NativeWindow]::GetWindowRect($p.MainWindowHandle,[ref]$rect)){",
		"$actualWidth=$rect.Right-$rect.Left",
		"$actualHeight=$rect.Bottom-$rect.Top",
		"$x=[Math]::Max($area.Left,$area.Right-$actualWidth)",
		"[War3Lib.NativeWindow]::MoveWindow($p.MainWindowHandle,$x,$y,$actualWidth,$actualHeight,$true)|Out-Null",
		"}",
		"}"
	}, "; ")
	return os.execute(powershellCommand(ps))
end

launcher.OpenWithPowerShellTail = openWithPowerShellTail


---@class ManualWar3Session
---@field sessionId string
---@field slot string
---@field pid integer
---@field creationUtcTicks string
---@field sessionPath string
---@field gamePath string
---@field logDir string

---@type ManualWar3Session?
local last_session

local function manual_command(script)
    local command = "[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false); $ErrorActionPreference='Stop'; " .. script
    return 'pwsh.exe -NoProfile -NonInteractive -OutputFormat Text -EncodedCommand ' .. base64Encode(utf8ToUtf16Le(command))
end

-- 同一次调用的控制台只传固定字段，完整清单及启动前日志快照保存在 session.json。
---@param line string
---@return ManualWar3Session?
local function parse_session(line)
    local id, slot, pid, ticks, folder, game, logs = line:match(
        '^WAR3_MANUAL_V1\t([%d%-a-f]+)\t(%a+)\t(%d+)\t(%d+)\t([^\t]+)\t([^\t]+)\t([^\t]+)$')
    if not id or (slot ~= 'ManualPrimary' and slot ~= 'ManualSecondary') then
        return nil
    end
    if normalize(folder):lower() ~= 'd:/war3lantest/sessions/' .. id or
        normalize(logs):lower():sub(1, #normalize(game) + 1) ~= normalize(game):lower() .. '/' then
        return nil
    end
    return {
        sessionId = id, slot = slot, pid = tonumber(pid), creationUtcTicks = ticks,
        sessionPath = folder, gamePath = game, logDir = logs,
    }
end

---@param session ManualWar3Session?
---@param timeout_seconds integer?
---@return boolean
function launcher.WaitAndOpenNewLog(session, timeout_seconds)
    if not session or not session.sessionPath then
        print('[日志追踪] 无法唯一确认启动会话，跳过打开日志')
        return false
    end
    local script = "& 'D:/War3LanTest/manual/Show-SessionLog.ps1' -SessionPath " .. powershellString(session.sessionPath)
        .. ' -TimeoutSeconds ' .. tostring(math.floor(tonumber(timeout_seconds) or 60))
    local ok, kind, code = os.execute(manual_command(script))
    if not commandSucceeded(ok, kind, code) then
        print('[日志追踪] 无法确认本局新日志 ' .. session.logDir)
        return false
    end
    return true
end

---@return string?
function launcher.GetLogDir()
    return last_session and last_session.logDir
end

---@param mapPath string
---@param displayName string|nil
---@param projectRoot string|nil
---@return boolean, ManualWar3Session?
function launcher.StartWar3File(mapPath, displayName, projectRoot)
    last_session = nil
    if not require('Lua.compile.PackageValidation').check(mapPath) then return false end
    local script = '$m=& ' .. powershellString(path.libRoot .. '/script/LocalTestProfile.ps1')
        .. ' -ProjectPath ' .. powershellString(projectRoot or path.project)
        .. ' -GamePath ' .. powershellString(path.gamePath)
        .. ' -WEPath ' .. powershellString(path.we)
        .. ' -MapPath ' .. powershellString(mapPath)
        .. " -PassThru; if(!$m){exit 1}; [Console]::WriteLine((@('WAR3_MANUAL_V1',$m.sessionId,$m.slot,"
        .. '$m.pid,$m.creationUtcTicks,$m.sessionPath,$m.gamePath,$m.logDir) -join [char]9))'
    local pipe = io.popen(manual_command(script), 'r')
    if not pipe then return false end
    local count = 0
    for line in pipe:lines() do
        local session = parse_session(line:gsub('\r$', ''))
        if session then
            last_session = session
            count = count + 1
        else
            print(line)
        end
    end
    local ok, kind, code = pipe:close()
    if not commandSucceeded(ok, kind, code) or count ~= 1 then
        last_session = nil
        print('[本地测试环境] 未确认唯一启动会话，请检查启动信息')
        return false
    end
    print('[' .. path.buildVersion .. '] ' .. last_session.slot .. ' 启动成功 ' .. (displayName or mapPath))
    return true, last_session
end

---@param suffix string?
---@return boolean, ManualWar3Session?
function launcher.StartWar3(suffix)
    local name = path.mapName .. (suffix or '') .. '.w3x'
    return launcher.StartWar3File(path.project .. '/output/' .. name, name)
end

---@param suffix string?
---@return boolean
function launcher.StartWar3AndWaitLog(suffix)
    local started, session = launcher.StartWar3(suffix)
    if started then launcher.WaitAndOpenNewLog(session) end
    return started
end

---@param map_path string
---@param display_name string?
---@param project_root string?
---@return boolean
function launcher.StartWar3FileAndWaitLog(map_path, display_name, project_root)
    local started, session = launcher.StartWar3File(map_path, display_name, project_root)
    if started then launcher.WaitAndOpenNewLog(session) end
    return started
end

return launcher
