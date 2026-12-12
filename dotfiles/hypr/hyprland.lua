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
pcall(dofile, home .. "/.config/hypr/monitors.lua")
pcall(dofile, home .. "/.config/hypr/workspaces.lua")

-----------------------------------------------------------
---- SYNCHRONIZED MULTI-MONITOR VIRTUAL DESKTOPS (1..9) ----
-----------------------------------------------------------
-- Deterministic mapping: enabled non-mirror monitors sorted by id (0, 1, 2...)
-- Monitor index m -> Desktop d (1..9) uses workspace (m * 10 + d):
--   Monitor 0 (e.g. DP-3):     workspaces 1..9
--   Monitor 1 (e.g. HDMI-A-1): workspaces 11..19
omi_desktop = {}

function omi_desktop.get_monitors()
    local ok, mons = pcall(hl.get_monitors)
    if not ok or type(mons) ~= "table" then
        return {}
    end
    local active = {}
    for _, m in ipairs(mons) do
        if m and m.name and m.enabled ~= false and not m.is_mirror then
            active[#active + 1] = m
        end
    end
    table.sort(active, function(a, b)
        local aid = tonumber(a.id) or 0
        local bid = tonumber(b.id) or 0
        if aid ~= bid then
            return aid < bid
        end
        return tostring(a.name) < tostring(b.name)
    end)
    return active
end

function omi_desktop.sync_rules()
    local mons = omi_desktop.get_monitors()
    for idx, mon in ipairs(mons) do
        local base = (idx - 1) * 10
        for d = 1, 9 do
            pcall(hl.workspace_rule, {
                workspace = tostring(base + d),
                monitor   = mon.name,
                default   = (d == 1),
            })
        end
    end
end

function omi_desktop.current()
    local ok, aw = pcall(hl.get_active_workspace)
    local ws_id = (ok and aw and tonumber(aw.id)) or 1
    if ws_id < 1 then
        return 1
    end
    return ((ws_id - 1) % 10) + 1
end

function omi_desktop.switch(desktop)
    local d = math.floor(tonumber(desktop) or 1)
    if d < 1 then d = 1 end
    if d > 9 then d = 9 end

    local mons = omi_desktop.get_monitors()
    if #mons == 0 then
        hl.dispatch(hl.dsp.focus({ workspace = d }))
        return
    end

    local ok_am, orig_mon = pcall(hl.get_active_monitor)
    local orig_name = (ok_am and orig_mon and orig_mon.name) or nil

    -- Ensure target workspaces belong to their assigned monitors (prevents cross-monitor swaps)
    for idx, mon in ipairs(mons) do
        local target_ws = (idx - 1) * 10 + d
        local ok_ws, existing = pcall(hl.get_workspace, target_ws)
        if ok_ws and existing and existing.monitor and existing.monitor.name ~= mon.name then
            hl.dispatch(hl.dsp.workspace.move({ workspace = target_ws, monitor = mon.name }))
        end
    end

    -- Switch every monitor to its synchronized Desktop d workspace
    for idx, mon in ipairs(mons) do
        local target_ws = (idx - 1) * 10 + d
        hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
        hl.dispatch(hl.dsp.focus({ workspace = target_ws }))
    end

    -- Restore focus to whichever monitor was originally focused
    if orig_name then
        hl.dispatch(hl.dsp.focus({ monitor = orig_name }))
    end
end

function omi_desktop.step(delta, max_desktops)
    local step = tonumber(delta) or 1
    local cur = omi_desktop.current()
    local max_d = tonumber(max_desktops) or 4
    local target
    if cur <= max_d then
        target = ((cur - 1 + step) % max_d) + 1
    else
        target = math.max(1, math.min(9, cur + step))
    end
    omi_desktop.switch(target)
end

function omi_desktop.move(desktop)
    local d = math.floor(tonumber(desktop) or 1)
    if d < 1 then d = 1 end
    if d > 9 then d = 9 end

    local mons = omi_desktop.get_monitors()
    if #mons == 0 then
        hl.dispatch(hl.dsp.window.move({ workspace = d }))
        return
    end

    local ok_win, win = pcall(hl.get_active_window)
    local ok_am, am = pcall(hl.get_active_monitor)
    local mon_name = (ok_win and win and win.monitor and win.monitor.name)
        or (ok_am and am and am.name)
        or mons[1].name

    local mon_idx = 0
    for idx, mon in ipairs(mons) do
        if mon.name == mon_name then
            mon_idx = idx - 1
            break
        end
    end

    local target_ws = mon_idx * 10 + d
    if ok_win and win then
        hl.dispatch(hl.dsp.window.move({ workspace = target_ws, silent = true }))
    end
    omi_desktop.switch(d)
end

omi_desktop.sync_rules()
hl.on("monitor.added", function() omi_desktop.sync_rules() end)
hl.on("monitor.removed", function() omi_desktop.sync_rules() end)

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
    omi_desktop.sync_rules()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("sh -c 'if [ -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ]; then /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1; else systemctl --user start hyprpolkitagent || /usr/lib/hyprpolkitagent; fi'")
    hl.exec_cmd("swaync")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("sh -c 'bash \"$HOME/.config/hypr/wallpapers/apply-wallpaper.sh\" obsidian-waves'")
    hl.exec_cmd("sh -c 'command -v hyprsunset >/dev/null 2>&1 && (pgrep -x hyprsunset >/dev/null 2>&1 || hyprsunset --identity &)'")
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
hl.bind("SUPER + mouse_down", function() omi_desktop.step(1) end)
hl.bind("SUPER + mouse_up",   function() omi_desktop.step(-1) end)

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

-- 5. Synchronized Multi-Monitor Virtual Desktops (1..9 switch & move window)
for i = 1, 9 do
    hl.bind("SUPER + " .. i, function() omi_desktop.switch(i) end)
    hl.bind("SUPER + SHIFT + " .. i, function() omi_desktop.move(i) end)
end

-- 6. Media, Volume, Brightness & Snipping Tool
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),     { locked = true })
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"),                             { locked = true })
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),                                   { locked = true })
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),                               { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(scripts .. "/brightness.sh up 5"),                   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(scripts .. "/brightness.sh down 5"),                 { locked = true, repeating = true })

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
