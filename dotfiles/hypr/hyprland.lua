-- ==============================================================================
-- Omi OS — Hyprland Main Configuration (Hyprland 0.57+ Lua)
-- ==============================================================================

local home = os.getenv("HOME") or "/home/vlad"

------------------
---- MONITORS ----
------------------
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("GTK_THEME", "Adwaita:dark")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("sh -c 'if [ -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ]; then /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1; else systemctl --user start hyprpolkitagent || /usr/lib/hyprpolkitagent; fi'")
    hl.exec_cmd("swaync")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("sh -c 'bash \"$HOME/.config/hypr/wallpapers/apply-wallpaper.sh\" obsidian-waves'")
    hl.exec_cmd("sh -c 'command -v hyprswitch >/dev/null 2>&1 && hyprswitch init --show-title --size-factor 5.5 --workspaces-per-row 4 &'")
    hl.exec_cmd("sh -c 'quickshell -p \"$HOME/.config/quickshell/shell.qml\" > /tmp/omi-quickshell.log 2>&1 || notify-send -u critical \"Omi OS Shell Error\" \"Quickshell failed to start. Check /tmp/omi-quickshell.log (Super+Enter for terminal).\"'")
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------
hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 12,
        border_size = 1,

        col = {
            active_border   = "rgba(ffffff2e)",
            inactive_border = "rgba(ffffff14)",
        },

        layout = "dwindle",
        allow_tearing = false,

        resize_on_border = true,
        hover_icon_on_border = true,
        extend_border_grab_area = 18,

        snap = {
            enabled = true,
            window_gap = 12,
            monitor_gap = 14,
            border_overlap = false,
        },
    },

    decoration = {
        rounding = 14,
        active_opacity = 1.0,
        inactive_opacity = 0.96,
        fullscreen_opacity = 1.0,

        shadow = {
            enabled = true,
            range = 28,
            render_power = 3,
            color = "rgba(07080bcc)",
            offset = { 0, 6 },
        },

        blur = {
            enabled = true,
            size = 8,
            passes = 3,
            new_optimizations = true,
            xray = false,
            noise = 0.015,
            contrast = 0.95,
            brightness = 0.90,
            vibrancy = 0.18,
            vibrancy_darkness = 0.2,
            popups = true,
            popups_ignorealpha = 0.25,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
        force_split = 2,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = 0x0F1116,
        focus_on_activate = true,
        animate_manual_resizes = true,
        animate_mouse_windowdragging = true,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    binds = {
        drag_threshold = 10,
        allow_workspace_cycles = true,
    },

    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",

        follow_mouse = 2,
        float_switch_override_focus = 0,
        mouse_refocus = false,

        sensitivity = 0.0,
        accel_profile = "adaptive",

        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            drag_lock = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
            scroll_factor = 0.9,
        },
    },

    cursor = {
        no_warps = true,
        inactive_timeout = 0,
        hide_on_key_press = false,
    },
})

--------------------
---- ANIMATIONS ----
--------------------
hl.curve("omiSpring", { type = "bezier", points = { {0.16, 1.0}, {0.3, 1.0} } })
hl.curve("omiSoft",   { type = "bezier", points = { {0.25, 0.9}, {0.35, 1.0} } })
hl.curve("omiQuick",  { type = "bezier", points = { {0.2,  0.8}, {0.2,  1.0} } })

hl.animation({ leaf = "windows",     enabled = true, speed = 4, bezier = "omiSpring", style = "popin 86%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 3, bezier = "omiQuick",  style = "popin 88%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "omiSpring", style = "slide" })
hl.animation({ leaf = "border",      enabled = true, speed = 5, bezier = "omiSoft" })
hl.animation({ leaf = "fade",        enabled = true, speed = 3, bezier = "omiSoft" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 4, bezier = "omiSpring", style = "slidefade 14%" })
hl.animation({ leaf = "layers",      enabled = true, speed = 3, bezier = "omiSpring", style = "fade" })

------------------
---- GESTURES ----
------------------
hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})

---------------------
---- KEYBINDINGS ----
---------------------
local scripts = home .. "/.config/hypr/scripts"

-- 1. Mouse Window Manipulation
hl.bind("SUPER + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind("SUPER + mouse:273",  hl.dsp.window.resize(), { mouse = true })
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- 2. Windows Muscle-Memory Essentials & Quickshell Overlays
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd("sh -c 'qs ipc call omi toggleLauncher 2>/dev/null || rofi -show drun'"), { release = true })
hl.bind("ALT + Space",     hl.dsp.exec_cmd("sh -c 'qs ipc call omi toggleLauncher 2>/dev/null || rofi -show drun'"))

