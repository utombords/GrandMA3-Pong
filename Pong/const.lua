_G.Pong = _G.Pong or {}
local Pong = _G.Pong

local DEFAULT_CONST = {
    WINDOW_NAME = "PongWindow",
    SETTINGS_WINDOW_NAME = "PongSettingsWindow",
    FIELD_NAME = "PongField",
    SETTINGS_TAB_GENERAL = "general",
    SETTINGS_TAB_CPU = "cpu",
    SETTINGS_TAB_EVENTS = "events",
    DEFAULT_PLAYER1_MASTER = 49,
    DEFAULT_PLAYER2_MASTER = 50,
    DEFAULT_TICK_SECONDS = 0.01,
    FIELD_OUTER_MARGIN = 8,
    FIELD_SAFE_INSET = 14,
    FIELD_SAFE_RIGHT_EXTRA = 18,
    PADDLE_INSET = 24,
    CENTER_LINE_WIDTH = 8,
    POINT_FLASH_SECONDS = 2.0,
    BALL_ICON_DEFAULT = "circle",
    BALL_ICON_OPTIONS = {
        "circle",
        "PhaserBeam",
        "logo_ball",
        "ExecuteKill20",
    },
    VFIELD_W = 900,
    VFIELD_H = 480,
    VPADDLE_W = 18,
    VPADDLE_H = 90,
    VBALL_SIZE = 26,
    BALL_SPEED_START = 2,
    BALL_SPEED_GAIN = 0.2,
    BALL_SPEED_MAX = 22,
    BALL_BOUNCE_VY_MAX = 9,
    BALL_SPIN_FACTOR = 0.35,
    WIN_SCORE_DEFAULT = 10,
    CPU_BASE_SPEED = 5,
    CPU_MAX_SPEED = 9,
    CPU_DEADZONE = 15,
    CPU_MIN_STEP = 0.01,
    CPU_ACCEL_FACTOR = 0.1,
    CPU_BRAKE_FACTOR = 0.22,
    CPU_TURN_BOOST = 1.0,
    CPU_THINK_TIME_MIN = 0.25,
    CPU_THINK_TIME_MAX = 0.85,
    CPU_AIM_ERROR = 70,
    CPU_REST_BIAS_RANGE = 26,
    CPU_REST_BIAS_BLEND = 0.18,
    CPU_REST_RETURN_BLEND = 0.22,
    CPU_AIM_BIAS_BLEND = 0.15,
}

Pong.const = Pong.const or {}
for key, value in pairs(DEFAULT_CONST) do
    Pong.const[key] = value
end

return function()
    return Pong.const
end
