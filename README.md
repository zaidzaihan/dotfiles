# dotfiles

My Hyprland desktop on Arch Linux. Colours follow the wallpaper through pywal.

![Home screen](screenshots/home.png)

| Folder | What it is |
|---|---|
| `hypr/` | Hyprland, hyprlock, hypridle and helper scripts |
| `eww/` | Desktop widgets: clock, stats, tasks, music, timed lyrics, visualizer, power menu |
| `waybar/` | Top bar |

Each folder belongs in `~/.config/`. These are copies, so changes to the live
config have to be copied here before committing.

Hyprland reads `hyprland.lua` and `keybinds.lua`. The older `hyprland.conf` and
`keybinds.conf` are kept for reference only. Super + Space shows all shortcuts.
