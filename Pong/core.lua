_G.Pong = _G.Pong or {}
local Pong = _G.Pong

Pong.const = Pong.const or {}
Pong.util = Pong.util or {}
Pong.core = Pong.core or {}
Pong.settings = Pong.settings or {}
Pong.cpu = Pong.cpu or {}

local C = Pong.const
local Util = Pong.util
local Core = Pong.core
local Settings = Pong.settings
local CPU = Pong.cpu

function Core.triggerCommand(commandText)
    local cmdText = Util.normalizeCommandText(commandText)
    if cmdText == "" or not Cmd then
        return
    end
    pcall(function()
        Cmd(cmdText)
    end)
end

function Core.triggerConfiguredCommand(st, configKey)
    local cfg = Settings.settings(st)
    Core.triggerCommand(cfg[configKey])
end

function Core.sideUsesPlaybackMaster(st, side, cfg)
    cfg = cfg or Settings.settings(st)
    if side == "left" then
        return cfg.player1UseMaster and st.player1MasterObj ~= nil
    end
    return cfg.player2UseMaster and st.player2MasterObj ~= nil
end

function Core.sideLabel(st, side, cfg)
    cfg = cfg or Settings.settings(st)
    if side == "left" then
        return Core.sideUsesPlaybackMaster(st, side, cfg) and ("P1 M" .. tostring(cfg.player1Master)) or "P1 CPU"
    end
    return Core.sideUsesPlaybackMaster(st, side, cfg) and ("P2 M" .. tostring(cfg.player2Master)) or "P2 CPU"
end

function Core.controlSummary(st)
    local cfg = Settings.settings(st)
    local p1 = Core.sideUsesPlaybackMaster(st, "left", cfg) and ("P1:M" .. tostring(cfg.player1Master)) or "P1:CPU"
    local p2 = Core.sideUsesPlaybackMaster(st, "right", cfg) and ("P2:M" .. tostring(cfg.player2Master)) or "P2:CPU"
    return p1 .. " | " .. p2
end

function Core.matchStatus(st, side, event)
    local actor = Core.sideLabel(st, side)
    if event == "return" then
        return actor .. " returns the ball"
    end
    if event == "score" then
        return actor .. " scores"
    end
    if event == "win" then
        return actor .. " wins the match"
    end
    return actor
end

function Core.buildScoreLine(st, cfg)
    cfg = cfg or Settings.settings(st)
    return string.format("%s %d  :  %d %s", Core.sideLabel(st, "left", cfg), st.leftScore or 0, st.rightScore or 0, Core.sideLabel(st, "right", cfg))
end

function Core.buildLeadLine(st, cfg)
    cfg = cfg or Settings.settings(st)
    local leftLabel = Core.sideLabel(st, "left", cfg)
    local rightLabel = Core.sideLabel(st, "right", cfg)
    local leftScore = st.leftScore or 0
    local rightScore = st.rightScore or 0
    if leftScore == rightScore then
        return string.format("%s and %s are tied at %d", leftLabel, rightLabel, leftScore)
    end
    if leftScore > rightScore then
        return string.format("%s leads by %d", leftLabel, leftScore - rightScore)
    end
    return string.format("%s leads by %d", rightLabel, rightScore - leftScore)
end

function Core.pointOverlayVisible(st)
    return (st.roundPauseTimer or 0) > 0 or (st.gameOver and st.roundPauseText ~= nil and st.roundPauseText ~= "")
end

function Core.startPointBreak(st, scoringSide, serveDirection)
    local cfg = Settings.settings(st)
    st.roundPauseTimer = C.POINT_FLASH_SECONDS
    st.roundPauseText = Core.matchStatus(st, scoringSide, "score") .. "\n" .. Core.buildLeadLine(st, cfg)
    st.pendingServeDirection = serveDirection
    st.statusText = st.roundPauseText
end

function Core.getPlaybackMaster(index)
    local playback = ShowData and ShowData() and ShowData().Masters and ShowData().Masters.Playback or nil
    if not playback then
        return nil
    end
    local direct = nil
    pcall(function() direct = playback[index] end)
    if direct then
        return direct
    end
    local viaPtr = nil
    pcall(function()
        if playback.Ptr then
            viaPtr = playback:Ptr(index)
        end
    end)
    if viaPtr then
        return viaPtr
    end
    local byName = nil
    pcall(function() byName = playback["Playback" .. tostring(index)] end)
    return byName
end

