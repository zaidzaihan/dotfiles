-- ==================== KEYBINDINGS ====================
-- Every bind has a description ("Category|What it does|optional key label").
-- The cheat sheet (Super + Space) is generated live from these, so keep them
-- described and it stays up to date by itself.

local terminal = "kitty"
local menu     = "pkill -x wofi || wofi --show drun"
local files    = "thunar"
local eww      = "~/.config/eww/scripts"
local hs       = "~/.config/hypr/scripts"

local function bind(keys, desc, action, opts)
    opts = opts or {}
    opts.description = desc
    hl.bind(keys, action, opts)
end
local function run(keys, desc, cmd, opts) bind(keys, desc, hl.dsp.exec_cmd(cmd), opts) end

-- ---- Apps ----
run("SUPER + Q", "Apps|Terminal", terminal)
run("SUPER + C", "Apps|Claude (show / hide)", hs .. "/claude-scratch.sh")
run("SUPER + R", "Apps|App launcher", menu)
run("SUPER + E", "Apps|File manager", files)
run("SUPER + SHIFT + E", "Apps|Search files", hs .. "/file-search.py")
run("SUPER + D", "Apps|LocalSend (send files to iPhone)", hs .. "/localsend.sh")
run("SUPER + V", "Apps|Clipboard history", hs .. "/clipboard-menu.sh")
run("SUPER + Space", "Apps|Shortcut cheat sheet (this)", eww .. "/popup.sh toggle cheatsheet")

-- ---- Tasks & music ----
run("SUPER + T", "Tasks & music|Quick-add a task", eww .. "/todo.sh add")
run("SUPER + SHIFT + T", "Tasks & music|Show all tasks", eww .. "/popup.sh toggle todo-popup")
run("SUPER + N", "Tasks & music|Music widget: big / compact", eww .. "/music-toggle.sh")
run("XF86AudioPlay", "Tasks & music|Play / pause|Play key", "playerctl play-pause", { locked = true })
run("XF86AudioPause", "Tasks & music|Play / pause|Play key", "playerctl play-pause", { locked = true })
run("XF86AudioNext", "Tasks & music|Next / previous track|Next / Prev keys", "playerctl next", { locked = true })
run("XF86AudioPrev", "Tasks & music|Next / previous track|Next / Prev keys", "playerctl previous", { locked = true })

-- ---- Look ----
run("SUPER + W", "Look|Wallpaper picker", "pkill -x waypaper || ~/.config/waypaper/bin/waypaper")
run("SUPER + A", "Look|Random wallpaper from the internet", hs .. "/random-wall.sh")
run("SUPER + SHIFT + A", "Look|Browse / search wallpapers online", hs .. "/wall-browse.py")
run("SUPER + CTRL + A", "Look|Keep this fetched wallpaper", hs .. "/random-wall-save.sh")
run("SUPER + CTRL + W", "Look|Restart the top bar", "~/.config/waybar/reload.sh")

