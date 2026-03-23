_G.Pong = _G.Pong or {}
local Pong = _G.Pong

Pong.settings = Pong.settings or {}

local Settings = Pong.settings
local C = Pong.const
local Util = Pong.util
local Core = Pong.core
local UI = Pong.ui
local State = Pong.state

local SETTINGS_SCHEMA = {
    { key = "player1UseMaster", kind = "bool", default = true },
    { key = "player1Master", kind = "number", default = C.DEFAULT_PLAYER1_MASTER, min = 1, integer = true },
    { key = "player2UseMaster", kind = "bool", default = false },
    { key = "player2Master", kind = "number", default = C.DEFAULT_PLAYER2_MASTER, min = 1, integer = true },
    { key = "tickSeconds", kind = "number", default = C.DEFAULT_TICK_SECONDS, min = 0.005, max = 0.1 },
    { key = "winScore", kind = "number", default = C.WIN_SCORE_DEFAULT, min = 1, integer = true },
    { key = "ballSpeedStart", kind = "number", default = C.BALL_SPEED_START, min = 4, max = 20 },
    { key = "ballIcon", kind = "icon", default = C.BALL_ICON_DEFAULT },
    { key = "p1ReturnCommand", kind = "command", default = "" },
    { key = "p2ReturnCommand", kind = "command", default = "" },
    { key = "p1ScoreCommand", kind = "command", default = "" },
    { key = "p2ScoreCommand", kind = "command", default = "" },
    { key = "matchOverCommand", kind = "command", default = "" },
    { key = "cpuBaseSpeed", kind = "number", default = C.CPU_BASE_SPEED, min = 1, max = C.CPU_MAX_SPEED },
    { key = "cpuAccelFactor", kind = "number", default = C.CPU_ACCEL_FACTOR, min = 0.02, max = 1.0 },
    { key = "cpuTurnBoost", kind = "number", default = C.CPU_TURN_BOOST, min = 1.0, max = 3.0 },
    { key = "cpuAimError", kind = "number", default = C.CPU_AIM_ERROR, min = 0, max = 120 },
}

local SETTINGS_BY_KEY = {}
for _, definition in ipairs(SETTINGS_SCHEMA) do
    SETTINGS_BY_KEY[definition.key] = definition
end

local function getSettingDefinition(key)
    return SETTINGS_BY_KEY[key]
end

function Settings.defaultSettings()
    local defaults = {}
    for _, definition in ipairs(SETTINGS_SCHEMA) do
        defaults[definition.key] = definition.default
    end
    return defaults
end

function Settings.settings(st)
    st = st or State
    State.settings = State.settings or Settings.defaultSettings()
    st.settings = st.settings or State.settings or Settings.defaultSettings()
    local cfg = st.settings
    for _, definition in ipairs(SETTINGS_SCHEMA) do
        if cfg[definition.key] == nil then
            cfg[definition.key] = definition.default
        end
    end
    State.settings = cfg
    return cfg
end

function Settings.normalizeBallIcon(iconName)
    local wanted = tostring(iconName or ""):lower()
    for _, option in ipairs(C.BALL_ICON_OPTIONS) do
        if wanted == option:lower() then
            return option
        end
    end
    return C.BALL_ICON_DEFAULT
end

function Settings.normalizeSettingValue(key, value, fallback)
    local definition = getSettingDefinition(key)
    if not definition then
        return value
    end

    local resolvedFallback = fallback
    if resolvedFallback == nil then
        resolvedFallback = definition.default
    end

    if definition.kind == "bool" then
        if value == nil then
            return resolvedFallback
        end
        return Util.isChecked(value)
    end

    if definition.kind == "number" then
        local num = tonumber(value)
        if num == nil then
            num = resolvedFallback
        end
        if definition.integer then
            num = math.floor(num)
        end
        if definition.min ~= nil or definition.max ~= nil then
            local low = definition.min or num
            local high = definition.max or num
            num = Util.clamp(num, low, high)
        end
        return num
    end

    if definition.kind == "icon" then
        return Settings.normalizeBallIcon(value or resolvedFallback)
    end

    if definition.kind == "command" then
        return Util.normalizeCommandText(value or resolvedFallback)
    end

    if value == nil then
        return resolvedFallback
    end
    return tostring(value)
end

