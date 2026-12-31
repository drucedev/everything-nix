-- Thor's monitors for Hyprland. `hyprctl monitors all` lists output names.
hl.monitor({
    output   = "DP-5",
    mode     = "2560x1440@239.998",
    position = "0x0",
    scale    = 1,
})

hl.monitor({
    output    = "HDMI-A-5",
    mode      = "3840x2160@60",
    position  = "auto-right",
    scale     = 1.5,
    transform = 1,
})

-- The roles Niri names as workspaces. Hyprland numbers workspaces across all
-- monitors, so each role is a fixed number.
hl.workspace_rule({ workspace = "1", monitor = "DP-5",     default_name = "terminal", persistent = true, default = true })
hl.workspace_rule({ workspace = "2", monitor = "DP-5",     default_name = "code",     persistent = true })
hl.workspace_rule({ workspace = "3", monitor = "DP-5",     default_name = "apps",     persistent = true })
hl.workspace_rule({ workspace = "4", monitor = "HDMI-A-5", default_name = "discord",  persistent = true, default = true })
hl.workspace_rule({ workspace = "5", monitor = "HDMI-A-5", default_name = "browser",  persistent = true })
