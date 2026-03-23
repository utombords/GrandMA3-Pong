_G.Pong = _G.Pong or {}
local Pong = _G.Pong

Pong.ui = Pong.ui or {}

local UI = Pong.ui
local C = Pong.const
local Util = Pong.util
local Core = Pong.core
local Settings = Pong.settings

function UI.updateFieldMetrics(st)
    local rootW = tonumber(st.window and st.window.W) or 980
    local rootH = tonumber(st.window and st.window.H) or 700
    local holderW = tonumber(st.fieldHolder and st.fieldHolder.W) or math.max(320, rootW)
    local holderH = tonumber(st.fieldHolder and st.fieldHolder.H) or math.max(180, rootH - 60 - 54)
    local inset = C.FIELD_OUTER_MARGIN + C.FIELD_SAFE_INSET
    local fieldW = math.max(320, holderW - (inset * 2) - C.FIELD_SAFE_RIGHT_EXTRA)
    local fieldH = math.max(180, holderH - (inset * 2))
    st.fieldW = fieldW
    st.fieldH = fieldH
    st.fieldX = inset
    st.fieldY = inset
    st.scaleX = fieldW / C.VFIELD_W
    st.scaleY = fieldH / C.VFIELD_H
end

function UI.scaleX(st, value)
    return math.floor((tonumber(value) or 0) * (st.scaleX or 1) + 0.5)
end

function UI.scaleY(st, value)
    return math.floor((tonumber(value) or 0) * (st.scaleY or 1) + 0.5)
end

function UI.updateTexts(st)
    local cfg = Settings.settings(st)
    if st.titleButton then
        st.titleButton.Text = Core.buildScoreLine(st, cfg)
    end
    if st.leftScoreLabel then
        st.leftScoreLabel.Text = tostring(st.leftScore or 0)
    end
    if st.rightScoreLabel then
        st.rightScoreLabel.Text = tostring(st.rightScore or 0)
    end
    if st.statusLabel then
        local modeText = st.gameOver and "GAME OVER" or ((st.roundPauseTimer or 0) > 0 and "POINT" or (st.paused and "PAUSED" or "LIVE"))
        st.statusLabel.Text = (st.statusText or "") .. "   [" .. modeText .. "]"
    end
    if st.pauseButton then
        if st.gameOver then
            st.pauseButton.Text = "Finished"
        else
            st.pauseButton.Text = st.paused and "Resume" or "Pause"
        end
    end
end

function UI.paintScene(st)
    if not st.field then
        return
    end

    UI.updateFieldMetrics(st)

    local paddleW = math.max(12, UI.scaleX(st, C.VPADDLE_W))
    local paddleH = math.max(40, UI.scaleY(st, C.VPADDLE_H))
    local ballSize = math.max(18, math.min(UI.scaleX(st, C.VBALL_SIZE), UI.scaleY(st, C.VBALL_SIZE)))
    local inset = math.max(12, UI.scaleX(st, C.PADDLE_INSET))
    local centerLineW = math.max(6, UI.scaleX(st, C.CENTER_LINE_WIDTH))
    local scorePadX = math.max(12, UI.scaleX(st, 20))
    local scorePadY = math.max(8, UI.scaleY(st, 12))
    local scoreW = math.max(36, UI.scaleX(st, 70))
    local scoreH = math.max(28, UI.scaleY(st, 42))

    Core.setGeometry(st.field, st.fieldX, st.fieldY, st.fieldW, st.fieldH)
    Core.setGeometry(st.centerLine, math.floor((st.fieldW - centerLineW) / 2), 0, centerLineW, st.fieldH)
    Core.setGeometry(st.leftPaddle, inset, UI.scaleY(st, st.leftPaddleY), paddleW, paddleH)
    Core.setGeometry(st.rightPaddle, st.fieldW - inset - paddleW, UI.scaleY(st, st.rightPaddleY), paddleW, paddleH)
    Core.setGeometry(st.ball, UI.scaleX(st, st.ballX), UI.scaleY(st, st.ballY), ballSize, ballSize)
    if st.leftScoreLabel then
        Core.setGeometry(st.leftScoreLabel, scorePadX, scorePadY, scoreW, scoreH)
    end
    if st.rightScoreLabel then
        Core.setGeometry(st.rightScoreLabel, st.fieldW - scorePadX - scoreW, scorePadY, scoreW, scoreH)
    end
    if st.pointFlashLabel then
        Core.setGeometry(st.pointFlashLabel, 0, math.floor((st.fieldH - 80) / 2), st.fieldW, 80)
        st.pointFlashLabel.Text = st.roundPauseText or ""
        st.pointFlashLabel.Visible = Core.pointOverlayVisible(st)
    end
    UI.updateTexts(st)
end

