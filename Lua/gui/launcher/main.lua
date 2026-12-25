local function normalizePath(value)
	return tostring(value or ""):gsub("\\", "/")
end

local function scriptDir()
	local source = debug.getinfo(1, "S").source
	source = source:gsub("^@", "")
	source = normalizePath(source)
	return source:match("^(.*)/[^/]+$") or "."
end

local launcherDir = scriptDir()
local libRoot = launcherDir:match("^(.*)/Lua/gui/launcher$")
if libRoot then
	local runtimeBin = libRoot .. "/Lua/gui/runtime/bin"
	package.cpath = runtimeBin .. "/?.dll;" .. package.cpath
end

local gui = require("yue.gui")

local selectionFile = arg[1]
if not selectionFile or selectionFile == "" then
	error("missing selection file")
end
local historyFile = arg[2]
local versionStateFile = arg[3]
local unitOnly = arg[4] == "war3lib"
local terrainEnabled = arg[4] == 'World' or arg[4] == 'Classic'
local terrainItems = {{value='Classic',title='原版地形 (Classic)'},{value='World',title='新版地形 (World)'}}
local platformEnabled = arg[4] == "platforms"
local testContextFile = arg[5]

-- Optional per-project presentation; preserve existing Xlimon defaults.
local projectTitle = os.getenv("WAR3_LAUNCH_TITLE") or "异度幻世篇2启动"
local windowTitle = os.getenv("WAR3_LAUNCH_WINDOW_TITLE") or "Xlimon Launcher"
local defaultCompiler = os.getenv("WAR3_LAUNCH_COMPILER") == "vjassc" and "vjassc" or "jasshelper"

local state = {
    terrain = terrainEnabled and arg[4] or nil,
    network = "single",
    players = "1",
	platform = "kk", -- Deliberately not restored from history.
	action = "start",
	version = "VERSION_ALPHA",
	compiler = defaultCompiler,
    engine = "ydlua",
    scenario = "current",
}

local groups = {}
local playerSection
local summaryLabel
local win
local bindShortcutKeys
local finishSelection

local actionItems = {
	{ value = "start", title = "全量启动" },
	{ value = "incremental", title = "增量启动" },
	{ value = "compile", title = "仅编译" },
	{ value = "legacy", title = "启动已有地图" },
}

local versionItems = {
	{ value = "VERSION_ALPHA", title = "内测" },
	{ value = "VERSION_BETA", title = "公测" },
	{ value = "VERSION_UNITTEST", title = "单元测试" },
	{ value = "VERSION_RELEASE", title = "正式" },
}

local compilerItems = {
	{ value = "jasshelper", title = "jasshelper" },
	{ value = "vjassc",     title = "vjassc" },
}
local platformItems = {{value="kk",title="KK"}, {value="11",title="11"}}

local engineItems = {{ value = "ydlua", title = "YDLua" }, { value = "innerjapi", title = "InnerJapi" }}

local scenarioItems = {{value="current", title="当前单测文件"}, {value="empty", title="空地图"}}
local networkItems = {{value="single",title="单机"},{value="lan",title="多开"}}
local playerItems = {}
for i=1,6 do playerItems[i]={value=tostring(i),title=tostring(i).."人"} end
local titles = {
    network = {}, players = {},
    platform = {}, terrain = {},
    scenario = {},
    engine = {},
	action = {},
	version = {},
	compiler = {},
}

local function registerTitles(groupName, items)
	for _, item in ipairs(items) do
		titles[groupName][item.value] = item.title
	end
end

registerTitles("network", networkItems)
registerTitles("players", playerItems)
registerTitles("action", actionItems)
registerTitles("version", versionItems)
registerTitles("compiler", compilerItems)
registerTitles("engine", engineItems)
registerTitles("scenario", scenarioItems)
registerTitles("platform", platformItems)
registerTitles("terrain", terrainItems)

local function readKeyValueFile(filePath)
	local result = {}
	if not filePath or filePath == "" then
		return result
	end
	local file = io.open(filePath, "r")
	if not file then
		return result
	end
	for line in file:lines() do
		local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
		if key then
			result[key] = value
		end
	end
	file:close()
	return result
end

local versionState = readKeyValueFile(versionStateFile)
local platformVersionLabels = {}
local currentTestFile = readKeyValueFile(testContextFile).test_file or "未读取到测试文件"
local currentTestName = currentTestFile:match("[^/\\]+$") or currentTestFile

