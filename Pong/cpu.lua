_G.Pong = _G.Pong or {}
local Pong = _G.Pong

Pong.cpu = Pong.cpu or {}

local CPU = Pong.cpu
local C = Pong.const
local Util = Pong.util
local Core = Pong.core
local Settings = Pong.settings

function CPU.reseedCpuRandom(st)
    local maxSeed = 2147483646
    local function nextSeed()
        return math.random(1, maxSeed)
    end
    st.leftCpuRandomState = nextSeed()
    st.rightCpuRandomState = nextSeed()
    st.cpuTimerRandomState = nextSeed()
    st.leftCpuLastApproaching = nil
    st.rightCpuLastApproaching = nil
    st.leftCpuRestBias = 0
    st.rightCpuRestBias = 0
    st.leftCpuRestBiasTarget = 0
    st.rightCpuRestBiasTarget = 0
    st.leftCpuAimBias = 0
    st.rightCpuAimBias = 0
    st.leftCpuAimBiasTarget = 0
    st.rightCpuAimBiasTarget = 0
end

function CPU.nextCpuRandom(st, key)
    local state = tonumber(st[key]) or 1
    state = (1103515245 * state + 12345) % 2147483648
    st[key] = state
    return state / 2147483648
end

function CPU.isBallApproaching(side, ballVX)
    local vx = tonumber(ballVX) or 0
    if side == "left" then
        return vx < 0
    end
    return vx > 0
end

function CPU.updateRestBias(st, side)
    local isLeft = side == "left"
    local randomKey = isLeft and "leftCpuRandomState" or "rightCpuRandomState"
    local biasKey = isLeft and "leftCpuRestBias" or "rightCpuRestBias"
    local targetKey = isLeft and "leftCpuRestBiasTarget" or "rightCpuRestBiasTarget"
    local bias = tonumber(st[biasKey]) or 0
    local target = tonumber(st[targetKey])

    if target == nil or math.abs(target - bias) < 1.5 then
        target = (CPU.nextCpuRandom(st, randomKey) * 2 - 1) * C.CPU_REST_BIAS_RANGE
        st[targetKey] = target
    end

    bias = bias + ((target - bias) * C.CPU_REST_BIAS_BLEND)
    st[biasKey] = bias
    return bias
end

function CPU.updateAimBias(st, side, errorRange)
    local isLeft = side == "left"
    local randomKey = isLeft and "leftCpuRandomState" or "rightCpuRandomState"
    local biasKey = isLeft and "leftCpuAimBias" or "rightCpuAimBias"
    local targetKey = isLeft and "leftCpuAimBiasTarget" or "rightCpuAimBiasTarget"
    local range = math.max(0, tonumber(errorRange) or 0)
    if range <= 0 then
        st[biasKey] = 0
        st[targetKey] = 0
        return 0
    end

    local bias = tonumber(st[biasKey]) or 0
    local target = tonumber(st[targetKey])
    if target == nil or math.abs(target - bias) < math.max(1, range * 0.12) then
        target = (CPU.nextCpuRandom(st, randomKey) * 2 - 1) * range
        st[targetKey] = target
    end

    bias = bias + ((target - bias) * C.CPU_AIM_BIAS_BLEND)
    st[biasKey] = bias
    return bias
end

function CPU.calculateCpuTargetY(st, side, ballX, ballY, ballVX, ballVY)
    local cfg = Settings.settings(st)
    local isLeft = side == "left"
    local paddleYKey = isLeft and "leftPaddleY" or "rightPaddleY"
    local targetYKey = isLeft and "leftCpuTargetY" or "rightCpuTargetY"
    local currentBallX = tonumber(ballX) or st.ballX or 0
    local currentBallY = tonumber(ballY) or st.ballY or 0
    local currentBallVX = tonumber(ballVX) or st.ballVX or 0
    local currentBallVY = tonumber(ballVY) or st.ballVY or 0
    local targetCenter = C.VFIELD_H / 2
    local ballCenter = currentBallY + (C.VBALL_SIZE / 2)
    local ballApproaching = CPU.isBallApproaching(side, currentBallVX)

    if ballApproaching then
        local predicted = ballCenter
        if math.abs(currentBallVX) > 0.001 then
            local paddlePlane = isLeft and (C.PADDLE_INSET + C.VPADDLE_W) or (C.VFIELD_W - C.PADDLE_INSET - C.VPADDLE_W - C.VBALL_SIZE)
            local timeToReach = (paddlePlane - currentBallX) / currentBallVX
            if timeToReach > 0 then
                predicted = ballCenter + (currentBallVY * timeToReach)
            end
        end

        while predicted < 0 or predicted > C.VFIELD_H do
            if predicted < 0 then
                predicted = -predicted
            elseif predicted > C.VFIELD_H then
                predicted = (2 * C.VFIELD_H) - predicted
            end
        end

        targetCenter = predicted + CPU.updateAimBias(st, side, tonumber(cfg.cpuAimError) or C.CPU_AIM_ERROR)
    else
        local currentTargetCenter = (tonumber(st[targetYKey]) or tonumber(st[paddleYKey]) or 0) + (C.VPADDLE_H / 2)
        local restCenter = (C.VFIELD_H / 2) + CPU.updateRestBias(st, side)
        targetCenter = currentTargetCenter + ((restCenter - currentTargetCenter) * C.CPU_REST_RETURN_BLEND)
    end

    return Util.clamp(math.floor(targetCenter - (C.VPADDLE_H / 2) + 0.5), 0, C.VFIELD_H - C.VPADDLE_H)
end

