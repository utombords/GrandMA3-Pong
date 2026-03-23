_G.Pong = _G.Pong or {}
local Pong = _G.Pong

Pong.const = Pong.const or {}
Pong.util = Pong.util or {}

local C = Pong.const
local Util = Pong.util

function Util.createUIObject(parent, className, props)
    if not parent or not className then
        return nil
    end
    local element = parent:Append(className)
    if props then
        for key, value in pairs(props) do
            element[key] = value
        end
    end
    return element, element[1], element[2]
end

function Util.setBackcolor(obj, color)
    if not obj or not color then
        return
    end
    obj.BackColor = color
    obj.Backcolor = color
end

function Util.closeWindowObject(obj)
    if not obj then
        return
    end
    pcall(function()
        if obj.Close then
            obj:Close(true)
        end
    end)
end

function Util.closeExistingNamedWindow(overlay, windowName)
    if not overlay or not overlay.FindRecursive then
        return
    end
    local existing = nil
    pcall(function()
        existing = overlay:FindRecursive(windowName, "BaseInput")
    end)
    Util.closeWindowObject(existing)
end

function Util.closeExistingWindow(overlay)
    Util.closeExistingNamedWindow(overlay, C.WINDOW_NAME)
end

function Util.closeExistingSettingsWindow(overlay)
    Util.closeExistingNamedWindow(overlay, C.SETTINGS_WINDOW_NAME)
end

function Util.clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

function Util.sign(value)
    if value < 0 then
        return -1
    end
    if value > 0 then
        return 1
    end
    return 0
end

function Util.normalizeCommandText(value)
    return tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

function Util.isChecked(value)
    return value == true
        or tonumber(value) == 1
        or tostring(value):lower() == "true"
        or tostring(value):lower() == "yes"
end

function Util.readEditContent(edit)
    return tostring(edit and edit.Content or "")
end

return function()
    return Pong.util
end