local function normalizeHistoryAction(history)
	if history.action == "compile" then
		return "compile"
	elseif history.action == "incremental" then
		return "incremental"
	elseif history.action == "legacy" or history.launchMode == "direct" then
		return "legacy"
	elseif history.launchMode == "fast" or history.launchMode == "slow" then
		return "incremental"
	end
	return "start"
end

local function loadHistory()
	local history = readKeyValueFile(historyFile)
    if unitOnly then
        if titles.engine[history.engine] then state.engine = history.engine end
        if titles.scenario[history.scenario] then state.scenario = history.scenario end
    end
	local action = normalizeHistoryAction(history)
	if titles.action[action] then
		state.action = action
	end
	if titles.version[history.version] then
		state.version = history.version
	end
	if titles.compiler[history.compiler] then
		state.compiler = history.compiler
	else
		state.compiler = defaultCompiler
	end
end

loadHistory()
if unitOnly then
    state.version = "VERSION_UNITTEST"
    projectTitle = "War3Lib 单元测试"
    windowTitle = "War3Lib Launcher"
end

local function createFont(size, weight)
	return gui.Font.create("Microsoft YaHei UI", size, weight or "normal", "normal")
end

local fontTitle = createFont(24, "bold")
local fontGroup = createFont(17, "bold")
local fontNormal = createFont(16, "normal")
local fontSmall = createFont(15, "normal")
local fontTiny = createFont(11, "normal")

local function setBackground(view, color)
	if view.setbackgroundcolor then
		view:setbackgroundcolor(color)
	end
end

local function makeContainer(style, color)
	local container = gui.Container.create()
	container:setstyle(style)
	if color then
		setBackground(container, color)
	end
	return container
end

local function makeLabel(text, style, font, color)
	local label = gui.Label.create(text)
	label:setstyle(style or {})
	label:setalign("start")
	if font then
		label:setfont(font)
	end
	label:setcolor(color or "#FFFFFF")
	return label
end

local function styleButton(button, font, textColor)
	if font then
		button:setfont(font)
	end
	if button.setcolor then
		button:setcolor(textColor or "#FFFFFF")
	end
end

local function updateSummary()
	if not summaryLabel then
		return
	end
    if terrainEnabled or platformEnabled then
        local file = versionStateFile
        if terrainEnabled then file = file:gsub('version_state%.txt$', 'version_state_'..state.terrain..'.txt') end
        if state.platform == '11' then file = file:gsub('version_state%.txt$', 'version_state_11.txt') end
        local values = readKeyValueFile(file)
        for _, item in ipairs(platformVersionLabels) do
            item.label:settext(item.prefix .. (values[item.key] or '无记录'))
        end
    end
	local actionText = titles.action[state.action]
    if state.action ~= "compile" then actionText = actionText .. " / " .. (state.network == "lan" and ("局域网" .. state.players .. "人") or "单机") end
	local versionText = titles.version[state.version]
    if terrainEnabled then versionText = state.terrain .. " / " .. versionText end
    if platformEnabled then versionText = titles.platform[state.platform] .. " / " .. versionText end
    if unitOnly then versionText = titles.engine[state.engine] .. " / " .. titles.scenario[state.scenario] end
	if state.action == "legacy" then
		summaryLabel:settext(string.format("%s / %s / 不走编译", actionText, versionText))
	else
		summaryLabel:settext(string.format("%s / %s / %s", actionText, versionText, titles.compiler[state.compiler]))
	end
end

local function refreshCompilerEnabled()
	local enabled = state.action ~= "legacy"
	for _, item in ipairs(groups.compiler or {}) do
		item.button:setenabled(enabled)
		if item.button.setcolor then
			item.button:setcolor(enabled and "#FFFFFF" or "#888888")
		end
	end
end

local function refreshChecks()
	for groupName, items in pairs(groups) do
		for _, item in ipairs(items) do
			item.button:setchecked(item.value == state[groupName])
		end
	end
	refreshCompilerEnabled()
    if playerSection then playerSection:setvisible(state.network == "lan" and state.action ~= "compile") end
    for _, item in ipairs(groups.network or {}) do item.button:setenabled(state.action ~= "compile") end
end

local function selectGroup(groupName, value)
	if groupName == "compiler" and state.action == "legacy" then
		return
	end
    if (groupName == "network" or groupName == "players") and state.action == "compile" then return end
	state[groupName] = value
	refreshChecks()
	updateSummary()
end