function Settings.getBallIconIndex(iconName)
    local normalized = Settings.normalizeBallIcon(iconName)
    for index, option in ipairs(C.BALL_ICON_OPTIONS) do
        if option == normalized then
            return index
        end
    end
    return 1
end

function Settings.applyBallIcon(st)
    if st and st.ball then
        st.ball.Icon = Settings.normalizeBallIcon(Settings.settings(st).ballIcon)
    end
end

function Settings.getPluginVarsObject()
    if not PluginVars then
        return nil
    end
    local vars = nil
    pcall(function()
        if Pong.ctx and Pong.ctx.pluginName and Pong.ctx.pluginName ~= "" then
            vars = PluginVars(Pong.ctx.pluginName)
        end
    end)
    if vars == nil then
        pcall(function()
            vars = PluginVars()
        end)
    end
    if vars and vars.Ptr then
        local first = nil
        pcall(function()
            first = vars:Ptr(1)
        end)
        if first then
            vars = first
        end
    end
    return vars
end

function Settings.readPluginVar(vars, key)
    local value = nil
    pcall(function()
        value = GetVar(vars, key)
    end)
    return value
end

function Settings.writePluginVar(vars, key, value)
    pcall(function()
        SetVar(vars, key, value)
    end)
end

function Settings.loadSettingsFromPluginVars(st)
    local vars = Settings.getPluginVarsObject()
    if not vars or not GetVar then
        return
    end
    local cfg = Settings.settings(st)
    for _, definition in ipairs(SETTINGS_SCHEMA) do
        local value = Settings.readPluginVar(vars, definition.key)
        if value ~= nil then
            cfg[definition.key] = Settings.normalizeSettingValue(definition.key, value, cfg[definition.key])
        end
    end
    State.settings = cfg
    if st then st.settings = cfg end
end

function Settings.saveSettingsToPluginVars(st)
    local vars = Settings.getPluginVarsObject()
    if not vars or not SetVar then
        return
    end
    local cfg = Settings.settings(st)
    for _, definition in ipairs(SETTINGS_SCHEMA) do
        local normalizedValue = Settings.normalizeSettingValue(definition.key, cfg[definition.key], definition.default)
        if definition.kind == "bool" then
            Settings.writePluginVar(vars, definition.key, normalizedValue and "1" or "0")
        elseif definition.kind == "number" then
            Settings.writePluginVar(vars, definition.key, tostring(normalizedValue))
        else
            Settings.writePluginVar(vars, definition.key, normalizedValue)
        end
    end
end

function Settings.closeSettingsWindow(st)
    if not st then
        return
    end
    Util.closeWindowObject(st.settingsWindow)
    st.settingsWindow = nil
    st.settingsRefs = nil
    st.settingsPages = nil
    st.settingsTabButtons = nil
end

function Settings.showSettingsTab(st, tab)
    if not st then
        return
    end
    st.settingsActiveTab = tab or C.SETTINGS_TAB_GENERAL
    if st.settingsPages then
        if st.settingsPages.general then
            st.settingsPages.general.Visible = (st.settingsActiveTab == C.SETTINGS_TAB_GENERAL)
        end
        if st.settingsPages.cpu then
            st.settingsPages.cpu.Visible = (st.settingsActiveTab == C.SETTINGS_TAB_CPU)
        end
        if st.settingsPages.events then
            st.settingsPages.events.Visible = (st.settingsActiveTab == C.SETTINGS_TAB_EVENTS)
        end
    end
    if st.settingsTabButtons then
        if st.settingsTabButtons.general then
            Util.setBackcolor(st.settingsTabButtons.general, st.settingsActiveTab == C.SETTINGS_TAB_GENERAL and "8.11" or "7.4")
        end
        if st.settingsTabButtons.cpu then
            Util.setBackcolor(st.settingsTabButtons.cpu, st.settingsActiveTab == C.SETTINGS_TAB_CPU and "8.11" or "7.4")
        end
        if st.settingsTabButtons.events then
            Util.setBackcolor(st.settingsTabButtons.events, st.settingsActiveTab == C.SETTINGS_TAB_EVENTS and "8.11" or "7.4")
        end
    end
end

function Settings.createSettingsLabel(parent, anchors, text)
    return Util.createUIObject(parent, "UIObject", {
        Anchors = anchors,
        Text = text,
        Texture = "",
        HasHover = "No",
        TextalignmentH = "Left",
        TextalignmentV = "Centre"
    })
