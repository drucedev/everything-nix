-- Hyprland session for Thor (ADR 21). Anything not set here is a Hyprland default.
-- Requires Hyprland 0.57 or later: older releases do not read Lua.

-- Monitors and the workspaces bound to them come from the machine.
require("display")

---------------------
---- ENVIRONMENT ----
---------------------

hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")

-------------------
---- AUTOSTART ----
-------------------

-- Desktop services are managed by NixOS; Hyprland starts the bar and wallpaper.
hl.on("hyprland.start", function()
    hl.exec_cmd("qs --no-duplicate -c bilskirnir")
    hl.exec_cmd('"${XDG_BIN_HOME:-$HOME/.local/bin}/awww-start"')
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        border_size = 2,

        col = {
            active_border   = "rgb(cba6f7)",
            inactive_border = "rgb(585b70)",
        },

        -- Master switch; the `immediate` rules below decide which windows tear.
        allow_tearing = true,
    },

    decoration = {
        shadow = { enabled = false },
        blur   = { enabled = false },
    },

    dwindle = {
        -- Without this, a split flipped with Alt+J does not stay flipped.
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        -- Tearing and VRR do not combine above the refresh rate; games run uncapped.
        vrr                     = 0,
        -- Off by default, which would leave no way back from Alt+Shift+P.
        key_press_enables_dpms  = true,
        mouse_move_enables_dpms = true,
    },

    binds = {
        workspace_back_and_forth = true,
    },
})

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        repeat_delay   = 250,
        repeat_rate    = 35,
        natural_scroll = true,
        sensitivity    = -0.5,
    },
})

---------------------
---- KEYBINDINGS ----
---------------------

local mod  = "ALT"
local qs   = "qs -c bilskirnir ipc call popup toggle "
local shot = "area=$(slurp) && grim -g \"$area\" - | wl-copy"

-- Applications
hl.bind(mod .. " + Return", hl.dsp.exec_cmd("ghostty"))
hl.bind(mod .. " + space",  hl.dsp.exec_cmd(qs .. "launcher"))
hl.bind(mod .. " + B",      hl.dsp.exec_cmd("brave"))
hl.bind(mod .. " + E",      hl.dsp.exec_cmd("nautilus"))

-- Session
hl.bind("SUPER + ALT + L",     hl.dsp.exec_cmd("swaylock -f"))
hl.bind("SUPER + ALT + space", hl.dsp.exec_cmd(qs .. "power"))
hl.bind("SUPER + ALT + W",     hl.dsp.exec_cmd(qs .. "wallpaper"))

-- Audio
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),      { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })

-- Windows
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. dir,                hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. " + CTRL + " .. dir,         hl.dsp.window.move({ direction = dir }))
    hl.bind(mod .. " + SHIFT + " .. dir,        hl.dsp.focus({ monitor = dir:sub(1, 1) }))
    hl.bind(mod .. " + SHIFT + CTRL + " .. dir, hl.dsp.window.move({ monitor = dir:sub(1, 1) }))
end

hl.bind(mod .. " + minus",         hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + equal",         hl.dsp.window.resize({ x = 100, y = 0, relative = true }),  { repeating = true })
hl.bind(mod .. " + SHIFT + minus", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + equal", hl.dsp.window.resize({ x = 0, y = 100, relative = true }),  { repeating = true })

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + Tab",        hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "m-1" }))

hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- Screenshots go to the clipboard, as in Niri.
hl.bind("CTRL + SHIFT + 1", hl.dsp.exec_cmd(shot))
hl.bind("CTRL + SHIFT + 2", hl.dsp.exec_cmd("grim -o \"$(hyprctl -j activeworkspace | jq -r .monitor)\" - | wl-copy"))
hl.bind("CTRL + SHIFT + 3", hl.dsp.exec_cmd("area=$(hyprctl -j activewindow | jq -er 'select(.at) | \"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])\"') && grim -g \"$area\" - | wl-copy"))

-- Exit and power
hl.bind("CTRL + ALT + Delete", hl.dsp.exit())
hl.bind(mod .. " + SHIFT + P", function()
    hl.timer(function()
        hl.dispatch(hl.dsp.dpms({ action = "disable" }))
    end, { timeout = 500, type = "oneshot" })
end)

----------------------
---- WINDOW RULES ----
----------------------

-- From Hyprland's example config.
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Classes are anchored so Brave's X app is not treated as Brave.
hl.window_rule({
    name  = "discord",
    match = { class = "^discord$" },
    workspace = "4",
})

hl.window_rule({
    name  = "terminal",
    match = { class = [[^com\.mitchellh\.ghostty$]] },
    workspace = "1",
})

hl.window_rule({
    name  = "code",
    match = { class = [[^(com\.t3tools\.T3Code|t3code|dev\.zed\.Zed|brave-grok\.com__-Default|grok-bot)$]] },
    workspace = "2",
})

hl.window_rule({
    name  = "browser",
    match = { class = "^brave-browser$" },
    workspace = "5",
})

hl.window_rule({
    name  = "mail",
    match = { class = [[^brave-mail\.proton\.me__-Default$]] },
    workspace = "5",
})

hl.window_rule({
    name  = "apps",
    match = { class = [[^(brave-x\.com__-Default|com\.cliamp\.Cliamp|steam)$]] },
    workspace = "3",
})

-- Counter-Strike 2 tears when fullscreen and alone on its monitor. If it does
-- not, `hyprctl monitors` names the reason in tearingBlockedBy.
hl.window_rule({
    name  = "cs2-tearing",
    match = { class = "^cs2$" },
    immediate = true,
})

-- Without a rule, any window that asks for async presentation may tear.
hl.window_rule({
    name  = "no-tearing-elsewhere",
    match = { class = "negative:^cs2$" },
    immediate = false,
})