local function makeRadioButton(groupName, item, width)
	local button = gui.Button.create({ title = item.title, type = "radio" })
	button:setstyle({ Width = width, Height = 38, Margin = 4 })
	styleButton(button, fontNormal)
	bindShortcutKeys(button)
	button:setchecked(state[groupName] == item.value)
	function button:onclick()
		selectGroup(groupName, item.value)
	end

	groups[groupName] = groups[groupName] or {}
	groups[groupName][#groups[groupName] + 1] = {
		value = item.value,
		button = button,
	}
	return button
end

local function makeGroup(parent, title, groupName, items, buttonWidth)
	local section = makeContainer({
		Height = 88,
		MarginLeft = 22,
		MarginRight = 22,
		MarginTop = 10,
		FlexDirection = "column",
	}, "#242936")
	parent:addchildview(section)

	section:addchildview(makeLabel(title, {
		Height = 30,
		MarginLeft = 12,
		MarginTop = 8,
	}, fontGroup, "#FFFFFF"))

	local row = makeContainer({
		Height = 42,
		MarginLeft = 8,
		MarginRight = 8,
		FlexDirection = "row",
		AlignItems = "center",
	}, nil)
	section:addchildview(row)

	for _, item in ipairs(items) do
		row:addchildview(makeRadioButton(groupName, item, buttonWidth))
	end
    return section, row
end

local function versionStateValue(version, name)
	local value = versionState[version .. "_" .. name]
	if value and value ~= "" then
		return value
	end
	return "无记录"
end

local function makeVersionCell(item)
	local cell = makeContainer({
		Width = 175,
		Height = 82,
		Margin = 4,
		FlexDirection = "column",
		AlignItems = "center",
	}, nil)
	local button = makeRadioButton("version", item, 154)
	cell:addchildview(button)
	local fullLabel = makeLabel("[上次全量]" .. versionStateValue(item.value, "full"), {
		Width = 168,
		Height = 17,
		MarginTop = 2,
	}, fontTiny, "#FFFFFF")
    cell:addchildview(fullLabel)
	local modifiedLabel = makeLabel("[上次修改]" .. versionStateValue(item.value, "modified"), {
		Width = 168,
		Height = 17,
	}, fontTiny, "#FFFFFF")
    cell:addchildview(modifiedLabel)
    table.insert(platformVersionLabels, {label=fullLabel, prefix='[上次全量]', key=item.value..'_full'})
    table.insert(platformVersionLabels, {label=modifiedLabel, prefix='[上次修改]', key=item.value..'_modified'})
	return cell
end

local function makeVersionGroup(parent)
	local section = makeContainer({
		Height = 128,
		MarginLeft = 22,
		MarginRight = 22,
		MarginTop = 10,
		FlexDirection = "column",
	}, "#242936")
	parent:addchildview(section)

	section:addchildview(makeLabel("版本", {
		Height = 30,
		MarginLeft = 12,
		MarginTop = 8,
	}, fontGroup, "#FFFFFF"))

	local row = makeContainer({
		Height = 86,
		MarginLeft = 8,
		MarginRight = 8,
		FlexDirection = "row",
		AlignItems = "center",
	}, nil)
	section:addchildview(row)
	for _, item in ipairs(versionItems) do
		row:addchildview(makeVersionCell(item))
	end
end

local function writeSelection(status)
	local file, err = io.open(selectionFile, "w")
	if not file then
		error("write selection failed: " .. tostring(err))
	end
	file:write("status=", status, "\n")
	if status == "ok" then
        file:write("network=", state.network, "\nplayers=", state.players, "\n")
		file:write("action=", state.action, "\n")
		file:write("version=", state.version, "\n")
		file:write("compiler=", state.compiler, "\n")
        if terrainEnabled then file:write("terrain=", state.terrain, "\n") end
        if platformEnabled then file:write("platform=", state.platform, "\n") end
        if unitOnly then
            file:write("engine=", state.engine, "\n")
            file:write("scenario=", state.scenario, "\n")
        end
	end
	file:close()
end

local function closeWindow()
	if win then
		win:close()
	else
		gui.MessageLoop.quit()
	end
end

function finishSelection(status)
	writeSelection(status)
	closeWindow()
end

local function handleShortcutKey(event)
	local key = event and event.key
	if key == "Escape" or key == "Esc" then
		finishSelection("cancel")
		return true
	elseif key == "Enter" or key == "Return" then
		finishSelection("ok")
		return true
	end
	return false
end

function bindShortcutKeys(view)
	if not view or not view.onkeydown then
		return
	end
	function view:onkeydown(event)
		return handleShortcutKey(event)
	end
end