function UI.buildPlayfield(st, parent)
    st.field = Util.createUIObject(parent, "UIObject", {
        Name = C.FIELD_NAME,
        X = 0,
        Y = 0,
        W = C.VFIELD_W,
        H = C.VFIELD_H,
        Texture = "corner15",
        Anchors = "0,0",
        HasHover = "No"
    })
    Util.setBackcolor(st.field, "7.4")

    st.centerLine = Util.createUIObject(st.field, "UIObject", {
        X = math.floor((C.VFIELD_W - C.CENTER_LINE_WIDTH) / 2),
        Y = 0,
        W = C.CENTER_LINE_WIDTH,
        H = C.VFIELD_H,
        Texture = "white",
        Anchors = "0,0",
        HasHover = "No"
    })
    Util.setBackcolor(st.centerLine, "1.1")

    st.leftScoreLabel = Util.createUIObject(st.field, "UIObject", {
        Text = "0",
        Font = "Medium20",
        Texture = "",
        HasHover = "No",
        TextalignmentH = "Left",
        TextalignmentV = "Centre",
        Anchors = "0,0"
    })

    st.rightScoreLabel = Util.createUIObject(st.field, "UIObject", {
        Text = "0",
        Font = "Medium20",
        Texture = "",
        HasHover = "No",
        TextalignmentH = "Right",
        TextalignmentV = "Centre",
        Anchors = "0,0"
    })

    st.leftPaddle = Util.createUIObject(st.field, "Button", {
        Text = "",
        Texture = "corner15",
        Icon = "",
        Anchors = "0,0",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle
    })
    Util.setBackcolor(st.leftPaddle, "8.11")

    st.rightPaddle = Util.createUIObject(st.field, "Button", {
        Text = "",
        Texture = "corner15",
        Icon = "",
        Anchors = "0,0",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle
    })
    Util.setBackcolor(st.rightPaddle, "9.4")

    st.ball = Util.createUIObject(st.field, "Button", {
        Text = "",
        Texture = "",
        Icon = Settings.normalizeBallIcon(Settings.settings(st).ballIcon),
        Anchors = "0,0",
        HasHover = "No",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle
    })
    Util.setBackcolor(st.ball, "Global.Transparent")

    st.pointFlashLabel = Util.createUIObject(st.field, "UIObject", {
        Text = "",
        Font = "Medium20",
        Texture = "",
        HasHover = "No",
        TextalignmentH = "Centre",
        TextalignmentV = "Centre",
        Visible = false,
        Anchors = "0,0"
    })
end

function UI.buildWindow(display, overlay, st)
    local width = math.max(980, math.floor((display.W or 1600) * 0.82))
    local height = math.max(700, math.floor((display.H or 1000) * 0.82))

    local root, rootRows = Util.createUIObject(overlay, "BaseInput", {
        Name = C.WINDOW_NAME,
        W = width,
        H = height,
        Columns = 1,
        Rows = 3,
        AutoClose = "No",
        CloseOnEscape = "Yes"
    })
    rootRows[1].SizePolicy, rootRows[1].Size = "Fixed", 60
    rootRows[2].SizePolicy = "Stretch"
    rootRows[3].SizePolicy, rootRows[3].Size = "Fixed", 54

    Util.createUIObject(root, "ResizeCorner", {
        Anchors = "0,2",
        AlignmentH = "Right",
        AlignmentV = "Bottom"
    })

    local titleBar, _, titleCols = Util.createUIObject(root, "TitleBar", {
        Columns = 2,
        Rows = 1,
        Texture = "corner2",
        Anchors = "0,0,0,0"
    })
    titleCols[1].SizePolicy = "Stretch"
    titleCols[2].SizePolicy, titleCols[2].Size = "Fixed", 50

    st.titleButton = Util.createUIObject(titleBar, "TitleButton", {
        Texture = "corner1",
        Text = "Pong",
        Icon = "object_bitmaps",
        ShowAdditionalInfo = "Yes",
        AdditionalInfo = "Pong",
        TextalignmentH = "Centre",
        Anchors = "0,0"
    })

    Util.createUIObject(titleBar, "CloseButton", {
        Anchors = "1,0",
        Texture = "corner2",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongClose"
    })

    local frame = Util.createUIObject(root, "UIObject", {
        H = "100%",
        W = "100%",
        Texture = "",
        HasHover = "No",
        Anchors = "0,1,0,1"
    })

    st.fieldHolder = Util.createUIObject(frame, "UIObject", {
        Anchors = "0,0,0,0",
        Texture = ""
    })
    UI.buildPlayfield(st, st.fieldHolder)

    local controls, _, controlCols = Util.createUIObject(root, "UILayoutGrid", {
        Columns = 4,
        Rows = 1,
        Margin = "8,6,8,8",
        DefaultMargin = "0",
        Anchors = "0,2,0,2"
    })
    controlCols[1].SizePolicy, controlCols[1].Size = "Fixed", 110
    controlCols[2].SizePolicy, controlCols[2].Size = "Fixed", 130
    controlCols[3].SizePolicy, controlCols[3].Size = "Fixed", 130
    controlCols[4].SizePolicy, controlCols[4].Size = "Stretch", 1

    st.pauseButton = Util.createUIObject(controls, "Button", {
        Text = "Pause",
        Texture = "corner15",
        Anchors = "0,0",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongPause"
    })
    Util.createUIObject(controls, "Button", {
        Text = "Restart",
        Texture = "corner15",
        Anchors = "1,0",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongRestart"
    })
    Util.createUIObject(controls, "Button", {
        Text = "Settings",
        Texture = "corner15",
        Anchors = "2,0",
        Focus = "Never",
        PluginComponent = Pong.ctx.myHandle,
        Clicked = "PongSettings"
    })
    st.statusLabel = Util.createUIObject(controls, "UIObject", {
        Text = st.statusText or "",
        Font = "Regular14",
        Texture = "corner15",
        Margin = "10,0,10,0",
        Anchors = "3,0"
    })

    st.window = root
end

return function()
    return UI
end