end

function Settings.createSettingsHeader(parent, anchors, text)
    local header = Util.createUIObject(parent, "UIObject", {
        Anchors = anchors,
        Text = text,
        Texture = "corner15",
        HasHover = "No",
        TextalignmentH = "Left",
        TextalignmentV = "Centre",
        Margin = "12,0,12,0"
    })
    Util.setBackcolor(header, "7.3")
    return header
end

function Settings.createSettingsEdit(parent, anchors, name, value, options)
    options = options or {}
    local edit = Util.createUIObject(parent, "LineEdit", {
        Anchors = anchors,
        Name = name,
        Texture = "corner15",
        Content = tostring(value or ""),
        PluginComponent = Pong.ctx.myHandle,
        HideFocusFrame = "Yes"
    })
    if options.numeric then
        edit.VkPluginName = "TextInputNumOnly"
        edit.Filter = options.filter or "0123456789."
        edit.MaxTextLength = options.maxLen or 8
    else
        edit.VkPluginName = "TextInput"
        if options.maxLen then
            edit.MaxTextLength = options.maxLen
        end
    end
    return edit
end

function Settings.createSettingsCheckbox(parent, anchors, text, checked)
    return Util.createUIObject(parent, "CheckBox", {
        Anchors = anchors,
        Text = text,
        State = checked and 1 or 0,
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsToggleCheckbox"
    })
end

function Settings.toggleCheckbox(caller)
    if not caller then
        return
    end
    caller.State = Util.isChecked(caller.State) and 0 or 1
end

function Settings.readSettingFromControl(refs, key)
    local definition = getSettingDefinition(key)
    local ref = refs and refs[key]
    if not definition or not ref then
        return nil
    end
    if definition.kind == "bool" then
        return ref.State
    end
    if definition.kind == "icon" then
        local index = (ref.GetListSelectedItemIndex and ref:GetListSelectedItemIndex()) or 1
        return C.BALL_ICON_OPTIONS[index]
    end
    return Util.readEditContent(ref)
end

function Settings.createSettingsSwipe(parent, anchors, text, options, selectedIndex)
    local swipe = Util.createUIObject(parent, "SwipeButton", {
        Anchors = anchors,
        Text = text,
        Texture = "corner15",
        TextalignmentH = "Centre",
        TextalignmentV = "Centre",
        Focus = "CanHaveFocus",
        PluginComponent = Pong.ctx.myHandle
    })
    for index, option in ipairs(options or {}) do
        swipe:AddListNumericItem(option, index)
    end
    if swipe.SelectListItemByIndex then
        swipe:SelectListItemByIndex(selectedIndex or 1)
    end
    return swipe
end

function Settings.applySettingsFromWindow(st)
    local refs = st and st.settingsRefs
    if not refs then
        return
    end
    local cfg = Settings.settings(st)
    for _, definition in ipairs(SETTINGS_SCHEMA) do
        local rawValue = Settings.readSettingFromControl(refs, definition.key)
        cfg[definition.key] = Settings.normalizeSettingValue(definition.key, rawValue, cfg[definition.key])
    end
    Settings.saveSettingsToPluginVars(st)

    st.speed = cfg.tickSeconds
    Core.refreshMasterBindings(st)
    Settings.applyBallIcon(st)
    st.statusText = "Settings applied | " .. Core.controlSummary(st)
    Core.resetBall(st)
    UI.paintScene(st)
    Settings.closeSettingsWindow(st)
end

