-- Hyprland config (Lua, needed since Hyprland 0.57). Ported from hyprland.conf on 2026-12-26.
-- Shortcuts live in keybinds.lua (Super + Space shows them).
-- Wiki: https://wiki.hypr.land/configuring/

-- ---------- pywal colours (read from the same file hyprlock uses) ----------
local wal = { wal_c1 = "rgb(716754)", wal_c4 = "rgb(AA8953)", wal_c8 = "rgba(7b7c82aa)" }
local f = io.open(os.getenv("HOME") .. "/.cache/wal/colors-hyprland.conf")
if f then
    for line in f:lines() do
        local k, v = line:match("^%$([%w_]+)%s*=%s*(%S+)")
        if k then wal[k] = v end
    end
    f:close()
end

-- ---------- monitors ----------
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "1920x0", scale = 1 })

-- ---------- autostart ----------
hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("mako")
    hl.exec_cmd("waybar")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("thunar --daemon") -- stays loaded so Super+E opens instantly
    -- clipboard history: cleared at every login, then recorded for this session only
    hl.exec_cmd("cliphist wipe")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("eww daemon && eww open-many clock greet music stats todo visualizer lyrics")
end)

-- ---------- environment ----------
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- ---------- permissions (changes need a Hyprland restart) ----------
hl.config({ ecosystem = { enforce_permissions = true } })
hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")

-- ---------- look and feel ----------
hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 12,
        border_size = 2,
        col = {
            active_border = { colors = { wal.wal_c1, wal.wal_c4 }, angle = 45 },
            inactive_border = wal.wal_c8,
        },
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 14,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 0.92,
        shadow = { enabled = true, range = 20, render_power = 3, color = "rgba(00000066)" },
        blur = {
            enabled = true, size = 5, passes = 2, new_optimizations = true,
            noise = 0.02, vibrancy = 0.2, popups = true,
        },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    master = { new_status = "master" },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = { natural_scroll = true },
    },
})

-- ---------- animations ----------
local function curve(name, x1, y1, x2, y2)
    hl.curve(name, { type = "bezier", points = { { x1, y1 }, { x2, y2 } } })
end
curve("easeOutQuint", 0.23, 1, 0.32, 1)
curve("easeInOutCubic", 0.65, 0.05, 0.36, 1)
curve("linear", 0, 0, 1, 1)
curve("almostLinear", 0.5, 0.5, 0.75, 1.0)
curve("quick", 0.15, 0, 0.1, 1)
curve("overshot", 0.05, 0.9, 0.1, 1.05)

local function anim(leaf, speed, bezier, style)
    hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = bezier, style = style })
end
anim("global", 10, "default")
anim("border", 5.39, "easeOutQuint")
anim("windows", 4.79, "easeOutQuint")
anim("windowsIn", 4.5, "overshot", "popin 80%")
anim("windowsOut", 1.49, "linear", "popin 87%")
anim("fadeIn", 1.73, "almostLinear")
anim("fadeOut", 1.46, "almostLinear")
anim("fade", 3.03, "quick")
anim("layers", 3.81, "easeOutQuint")
anim("layersIn", 3, "easeOutQuint", "fade")
anim("layersOut", 2.5, "easeOutQuint", "fade")
anim("fadeLayersIn", 1.79, "almostLinear")
anim("fadeLayersOut", 1.39, "almostLinear")
anim("workspaces", 4, "easeOutQuint", "slidefade 15%")
anim("specialWorkspace", 4, "easeOutQuint", "slidefadevert 20%")

-- ---------- input extras ----------
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })
-- DualShock 4 touchpad must not move the cursor
hl.device({ name = "wireless-controller-touchpad", enabled = false })

-- ---------- shortcuts ----------
require("keybinds")

-- ---------- window rules ----------
-- Apps may not maximise themselves (Kitty asks to on start); Super + Shift + F still works
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
    match = { workspace = "special:magic" },
    border_color = { colors = { "rgba(FDB0C0AA)", "rgb(804040)" }, angle = 0 },
})
-- Waypaper (wallpaper picker) and LocalSend: centred floating windows
hl.window_rule({ match = { class = "waypaper" }, float = true, center = true, size = "1100 720" })
hl.window_rule({ match = { class = "org.gnome.Loupe" }, float = true, center = true, size = "1300 820" })
hl.window_rule({ match = { class = "claude-scratch" }, workspace = "special:claude" })
-- Chrome: slightly see-through with blur (active / inactive / fullscreen)
hl.window_rule({ match = { class = "google-chrome" }, opacity = "0.88 override 0.82 override 1.0 override" })
hl.window_rule({ match = { class = "(?i).*localsend.*" }, float = true, center = true, size = "900 640" })

-- ---------- glass effect for bar, launchers, notifications, popups ----------
for _, ns in ipairs({ "waybar", "notifications" }) do
    hl.layer_rule({ match = { namespace = ns }, blur = true, ignore_alpha = 0.3 })
end
for _, ns in ipairs({ "wofi", "rofi", "eww-popup" }) do
    hl.layer_rule({ match = { namespace = ns }, blur = true, ignore_alpha = 0.3, dim_around = true, animation = "popin 92%" })
end
-- Power menu (Persona-style): no blur, quick fade
hl.layer_rule({ match = { namespace = "eww-power" }, animation = "fade" })
-- Unlock shutter (eww animates the slide itself; no layer animation)
hl.layer_rule({ match = { namespace = "eww-curtain" }, no_anim = true })