-- ---- Windows ----
bind("SUPER + SHIFT + Q", "Windows|Close window", hl.dsp.window.close())
bind("SUPER + F", "Windows|Float / tile window", hl.dsp.window.float({ action = "toggle" }))
bind("SUPER + SHIFT + F", "Windows|Fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind("SUPER + CTRL + F", "Windows|Fake fullscreen (keeps bar)", hl.dsp.window.fullscreen_state({ internal = -1, client = 2, action = "toggle" }))
bind("SUPER + backslash", "Windows|Flip split direction", hl.dsp.layout("togglesplit"))
bind("SUPER + P", "Windows|Pseudo-tile", hl.dsp.window.pseudo())

-- vim keys and arrows do the same thing
for _, d in ipairs({
    { "H", "left", "left", -60, 0 }, { "L", "right", "right", 60, 0 },
    { "K", "up", "up", 0, -60 },     { "J", "down", "down", 0, 60 },
}) do
    for i = 1, 2 do
        local key = d[i]
        bind("SUPER + " .. key, "Windows|Move focus|Super + H J K L / arrows", hl.dsp.focus({ direction = d[3] }))
        bind("SUPER + SHIFT + " .. key, "Windows|Swap window|Super + Shift + H J K L / arrows", hl.dsp.window.swap({ direction = d[3] }))
        bind("SUPER + CTRL + " .. key, "Windows|Resize window|Super + Ctrl + H J K L / arrows",
            hl.dsp.window.resize({ x = d[4], y = d[5], relative = true }))
    end
end
bind("SUPER + mouse:272", "Windows|Drag to move|Super + left-drag", hl.dsp.window.drag(), { mouse = true })
bind("SUPER + mouse:273", "Windows|Drag to resize|Super + right-drag", hl.dsp.window.resize(), { mouse = true })

-- ---- Workspaces ----
for i = 1, 10 do
    local key = i % 10 -- workspace 10 is on key 0
    bind("SUPER + " .. key, "Workspaces|Go to workspace|Super + 1 … 0", hl.dsp.focus({ workspace = i }))
    bind("SUPER + SHIFT + " .. key, "Workspaces|Send window to workspace|Super + Shift + 1 … 0", hl.dsp.window.move({ workspace = i }))
end
bind("SUPER + S", "Workspaces|Scratchpad (hidden workspace)", hl.dsp.workspace.toggle_special("magic"))
bind("SUPER + SHIFT + S", "Workspaces|Send window to scratchpad", hl.dsp.window.move({ workspace = "special:magic" }))
bind("SUPER + mouse_down", "Workspaces|Next / previous workspace|Super + scroll", hl.dsp.focus({ workspace = "e+1" }))
bind("SUPER + mouse_up", "Workspaces|Next / previous workspace|Super + scroll", hl.dsp.focus({ workspace = "e-1" }))

-- ---- System ----
run("Print", "System|Screenshot (saved + copied)|PrtSc",
    "mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/screenshot-$(date +%Y-%m-%d_%H-%M-%S).png && grim - | wl-copy")
run("SUPER + Print", "System|Screenshot an area (copied)|Super + PrtSc", [[g=$(slurp) && grim -g "$g" - | wl-copy]])
run("SUPER + Escape", "System|Lock screen", hs .. "/lock.sh")
bind("SUPER + SHIFT + M", "System|Log out of Hyprland", hl.dsp.exit())
local held = function() return { locked = true, repeating = true } end
run("XF86AudioRaiseVolume", "System|Volume up / down|Volume keys", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", held())
run("XF86AudioLowerVolume", "System|Volume up / down|Volume keys", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", held())
run("XF86AudioMute", "System|Mute|Mute key", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", held())
run("XF86AudioMicMute", "System|Mute microphone|Mic key", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", held())
run("XF86MonBrightnessUp", "System|Brightness up / down|Brightness keys", "brightnessctl -e4 -n2 set 5%+", held())
run("XF86MonBrightnessDown", "System|Brightness up / down|Brightness keys", "brightnessctl -e4 -n2 set 5%-", held())

-- ---- While a popup (tasks / cheat sheet) is open: Esc closes it ----
hl.define_submap("popup", function()
    hl.bind("Escape", hl.dsp.exec_cmd(eww .. "/popup.sh close"))
    hl.bind("SUPER + Space", hl.dsp.exec_cmd(eww .. "/popup.sh toggle cheatsheet"))
    hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(eww .. "/popup.sh toggle todo-popup"))
    hl.bind("SUPER + T", hl.dsp.exec_cmd(eww .. "/todo.sh add"))
end)

-- ---- While the power menu is open ----
hl.define_submap("power", function()
    for key, cmd in pairs({ Up = "up", K = "up", Down = "down", J = "down", Tab = "down",
                            Return = "run", Space = "run", Escape = "close" }) do
        hl.bind(key, hl.dsp.exec_cmd(eww .. "/power.sh " .. cmd))
    end
end)