function Core.readMasterNormedValue(master)
    if not master then
        return nil
    end
    local direct = nil
    pcall(function() direct = master.NormedValue end)
    if tonumber(direct) ~= nil then
        return tonumber(direct)
    end
    local lower = nil
    pcall(function() lower = master.normedValue end)
    if tonumber(lower) ~= nil then
        return tonumber(lower)
    end
    local viaGet = nil
    pcall(function()
        if master.Get then
            viaGet = master:Get("NormedValue")
        end
    end)
    if tonumber(viaGet) ~= nil then
        return tonumber(viaGet)
    end
    return nil
end

function Core.centerPaddleY()
    return math.floor((C.VFIELD_H - C.VPADDLE_H) / 2)
end

function Core.applyMasterToPaddle(st, paddleYKey, paddleVKey, masterObj)
    local oldY = st[paddleYKey]
    local masterValue = Core.readMasterNormedValue(masterObj)
    if masterValue == nil then
        st[paddleVKey] = 0
        return false
    end
    local norm = Util.clamp(masterValue, 0, 100) / 100
    st[paddleYKey] = math.floor((1 - norm) * (C.VFIELD_H - C.VPADDLE_H) + 0.5)
    st[paddleVKey] = st[paddleYKey] - oldY
    return true
end

function Core.refreshMasterBindings(st)
    local cfg = Settings.settings(st)
    st.player1MasterObj = cfg.player1UseMaster and Core.getPlaybackMaster(cfg.player1Master) or nil
    st.player2MasterObj = cfg.player2UseMaster and Core.getPlaybackMaster(cfg.player2Master) or nil
end

function Core.setBallVelocity(st, direction, vy)
    local dir = (direction and direction < 0) and -1 or 1
    local targetVy = tonumber(vy) or 0
    local cfg = Settings.settings(st)
    local baseSpeed = tonumber(cfg.ballSpeedStart) or C.BALL_SPEED_START
    local speed = math.sqrt((baseSpeed * baseSpeed) + (targetVy * targetVy))
    local clampedVy = Util.clamp(targetVy, -C.BALL_BOUNCE_VY_MAX, C.BALL_BOUNCE_VY_MAX)
    local vx = math.sqrt(math.max((speed * speed) - (clampedVy * clampedVy), 1))
    st.ballVX = dir * vx
    st.ballVY = clampedVy
end

function Core.setGeometry(obj, x, y, w, h)
    if not obj then
        return
    end
    obj.X = math.floor(x)
    obj.Y = math.floor(y)
    if w ~= nil then obj.W = math.floor(w) end
    if h ~= nil then obj.H = math.floor(h) end
end

function Core.resetBall(st, direction)
    st.ballX = math.floor((C.VFIELD_W - C.VBALL_SIZE) / 2)
    st.ballY = math.floor((C.VFIELD_H - C.VBALL_SIZE) / 2)
    local serveDir = direction or ((math.random() < 0.5) and -1 or 1)
    local serveVy = (math.random() * 2 - 1) * 4
    Core.setBallVelocity(st, serveDir, serveVy)
end

function Core.resetGame(st)
    st.leftScore = 0
    st.rightScore = 0
    st.leftPaddleY = Core.centerPaddleY()
    st.rightPaddleY = Core.centerPaddleY()
    st.leftPaddleV = 0
    st.rightPaddleV = 0
    st.leftCpuMotionV = 0
    st.rightCpuMotionV = 0
    st.leftCpuTargetY = Core.centerPaddleY()
    st.rightCpuTargetY = Core.centerPaddleY()
    st.cpuDecisionTimer = 0
    st.roundPauseTimer = 0
    st.roundPauseText = nil
    st.pendingServeDirection = nil
    st.paused = false
    st.gameOver = false
    if CPU.reseedCpuRandom then
        CPU.reseedCpuRandom(st)
    end
    st.statusText = Core.controlSummary(st)
    Core.resetBall(st)
end

function Core.paddleTouchesBall(paddleX, paddleY, ballX, ballY)
    return ballX + C.VBALL_SIZE >= paddleX
        and ballX <= paddleX + C.VPADDLE_W
        and ballY + C.VBALL_SIZE >= paddleY
        and ballY <= paddleY + C.VPADDLE_H
end