hl.bind("SUPER + E",        hl.dsp.exec_cmd("dolphin"))
hl.bind("SUPER + Return",   hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + KP_Enter", hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + B",        hl.dsp.exec_cmd("sh -c 'xdg-open https://start.duckduckgo.com || firefox'"))
hl.bind("SUPER + D",        hl.dsp.exec_cmd(scripts .. "/window-minimize.sh show-desktop"))
hl.bind("SUPER + V",        hl.dsp.exec_cmd("qs ipc call omi toggleClipboard"))
hl.bind("SUPER + I",        hl.dsp.exec_cmd("qs ipc call omi toggleControlCenter"))
hl.bind("SUPER + A",        hl.dsp.exec_cmd("qs ipc call omi toggleControlCenter"))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("qs ipc call omi toggleTaskManager"))
hl.bind("SUPER + Escape",        hl.dsp.exec_cmd("qs ipc call omi toggleTaskManager"))
hl.bind("SUPER + L",             hl.dsp.exec_cmd("sh -c 'hyprlock || loginctl lock-session'"))
hl.bind("SUPER + SHIFT + slash", hl.dsp.exec_cmd("qs ipc call omi toggleCheatSheet"))
hl.bind("SUPER + slash",         hl.dsp.exec_cmd("qs ipc call omi toggleCheatSheet"))

-- 3. Familiar Window Control
hl.bind("ALT + F4",          hl.dsp.window.close())
hl.bind("SUPER + Q",         hl.dsp.window.close())
hl.bind("SUPER + M",         hl.dsp.exec_cmd(scripts .. "/window-minimize.sh minimize"))
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd(scripts .. "/window-minimize.sh restore-last"))
hl.bind("SUPER + F",         hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind("SUPER + Space",     hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + SHIFT + Space", hl.dsp.exec_cmd(scripts .. "/desktop-mode.sh toggle"))

hl.bind("ALT + Tab",         hl.dsp.exec_cmd(scripts .. "/window-switcher.sh next"))
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd(scripts .. "/window-switcher.sh prev"))
hl.bind("SUPER + Tab",       hl.dsp.exec_cmd(scripts .. "/window-switcher.sh next"))

-- 4. Arrow-Key Focus & Aero-Style Window Snapping
hl.bind("SUPER + Left",  hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + Right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + Up",    hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + Down",  hl.dsp.focus({ direction = "down" }))

hl.bind("SUPER + SHIFT + Left",  hl.dsp.exec_cmd(scripts .. "/smart-snap.sh left"))
hl.bind("SUPER + SHIFT + Right", hl.dsp.exec_cmd(scripts .. "/smart-snap.sh right"))
hl.bind("SUPER + SHIFT + Up",    hl.dsp.exec_cmd(scripts .. "/smart-snap.sh up"))
hl.bind("SUPER + SHIFT + Down",  hl.dsp.exec_cmd(scripts .. "/smart-snap.sh down"))

-- 5. Workspaces (1..9 switch, 1..4 move window)
for i = 1, 9 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
end
for i = 1, 4 do
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- 6. Media, Volume, Brightness & Snipping Tool
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                             { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                   { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                               { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set +5%"),                            { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"),                            { locked = true, repeating = true })

local screenshot_cmd = "sh -c 'mkdir -p \"$HOME/Pictures/Screenshots\"; grim -g \"$(slurp)\" - | satty --filename - --copy-command wl-copy --output-filename \"$HOME/Pictures/Screenshots/omi-$(date +%Y%m%d-%H%M%S).png\"'"
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(screenshot_cmd))
hl.bind("Print",             hl.dsp.exec_cmd(screenshot_cmd))
hl.bind("SUPER + N",         hl.dsp.exec_cmd("swaync-client -t -sw"))

--------------------------------
---- LAYER & WINDOW RULES   ----
--------------------------------
hl.layer_rule({
    name = "omi-shell-blur",
    match = { namespace = "^omi-.*$" },
    blur = true,
    ignore_alpha = 0.25,
})

hl.layer_rule({
    name = "rofi-blur",
    match = { namespace = "^rofi$" },
    blur = true,
    ignore_alpha = 0.25,
})

hl.window_rule({
    name = "omi-modal-dialogs",
    match = { modal = true },
    float = true,
    center = true,
})

hl.window_rule({
    name = "omi-file-dialogs",
    match = { title = "^(Open File|Save File|Save As|Select Folder|Choose Files|File Upload|Confirm|Preferences|Properties).*$" },
    float = true,
    center = true,
    size = "920 620",
})

hl.window_rule({
    name = "omi-system-utilities",
    match = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol|nm-connection-editor|nm-applet|blueman-manager|nwg-look|qt6ct)$" },
    float = true,
    center = true,
    size = "860 580",
})

hl.window_rule({
    name = "omi-small-utilities",
    match = { class = "^(org\\.gnome\\.Calculator|galculator|qalculate-gtk|file-roller|org\\.gnome\\.FileRoller|engrampa|imv|feh|polkit-gnome-authentication-agent-1|hyprpolkitagent)$" },
    float = true,
    center = true,
    size = "420 560",
})

hl.window_rule({
    name = "omi-dolphin-dialogs",
    match = {
        class = "^(org\\.kde\\.dolphin|dolphin)$",
        title = "^(Copying|Moving|Deleting|File Already Exists|Properties|Rename).*$",
    },
    float = true,
    center = true,
})

hl.window_rule({
    name = "omi-pip",
    match = { title = "^(Picture-in-Picture|Picture in picture)$" },
    float = true,
    pin = true,
    size = "480 270",
})

-- Always re-read GPU profile, persistent mode, and Control Center overrides on every reload
pcall(dofile, home .. "/.config/hypr/gpu.lua")
pcall(dofile, home .. "/.config/hypr/mode.lua")
pcall(dofile, home .. "/.config/hypr/runtime.lua")