local function createMainView()
	local root = makeContainer({
		FlexGrow = 1,
		FlexDirection = "column",
	}, "#1B1F2A")
	root:setfocusable(true)
	bindShortcutKeys(root)

	local caption = makeContainer({
		Height = 42,
		FlexDirection = "row",
		AlignItems = "center",
		JustifyContent = "space-between",
	}, "#0A8FBF")
	caption:setmousedowncanmovewindow(true)
	root:addchildview(caption)

	local title = makeLabel(projectTitle, {
		Width = 300,
		Height = 36,
		MarginLeft = 16,
	}, fontTitle, "#F7FBFF")
	title:setmousedowncanmovewindow(true)
	caption:addchildview(title)

	local close = gui.Button.create("×")
	close:setstyle({ Width = 42, Height = 42 })
	styleButton(close, createFont(20, "bold"))
	bindShortcutKeys(close)
	function close:onclick()
		closeWindow()
	end

	caption:addchildview(close)

    local _, networkRow = makeGroup(root, "启动方式", "network", networkItems, 110)
    -- Separate parent keeps the two radio groups independent while sharing a row.
    playerSection = makeContainer({
        Width = 432, Height = 42, MarginLeft = 12,
        FlexDirection = "row", AlignItems = "center",
    }, nil)
    networkRow:addchildview(playerSection)
    for _, item in ipairs(playerItems) do
        playerSection:addchildview(makeRadioButton("players", item, 64))
    end
	makeGroup(root, "启动动作", "action", actionItems, 160)
	if not unitOnly then makeVersionGroup(root) end
	makeGroup(root, "编译器", "compiler", compilerItems, 160)
    if terrainEnabled then makeGroup(root, "地图地形", "terrain", terrainItems, 230) end
    if platformEnabled then
        makeGroup(root, "目标平台", "platform", platformItems, 160)
        root:addchildview(makeLabel("11：独立构建并加 _11 后缀；服务接口由项目适配层提供", {Height=26, MarginLeft=34}, fontTiny, "#B8C0CC"))
    end
    if unitOnly then
        makeGroup(root, "Lua引擎", "engine", engineItems, 160)
        makeGroup(root, "测试入口", "scenario", scenarioItems, 220)
        root:addchildview(makeLabel("当前单测：" .. currentTestName, {Height=26, MarginLeft=34, MarginTop=6}, fontSmall, "#FFFFFF"))
        root:addchildview(makeLabel(currentTestFile, {Height=28, MarginLeft=34, MarginRight=24}, fontTiny, "#B8C0CC"))
    end

	local bottom = makeContainer({
		Height = 82,
		MarginLeft = 22,
		MarginRight = 22,
		MarginTop = 10,
		FlexDirection = "row",
		AlignItems = "center",
		JustifyContent = "space-between",
	}, "#202531")
	root:addchildview(bottom)

	summaryLabel = makeLabel("", {
		Width = 520,
		Height = 42,
		MarginLeft = 14,
	}, fontSmall, "#FFFFFF")
	bottom:addchildview(summaryLabel)

	local buttons = makeContainer({
		Width = 210,
		Height = 44,
		MarginRight = 8,
		FlexDirection = "row",
		AlignItems = "center",
		JustifyContent = "flex-end",
	}, nil)
	bottom:addchildview(buttons)

	local cancel = gui.Button.create("取消")
	cancel:setstyle({ Width = 84, Height = 38, MarginRight = 8 })
	styleButton(cancel, fontNormal, "#000000")
	bindShortcutKeys(cancel)
	function cancel:onclick()
		finishSelection("cancel")
	end

	buttons:addchildview(cancel)

	local launch = gui.Button.create("启动")
	launch:setstyle({ Width = 100, Height = 38 })
	styleButton(launch, fontNormal, "#000000")
	bindShortcutKeys(launch)
	if launch.makedefault then
		launch:makedefault()
	end
	function launch:onclick()
		finishSelection("ok")
	end

	buttons:addchildview(launch)

	refreshChecks()
	updateSummary()
	return root
end

win = gui.Window.create({ frame = false })
win:settitle(windowTitle)
win:setresizable(false)
win:setmaximizable(false)
win:setminimizable(false)
win:sethasshadow(true)
local mainView = createMainView()
win:setcontentview(mainView)
win:setcontentsize({ width = 800, height = unitOnly and 700 or (terrainEnabled and 670 or (platformEnabled and 710 or 580)) })
win:center()
function win.onclose()
	gui.MessageLoop.quit()
end

win:activate()
mainView:focus()
gui.MessageLoop.run()
