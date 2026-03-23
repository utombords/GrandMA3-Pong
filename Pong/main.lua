local pluginName = select(1, ...)
local componentName = select(2, ...)
local signalTable = select(3, ...) or {}
local myHandle = select(4, ...)

_G.Pong = _G.Pong or {}
local Pong = _G.Pong

Pong.const = Pong.const or {}
Pong.util = Pong.util or {}
Pong.core = Pong.core or {}
Pong.settings = Pong.settings or {}
Pong.cpu = Pong.cpu or {}
Pong.ui = Pong.ui or {}
Pong.ctx = Pong.ctx or {}

local C = Pong.const
Pong.state = Pong.state or {
    running = false,
    speed = C.DEFAULT_TICK_SECONDS or 0.01,
}
Pong.state.settings = Pong.state.settings or {}

local Util = Pong.util
local Core = Pong.core
local Settings = Pong.settings
local UI = Pong.ui

local function withState(action)
    return function(...)
        local st = Pong.state
        if st then
            return action(st, ...)
        end
    end
end

local function registerSignalHandlers()
    signalTable.PongRestart = withState(function(st)
        Core.resetGame(st)
        UI.paintScene(st)
    end)

    signalTable.PongPause = withState(function(st)
        if st.gameOver then
            return
        end
        st.paused = not st.paused
        st.statusText = st.paused and "Paused" or "Back in play"
        UI.paintScene(st)
    end)

    signalTable.PongSettings = withState(function(st)
        Settings.openSettings(st)
    end)

    signalTable.PongSettingsTab = withState(function(st, caller, value)
        Settings.showSettingsTab(st, tostring(value or C.SETTINGS_TAB_GENERAL))
    end)

    signalTable.PongSettingsToggleCheckbox = withState(function(_st, caller)
        Settings.toggleCheckbox(caller)
    end)

    signalTable.PongSettingsApply = withState(function(st)
        Settings.applySettingsFromWindow(st)
    end)

    signalTable.PongSettingsCancel = withState(function(st)
        Settings.closeSettingsWindow(st)
    end)

    signalTable.PongClose = withState(function(st)
        Settings.closeSettingsWindow(st)
        st.running = false
        Util.closeWindowObject(st.window)
    end)
end

local function getModules()
    return Pong.settings, Pong.cpu, Pong.ui
end

local function main(displayHandle, _argument)
    local settingsModule, cpuModule, uiModule = getModules()
    if not (settingsModule and settingsModule.settings and settingsModule.openSettings) then
        ErrEcho("Pong: settings component missing. Re-import the UserPlugin folder and try again.")
        return
    end
    if not (cpuModule and cpuModule.updateCpuTargets and cpuModule.applyPlayerMove and cpuModule.updateCpu) then
        ErrEcho("Pong: cpu component missing. Re-import the UserPlugin folder and try again.")
        return
    end
    if not (uiModule and uiModule.buildWindow and uiModule.paintScene) then
        ErrEcho("Pong: ui component missing. Re-import the UserPlugin folder and try again.")
        return
    end

    Pong.ctx.pluginName = pluginName
    Pong.ctx.componentName = componentName
    Pong.ctx.signalTable = signalTable
    Pong.ctx.myHandle = myHandle

    registerSignalHandlers()

    local display = displayHandle or (GetFocusDisplay and GetFocusDisplay()) or nil
    local overlay = display and display.ScreenOverlay or nil
    if not overlay then
        ErrEcho("Pong: could not get screen overlay.")
        return
    end

    if Time then
        math.randomseed(math.floor(Time() * 1000))
    end

    Util.closeExistingWindow(overlay)
    Util.closeExistingSettingsWindow(overlay)

    local st = Pong.state
    st.screenOverlay = overlay
    Core.initializeGameState(st)
    uiModule.buildWindow(display, overlay, st)
    uiModule.paintScene(st)

    while st.running do
        if st.window == nil or not Core.windowIsAlive(st) then
            break
        end

        if not st.gameOver then
            if (st.roundPauseTimer or 0) > 0 then
                st.roundPauseTimer = math.max(0, (st.roundPauseTimer or 0) - (st.speed or C.DEFAULT_TICK_SECONDS))
                if st.roundPauseTimer <= 0 then
                    local serveDirection = st.pendingServeDirection
                    st.roundPauseText = nil
                    st.pendingServeDirection = nil
                    Core.resetBall(st, serveDirection)
                    st.statusText = "Next serve live"
                end
            elseif not st.paused then
                local ballX, ballY = st.ballX, st.ballY
                local ballVX, ballVY = st.ballVX, st.ballVY
                cpuModule.updateCpuTargets(st, ballX, ballY, ballVX, ballVY)
                cpuModule.applyPlayerMove(st, ballVX)
                cpuModule.updateCpu(st, ballVX)
                Core.updateBall(st)
            end
        end

        uiModule.paintScene(st)

        if coroutine and coroutine.yield then
            coroutine.yield(st.speed or C.DEFAULT_TICK_SECONDS)
        else
            break
        end
    end

    st.running = false
end

return main