function CPU.updateCpuTargets(st, ballX, ballY, ballVX, ballVY)
    local leftCpuEnabled = not Core.sideUsesPlaybackMaster(st, "left")
    local rightCpuEnabled = not Core.sideUsesPlaybackMaster(st, "right")
    if not leftCpuEnabled and not rightCpuEnabled then
        return
    end

    local leftApproaching = CPU.isBallApproaching("left", ballVX)
    local rightApproaching = CPU.isBallApproaching("right", ballVX)
    local leftChanged = leftCpuEnabled and st.leftCpuLastApproaching ~= nil and st.leftCpuLastApproaching ~= leftApproaching
    local rightChanged = rightCpuEnabled and st.rightCpuLastApproaching ~= nil and st.rightCpuLastApproaching ~= rightApproaching

    st.leftCpuLastApproaching = leftCpuEnabled and leftApproaching or st.leftCpuLastApproaching
    st.rightCpuLastApproaching = rightCpuEnabled and rightApproaching or st.rightCpuLastApproaching

    if leftChanged or rightChanged then
        st.cpuDecisionTimer = 0
    end

    st.cpuDecisionTimer = (tonumber(st.cpuDecisionTimer) or 0) - (tonumber(st.speed) or C.DEFAULT_TICK_SECONDS)
    if st.cpuDecisionTimer > 0 then
        return
    end

    if leftCpuEnabled then
        st.leftCpuTargetY = CPU.calculateCpuTargetY(st, "left", ballX, ballY, ballVX, ballVY)
    end
    if rightCpuEnabled then
        st.rightCpuTargetY = CPU.calculateCpuTargetY(st, "right", ballX, ballY, ballVX, ballVY)
    end

    st.cpuDecisionTimer = C.CPU_THINK_TIME_MIN + (CPU.nextCpuRandom(st, "cpuTimerRandomState") * (C.CPU_THINK_TIME_MAX - C.CPU_THINK_TIME_MIN))
end

function CPU.updateCpuPaddle(st, side, ballVX)
    local cfg = Settings.settings(st)
    local isLeft = side == "left"
    local paddleYKey = isLeft and "leftPaddleY" or "rightPaddleY"
    local paddleVKey = isLeft and "leftPaddleV" or "rightPaddleV"
    local motionVKey = isLeft and "leftCpuMotionV" or "rightCpuMotionV"
    local targetYKey = isLeft and "leftCpuTargetY" or "rightCpuTargetY"
    local oldY = st[paddleYKey]
    local currentBallVX = tonumber(ballVX) or st.ballVX or 0
    local delta = (st[targetYKey] or st[paddleYKey]) - st[paddleYKey]
    local deadzone = C.CPU_DEADZONE
    local distance = math.abs(delta)
    local cpuVelocity = tonumber(st[motionVKey]) or 0
    local baseSpeed = tonumber(cfg.cpuBaseSpeed) or C.CPU_BASE_SPEED
    local minStep = C.CPU_MIN_STEP
    local maxSpeed = baseSpeed + math.min(math.abs(currentBallVX) * 0.15, C.CPU_MAX_SPEED - baseSpeed)
    local accelFactor = tonumber(cfg.cpuAccelFactor) or C.CPU_ACCEL_FACTOR
    local brakeFactor = C.CPU_BRAKE_FACTOR
    local turnBoost = tonumber(cfg.cpuTurnBoost) or C.CPU_TURN_BOOST
    local accel = math.max(minStep * 0.6, maxSpeed * accelFactor)
    local brake = math.max(minStep * 0.8, baseSpeed * brakeFactor)

    if distance > deadzone then
        local distanceFactor = Util.clamp((distance - deadzone) / (C.VPADDLE_H * 0.75), 0.05, 1)
        local desiredVelocity = Util.sign(delta) * math.min(distance, math.max(minStep, maxSpeed * distanceFactor))
        local accelStep = accel
        if Util.sign(cpuVelocity) ~= 0 and Util.sign(desiredVelocity) ~= Util.sign(cpuVelocity) then
            accelStep = accelStep * turnBoost
        end
        if cpuVelocity < desiredVelocity then
            cpuVelocity = math.min(desiredVelocity, cpuVelocity + accelStep)
        else
            cpuVelocity = math.max(desiredVelocity, cpuVelocity - accelStep)
        end
    elseif math.abs(cpuVelocity) <= brake then
        cpuVelocity = 0
    else
        cpuVelocity = cpuVelocity - (Util.sign(cpuVelocity) * brake)
    end

    st[motionVKey] = cpuVelocity
    st[paddleYKey] = Util.clamp(st[paddleYKey] + cpuVelocity, 0, C.VFIELD_H - C.VPADDLE_H)
    if st[paddleYKey] == 0 or st[paddleYKey] == (C.VFIELD_H - C.VPADDLE_H) then
        st[motionVKey] = 0
    end
    st[paddleVKey] = st[paddleYKey] - oldY
end

function CPU.applyPlayerMove(st, ballVX)
    if not Core.sideUsesPlaybackMaster(st, "left") then
        CPU.updateCpuPaddle(st, "left", ballVX)
        return
    end
    if Core.applyMasterToPaddle(st, "leftPaddleY", "leftPaddleV", st.player1MasterObj) then
        return
    end
    st.leftPaddleV = 0
end

function CPU.updateCpu(st, ballVX)
    if Core.sideUsesPlaybackMaster(st, "right") then
        Core.applyMasterToPaddle(st, "rightPaddleY", "rightPaddleV", st.player2MasterObj)
        return
    end
    CPU.updateCpuPaddle(st, "right", ballVX)
end

return function()
    return CPU
end
