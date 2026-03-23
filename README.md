# GrandMA3 Pong

Minimal two-paddle Pong for grandMA3 Lua, with CPU players, playback-master control, and command hooks for returns, scores, and match end.

## Screenshot

![GrandMA3 Pong](assets/screenshot.png)

## Files

- `main.lua`: plugin entrypoint, signal wiring, and main loop
- `const.lua`: defaults and gameplay constants
- `util.lua`: shared helpers
- `core.lua`: match flow, physics, scoring, and state setup
- `cpu.lua`: CPU targeting and paddle motion
- `settings.lua`: settings schema, persistence, and settings dialog
- `ui.lua`: window layout and repaint logic
- `Pong.xml`: component manifest

## Controls

- Each side can use either a playback master or the built-in CPU.
- The settings dialog covers match options, CPU tuning, and command hooks.

## Install

Put /Pong folder inside /gma3_library/datapools/plugins.
Store a plugin, edit it and import Pong.xml.

## License
WTFPL — do what you want. See `LICENSE`.