function Core.bounceWalls(st)
    if st.ballY <= 0 and st.ballVY < 0 then
        st.ballY = 0
        st.ballVY = -st.ballVY
    elseif st.ballY >= C.VFIELD_H - C.VBALL_SIZE and st.ballVY > 0 then
        st.ballY = C.VFIELD_H - C.VBALL_SIZE
        st.ballVY = -st.ballVY
    end
end

function Core.scoreFor(st, side)
    local cfg = Settings.settings(st)
    local isLeft = side == "left"
    local scoreKey = isLeft and "leftScore" or "rightScore"
    local scoreCommandKey = isLeft and "p1ScoreCommand" or "p2ScoreCommand"
    local serveDirection = isLeft and 1 or -1
    st[scoreKey] = (st[scoreKey] or 0) + 1
    if st[scoreKey] >= (tonumber(cfg.winScore) or C.WIN_SCORE_DEFAULT) then
        st.gameOver = true
        st.paused = true
        st.statusText = Core.matchStatus(st, side, "win")
        st.roundPauseText = st.statusText
        st.roundPauseTimer = 0
        st.pendingServeDirection = nil
        Core.triggerConfiguredCommand(st, "matchOverCommand")
    else
        Core.triggerConfiguredCommand(st, scoreCommandKey)
        Core.startPointBreak(st, side, serveDirection)
    end
end

function Core.reboundFromPaddle(st, paddleY, paddleVelocity, direction)
    local speed = math.min(C.BALL_SPEED_MAX, math.sqrt((st.ballVX * st.ballVX) + (st.ballVY * st.ballVY)) + C.BALL_SPEED_GAIN)
    local paddleCenter = paddleY + (C.VPADDLE_H / 2)
    local ballCenter = st.ballY + (C.VBALL_SIZE / 2)
    local impact = Util.clamp((ballCenter - paddleCenter) / (C.VPADDLE_H / 2), -1, 1)
    local newVy = (impact * C.BALL_BOUNCE_VY_MAX) + ((paddleVelocity or 0) * C.BALL_SPIN_FACTOR)
    local maxVy = speed * 0.85
    newVy = Util.clamp(newVy, -maxVy, maxVy)
    local newVx = math.sqrt(math.max((speed * speed) - (newVy * newVy), 1))
    st.ballVX = (direction and direction < 0) and -newVx or newVx
    st.ballVY = newVy
end

function Core.updateBall(st)
    st.ballX = st.ballX + st.ballVX
    st.ballY = st.ballY + st.ballVY
    Core.bounceWalls(st)
    local leftX = C.PADDLE_INSET
    local rightX = C.VFIELD_W - C.PADDLE_INSET - C.VPADDLE_W
    if st.ballVX < 0 and Core.paddleTouchesBall(leftX, st.leftPaddleY, st.ballX, st.ballY) then
        st.ballX = leftX + C.VPADDLE_W
        Core.reboundFromPaddle(st, st.leftPaddleY, st.leftPaddleV, 1)
        st.statusText = Core.matchStatus(st, "left", "return")
        Core.triggerConfiguredCommand(st, "p1ReturnCommand")
    elseif st.ballVX > 0 and Core.paddleTouchesBall(rightX, st.rightPaddleY, st.ballX, st.ballY) then
        st.ballX = rightX - C.VBALL_SIZE
        Core.reboundFromPaddle(st, st.rightPaddleY, st.rightPaddleV, -1)
        st.statusText = Core.matchStatus(st, "right", "return")
        Core.triggerConfiguredCommand(st, "p2ReturnCommand")
    end
    if st.ballX < -C.VBALL_SIZE then
        Core.scoreFor(st, "right")
    elseif st.ballX > C.VFIELD_W then
        Core.scoreFor(st, "left")
    end
end

function Core.initializeGameState(st)
    if Settings.loadSettingsFromPluginVars then
        Settings.loadSettingsFromPluginVars(st)
    end
    st.running = true
    st.window = nil
    Settings.settings(st)
    st.speed = st.settings.tickSeconds
    Core.refreshMasterBindings(st)
    Core.resetGame(st)
    if st.settings.player1UseMaster and not st.player1MasterObj then
        st.statusText = "P1 master not found, using CPU fallback"
    elseif st.settings.player2UseMaster and not st.player2MasterObj then
        st.statusText = "P2 master not found, using CPU fallback"
    end
end

function Core.windowIsAlive(st)
    local alive = false
    pcall(function()
        if st.window and st.window.IsValid then
            alive = st.window:IsValid()
        end
    end)
    return alive
end

return function()
    return Pong.core
end