function Settings.openSettings(st)
    local overlay = st and st.screenOverlay or nil
    local cfg = Settings.settings(st)
    if not overlay then
        st.statusText = "Settings dialog unavailable"
        return
    end

    Util.closeExistingSettingsWindow(overlay)

    local root, rootRows = Util.createUIObject(overlay, "BaseInput", {
        Name = C.SETTINGS_WINDOW_NAME,
        W = 920,
        H = 600,
        Columns = 1,
        Rows = 4,
        AutoClose = "No",
        CloseOnEscape = "Yes"
    })
    rootRows[1].SizePolicy, rootRows[1].Size = "Fixed", 52
    rootRows[2].SizePolicy, rootRows[2].Size = "Fixed", 46
    rootRows[3].SizePolicy = "Stretch"
    rootRows[4].SizePolicy, rootRows[4].Size = "Fixed", 56

    local titleBar, _, titleCols = Util.createUIObject(root, "TitleBar", {
        Columns = 2,
        Rows = 1,
        Texture = "corner2",
        Anchors = "0,0,0,0"
    })
    titleCols[1].SizePolicy = "Stretch"
    titleCols[2].SizePolicy, titleCols[2].Size = "Fixed", 50
    Util.createUIObject(titleBar, "TitleButton", {
        Text = "Pong Settings",
        Icon = "object_playback",
        ShowAdditionalInfo = "Yes",
        AdditionalInfo = "Control, CPU, and event settings",
        TextalignmentH = "Centre",
        Texture = "corner1",
        Anchors = "0,0"
    })
    Util.createUIObject(titleBar, "CloseButton", {
        Anchors = "1,0",
        Texture = "corner2",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsCancel"
    })

    local tabs, _, tabCols = Util.createUIObject(root, "UILayoutGrid", {
        Columns = 3,
        Rows = 1,
        Margin = "14,10,14,0",
        DefaultMargin = "6,0,6,0",
        Anchors = "0,1,0,1"
    })
    tabCols[1].SizePolicy, tabCols[1].Size = "Stretch", 1
    tabCols[2].SizePolicy, tabCols[2].Size = "Stretch", 1
    tabCols[3].SizePolicy, tabCols[3].Size = "Stretch", 1

    st.settingsTabButtons = {}
    st.settingsTabButtons.general = Util.createUIObject(tabs, "Button", {
        Text = "Control / Match",
        Texture = "corner15",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsTab",
        SignalValue = C.SETTINGS_TAB_GENERAL,
        Anchors = "0,0"
    })
    st.settingsTabButtons.cpu = Util.createUIObject(tabs, "Button", {
        Text = "CPU",
        Texture = "corner15",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsTab",
        SignalValue = C.SETTINGS_TAB_CPU,
        Anchors = "1,0"
    })
    st.settingsTabButtons.events = Util.createUIObject(tabs, "Button", {
        Text = "Events",
        Texture = "corner15",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsTab",
        SignalValue = C.SETTINGS_TAB_EVENTS,
        Anchors = "2,0"
    })

    local content = Util.createUIObject(root, "UIObject", {
        Texture = "",
        HasHover = "No",
        Anchors = "0,2,0,2"
    })

    st.settingsRefs = {}
    st.settingsPages = {}

    local generalPage, generalRows, generalCols = Util.createUIObject(content, "UILayoutGrid", {
        Columns = 4,
        Rows = 6,
        Margin = "16,14,16,14",
        DefaultMargin = "10,6,10,6",
        Anchors = "0,0,0,0",
        Visible = true
    })
    generalCols[1].SizePolicy, generalCols[1].Size = "Fixed", 165
    generalCols[2].SizePolicy, generalCols[2].Size = "Stretch", 1
    generalCols[3].SizePolicy, generalCols[3].Size = "Fixed", 165
    generalCols[4].SizePolicy, generalCols[4].Size = "Stretch", 1
    for i = 1, 6 do
        generalRows[i].SizePolicy, generalRows[i].Size = "Fixed", (i == 1 or i == 4) and 36 or 48
    end
    st.settingsPages.general = generalPage

    Settings.createSettingsHeader(generalPage, { left = 0, right = 3, top = 0, bottom = 0 }, "Control")
    st.settingsRefs.player1UseMaster = Settings.createSettingsCheckbox(generalPage, { left = 0, right = 1, top = 1, bottom = 1 }, "Player 1 uses playback master", cfg.player1UseMaster)
    st.settingsRefs.player2UseMaster = Settings.createSettingsCheckbox(generalPage, { left = 2, right = 3, top = 1, bottom = 1 }, "Player 2 uses playback master", cfg.player2UseMaster)
    Settings.createSettingsLabel(generalPage, { left = 0, right = 0, top = 2, bottom = 2 }, "Player 1 Master")
    st.settingsRefs.player1Master = Settings.createSettingsEdit(generalPage, { left = 1, right = 1, top = 2, bottom = 2 }, "PongCfgP1Master", cfg.player1Master, { numeric = true, filter = "0123456789", maxLen = 4 })
    Settings.createSettingsLabel(generalPage, { left = 2, right = 2, top = 2, bottom = 2 }, "Player 2 Master")
    st.settingsRefs.player2Master = Settings.createSettingsEdit(generalPage, { left = 3, right = 3, top = 2, bottom = 2 }, "PongCfgP2Master", cfg.player2Master, { numeric = true, filter = "0123456789", maxLen = 4 })

    Settings.createSettingsHeader(generalPage, { left = 0, right = 3, top = 3, bottom = 3 }, "Match")
    Settings.createSettingsLabel(generalPage, { left = 0, right = 0, top = 4, bottom = 4 }, "Tick Seconds")
    st.settingsRefs.tickSeconds = Settings.createSettingsEdit(generalPage, { left = 1, right = 1, top = 4, bottom = 4 }, "PongCfgTick", cfg.tickSeconds, { numeric = true, filter = "0123456789.", maxLen = 6 })
    Settings.createSettingsLabel(generalPage, { left = 2, right = 2, top = 4, bottom = 4 }, "Winning Score")
    st.settingsRefs.winScore = Settings.createSettingsEdit(generalPage, { left = 3, right = 3, top = 4, bottom = 4 }, "PongCfgWinScore", cfg.winScore, { numeric = true, filter = "0123456789", maxLen = 4 })
    Settings.createSettingsLabel(generalPage, { left = 0, right = 0, top = 5, bottom = 5 }, "Ball Speed")
    st.settingsRefs.ballSpeedStart = Settings.createSettingsEdit(generalPage, { left = 1, right = 1, top = 5, bottom = 5 }, "PongCfgBallSpeed", cfg.ballSpeedStart, { numeric = true, filter = "0123456789.", maxLen = 6 })
    st.settingsRefs.ballIcon = Settings.createSettingsSwipe(generalPage, { left = 2, right = 3, top = 5, bottom = 5 }, "", C.BALL_ICON_OPTIONS, Settings.getBallIconIndex(cfg.ballIcon))

    local cpuPage, cpuRows, cpuCols = Util.createUIObject(content, "UILayoutGrid", {
        Columns = 4,
        Rows = 4,
        Margin = "16,14,16,14",
        DefaultMargin = "10,6,10,6",
        Anchors = "0,0,0,0",
        Visible = false
    })
    cpuCols[1].SizePolicy, cpuCols[1].Size = "Fixed", 165
    cpuCols[2].SizePolicy, cpuCols[2].Size = "Stretch", 1
    cpuCols[3].SizePolicy, cpuCols[3].Size = "Fixed", 165
    cpuCols[4].SizePolicy, cpuCols[4].Size = "Stretch", 1
    for i = 1, 4 do
        cpuRows[i].SizePolicy, cpuRows[i].Size = "Fixed", (i == 1) and 36 or 48
    end
    st.settingsPages.cpu = cpuPage

    Settings.createSettingsHeader(cpuPage, { left = 0, right = 3, top = 0, bottom = 0 }, "CPU Motion")
    Settings.createSettingsLabel(cpuPage, { left = 0, right = 0, top = 1, bottom = 1 }, "CPU Speed")
    st.settingsRefs.cpuBaseSpeed = Settings.createSettingsEdit(cpuPage, { left = 1, right = 1, top = 1, bottom = 1 }, "PongCfgCpuSpeed", cfg.cpuBaseSpeed, { numeric = true, filter = "0123456789.", maxLen = 6 })
    Settings.createSettingsLabel(cpuPage, { left = 2, right = 2, top = 1, bottom = 1 }, "Aim Error")
    st.settingsRefs.cpuAimError = Settings.createSettingsEdit(cpuPage, { left = 3, right = 3, top = 1, bottom = 1 }, "PongCfgCpuAim", cfg.cpuAimError, { numeric = true, filter = "0123456789.", maxLen = 6 })
    Settings.createSettingsLabel(cpuPage, { left = 0, right = 0, top = 2, bottom = 2 }, "Acceleration")
    st.settingsRefs.cpuAccelFactor = Settings.createSettingsEdit(cpuPage, { left = 1, right = 1, top = 2, bottom = 2 }, "PongCfgCpuAccel", cfg.cpuAccelFactor, { numeric = true, filter = "0123456789.", maxLen = 6 })
    Settings.createSettingsLabel(cpuPage, { left = 2, right = 2, top = 2, bottom = 2 }, "Turn Boost")
    st.settingsRefs.cpuTurnBoost = Settings.createSettingsEdit(cpuPage, { left = 3, right = 3, top = 2, bottom = 2 }, "PongCfgCpuTurnBoost", cfg.cpuTurnBoost, { numeric = true, filter = "0123456789.", maxLen = 6 })
    Settings.createSettingsLabel(cpuPage, { left = 0, right = 3, top = 3, bottom = 3 }, "Aim error adds smooth inaccuracy. Speed, acceleration, and turn boost stay exposed; deeper glide tuning stays internal.")

    local eventsPage, eventsRows, eventsCols = Util.createUIObject(content, "UILayoutGrid", {
        Columns = 2,
        Rows = 6,
        Margin = "16,14,16,14",
        DefaultMargin = "10,6,10,6",
        Anchors = "0,0,0,0",
        Visible = false
    })
    eventsCols[1].SizePolicy, eventsCols[1].Size = "Fixed", 170
    eventsCols[2].SizePolicy, eventsCols[2].Size = "Stretch", 1
    for i = 1, 6 do
        eventsRows[i].SizePolicy, eventsRows[i].Size = "Fixed", i == 1 and 36 or 50
    end
    st.settingsPages.events = eventsPage

    Settings.createSettingsHeader(eventsPage, { left = 0, right = 1, top = 0, bottom = 0 }, "Event Commands")
    Settings.createSettingsLabel(eventsPage, { left = 0, right = 0, top = 1, bottom = 1 }, "P1 Return")
    st.settingsRefs.p1ReturnCommand = Settings.createSettingsEdit(eventsPage, { left = 1, right = 1, top = 1, bottom = 1 }, "PongCfgP1Return", cfg.p1ReturnCommand)
    Settings.createSettingsLabel(eventsPage, { left = 0, right = 0, top = 2, bottom = 2 }, "P2 Return")
    st.settingsRefs.p2ReturnCommand = Settings.createSettingsEdit(eventsPage, { left = 1, right = 1, top = 2, bottom = 2 }, "PongCfgP2Return", cfg.p2ReturnCommand)
    Settings.createSettingsLabel(eventsPage, { left = 0, right = 0, top = 3, bottom = 3 }, "P1 Score")
    st.settingsRefs.p1ScoreCommand = Settings.createSettingsEdit(eventsPage, { left = 1, right = 1, top = 3, bottom = 3 }, "PongCfgP1Score", cfg.p1ScoreCommand)
    Settings.createSettingsLabel(eventsPage, { left = 0, right = 0, top = 4, bottom = 4 }, "P2 Score")
    st.settingsRefs.p2ScoreCommand = Settings.createSettingsEdit(eventsPage, { left = 1, right = 1, top = 4, bottom = 4 }, "PongCfgP2Score", cfg.p2ScoreCommand)
    Settings.createSettingsLabel(eventsPage, { left = 0, right = 0, top = 5, bottom = 5 }, "Match Over")
    st.settingsRefs.matchOverCommand = Settings.createSettingsEdit(eventsPage, { left = 1, right = 1, top = 5, bottom = 5 }, "PongCfgMatchOver", cfg.matchOverCommand)

    local footer, _, footerCols = Util.createUIObject(root, "UILayoutGrid", {
        Columns = 3,
        Rows = 1,
        Margin = "16,10,16,16",
        DefaultMargin = "8,0,8,0",
        Anchors = "0,3,0,3"
    })
    footerCols[1].SizePolicy = "Stretch"
    footerCols[2].SizePolicy, footerCols[2].Size = "Fixed", 120
    footerCols[3].SizePolicy, footerCols[3].Size = "Fixed", 120
    Util.createUIObject(footer, "UIObject", {
        Text = "",
        Texture = "",
        HasHover = "No",
        Anchors = "0,0"
    })
    Util.createUIObject(footer, "Button", {
        Text = "Cancel",
        Texture = "corner15",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsCancel",
        Anchors = "1,0"
    })
    Util.createUIObject(footer, "Button", {
        Text = "Apply",
        Texture = "corner15",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettingsApply",
        Anchors = "2,0"
    })

    st.settingsWindow = root
    st.settingsActiveTab = st.settingsActiveTab or C.SETTINGS_TAB_GENERAL
    Settings.showSettingsTab(st, st.settingsActiveTab)
end

return function()
    return Settings
end
