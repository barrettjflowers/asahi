-- Migrated from hyprland.conf (hyprlang) to the Lua config API.
-- Original kept at hyprland.conf.bak
-- Ref: /usr/share/hypr/hyprland.lua, https://wiki.hypr.land/Configuring/Start/

--------------------
---- MONITOR(S) ----
--------------------

hl.monitor({
    output   = "eDP-1",
    mode     = "2560x1664",
    position = "0x0",
    scale    = 2,
})

--------------
---- VARS ----
--------------

local control  = "SUPER" -- was $control
local command  = "CTRL"  -- was $command
local terminal = "kitty -1" -- single instance: all windows share one process
local menu     = "pkill -x rofi || rofi -show drun"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function ()
    hl.exec_cmd("ydotoold")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("waybar")
    hl.exec_cmd("hyprsunset --temperature 4100") -- warm up display
    hl.exec_cmd("env LAN_MOUSE_SPEED=1.0 LAN_MOUSE_SCROLL=5 LAN_MOUSE_INVERT_SCROLL=1 $HOME/.local/bin/lan-mouse --capture-backend layer-shell --emulation-backend dummy daemon") -- keyboard/mouse to the iMac
    hl.exec_cmd("$HOME/.local/bin/neru launch") -- keyboard mouse (built from ~/Dev/neru; config ~/.config/neru/config.toml)

    -- bootstrap startup apps
    hl.exec_cmd("bash ~/.config/colors/colors.sh --vivaldi; exec vivaldi file:///home/barrettjflowers/.config/css/newtab.html", { workspace = "1 silent" }) -- palette into Vivaldi's theme first
    hl.exec_cmd("flatpak run md.obsidian.Obsidian", { workspace = "4 silent" })
    hl.exec_cmd(terminal,                         { workspace = "3" })

    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
end)

------------------------------
---- ENVIRONMENT VARIABLES ----
------------------------------

hl.env("WLR_DRM_NO_MODIFIERS", "1")
hl.env("XCURSOR_SIZE", "18")
hl.env("XCURSOR_THEME", "breeze_cursors")
hl.env("HYPRCURSOR_THEME", "breeze_cursors")
hl.env("HYPRCURSOR_SIZE", "20")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

---------------
---- COLORS ----
---------------

local colors     = dofile(os.getenv("HOME") .. "/.config/colors/hyprland-colors.lua")
local background = colors.background
local text       = colors.text
local accent     = colors.accent
local inactive   = colors.inactive
local urgent     = colors.urgent

---------------------
---- KEYBINDINGS ----
---------------------

-- general
hl.bind(control .. " + W",      hl.dsp.window.close())
hl.bind("SUPER + space",        hl.dsp.exec_cmd(menu))
hl.bind("SUPER + V",            hl.dsp.exec_cmd("~/.config/hypr/scripts/clipboard.sh"))
hl.bind(control .. " + D",      hl.dsp.exec_cmd("~/.scripts/rofi-dict.sh"))
hl.bind("SUPER + S",            hl.dsp.exec_cmd("~/.scripts/rofi-unicode.sh"))

-- Ctrl+N/P act as Down/Up in Vivaldi (address bar, menus); other apps get the key unchanged
local function vivaldi_nav(key, arrow)
    return function()
        local w = hl.get_active_window()
        if w and w.class:match("^vivaldi") then
            hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = arrow }))
        else
            hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL", key = key }))
        end
    end
end
hl.bind("CTRL + N", vivaldi_nav("N", "Down"), { repeating = true })
hl.bind("CTRL + P", vivaldi_nav("P", "Up"),   { repeating = true })

-- script binds
hl.bind("SUPER + SHIFT + S",    hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"))
hl.bind("SUPER + SHIFT + P",    hl.dsp.exec_cmd("~/.config/waybar/scripts/colorpicker.sh"))
hl.bind("SUPER + SHIFT + R",    hl.dsp.exec_cmd("~/.config/hypr/scripts/screenrecord.sh"))
hl.bind("SUPER + SHIFT + C",    hl.dsp.exec_cmd("~/.config/hypr/scripts/camoverlay.sh"))
hl.bind("SUPER + SHIFT + T",    hl.dsp.exec_cmd("~/.config/hypr/scripts/voice-agent.sh"))

-- lock screen
hl.bind(control .. " + L",      hl.dsp.exit())

-- toggle waybar
hl.bind(control .. " + M",      hl.dsp.exec_cmd("pkill waybar || (waybar &)"))

-- window management
hl.bind("ALT + h",              hl.dsp.focus({ direction = "left" }))
hl.bind("ALT + l",              hl.dsp.focus({ direction = "right" }))
hl.bind("ALT + j",              hl.dsp.focus({ direction = "down" }))
hl.bind("ALT + k",              hl.dsp.focus({ direction = "up" }))
hl.bind("ALT + o",              hl.dsp.window.float({ action = "toggle" }))
hl.bind("ALT + i",              hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind("ALT + u",              hl.dsp.layout("togglesplit")) -- flip split: side-by-side <-> stacked (dwindle)

hl.bind("ALT + SHIFT + H",      hl.dsp.window.resize({ x = -60, y = 0, relative = true }))
hl.bind("ALT + SHIFT + L",      hl.dsp.window.resize({ x = 60,  y = 0, relative = true }))
hl.bind("ALT + SHIFT + K",      hl.dsp.window.resize({ x = 0, y = -60, relative = true }))
hl.bind("ALT + SHIFT + J",      hl.dsp.window.resize({ x = 0, y = 60, relative = true }))

hl.bind("ALT + mouse:272",      hl.dsp.window.drag(), { mouse = true })

-- workspace management
for i = 1, 5 do
    hl.bind(control .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("ALT + " .. i,         hl.dsp.window.move({ workspace = i }))
end

-- scratchpad
hl.bind("SUPER + grave",          hl.dsp.workspace.toggle_special("scratchpad"))
hl.bind("ALT + grave",            hl.dsp.window.move({ workspace = "special:scratchpad" }))

-- media keys
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("~/.config/hypr/scripts/volume.sh down"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/.config/hypr/scripts/volume.sh up"))
hl.bind("SHIFT + XF86AudioLowerVolume", hl.dsp.exec_cmd("~/.config/hypr/scripts/volume.sh down mic"))
hl.bind("SHIFT + XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/.config/hypr/scripts/volume.sh up mic"))
--hl.bind("XF86AudioMute",       hl.dsp.exec_cmd("~/.config/hypr/scripts/volume.sh toggle"))
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("~/.config/hypr/scripts/transcribe.sh")) -- whisper
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("~/.config/hypr/scripts/brightness.sh down"))
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("~/.config/hypr/scripts/brightness.sh up"))
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"))
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"))

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- camera overlay window overrides
hl.window_rule({
    name  = "camera-overlay",
    match = { title = "^camera-overlay$" },
    float       = true,
    border_size = 2,
    pin         = true,
    move        = {900, 80},
    opacity     = "1.0 0.8 override override",
})

-- always open windows on correct workspaces
hl.window_rule({ name = "ws-vivaldi-snapshot", match = { class = "^vivaldi-snapshot.*" }, workspace = "1" })
hl.window_rule({ name = "ws-vivaldi-ompi",     match = { class = "^vivaldi-ompi.*" },     workspace = "2", sync_fullscreen = false, no_shortcuts_inhibit = true })
hl.window_rule({ name = "ws-kitty",            match = { class = "kitty" },               workspace = "3" })
hl.window_rule({ name = "ws-obsidian",         match = { class = "obsidian" },            workspace = "4" })

-- Teams (Vivaldi web app): no window buttons. Vivaldi only hides them in its own fullscreen,
-- so press F11 when the window opens; sync_fullscreen = false above keeps the window tiled.
hl.on("window.open", function (w)
    if not (w and w.class:match("^vivaldi%-ompi")) or w.floating then return end
    local target = "address:" .. w.address
    hl.timer(function ()
        hl.dispatch(hl.dsp.focus({ window = target }))
        hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = "F11", window = target }))
    end, { timeout = 1500, type = "oneshot" })
end)

-- scratchpad centred with wide padding (screen is 1280x832 logical)
hl.workspace_rule({ workspace = "special:scratchpad", gaps_out = { top = 110, right = 200, bottom = 110, left = 200 } })

-- scratchpad windows see-through
hl.window_rule({ name = "special-transparent", match = { workspace = "name:special:scratchpad" }, opacity = "0.85 0.85" })

-- layer rules (blur off)
hl.layer_rule({ name = "rofi-blur",    match = { namespace = "rofi" },    blur = false, ignore_alpha = 0 })
hl.layer_rule({ name = "waybar-blur",  match = { namespace = "waybar" },  blur = false, ignore_alpha = 0 })
hl.layer_rule({ name = "swaync-slide", match = { namespace = "swaync-notification-window" }, animation = "slide right" })
hl.animation({ leaf = "layersIn",  enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 3, bezier = "default" })

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        layout           = "dwindle",
        resize_on_border = true,
        gaps_in          = 2,
        gaps_out         = 9,
        border_size      = 2,
        col = {
            active_border   = accent,
            inactive_border = colors.surface2, -- dark (BACKGROUND moved 15%), so the active border stands out
        },
		},

--    scrolling = {
--        direction     = "up", -- scroll vertically instead of horizontally
--        column_width  = 0.9,
--    },

    dwindle = {
        preserve_split = true,
    },

    cursor = {
        no_hardware_cursors = true,
        no_warps            = true,
        inactive_timeout    = 0,
    },

    decoration = {
        shadow = {
            enabled      = false,
            range        = 30,
            render_power = 4,
            color        = "rgba(1a1a1a66)",
        },

        -- transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        rounding         = 10,
        dim_special      = 0.4, -- dims the workspace behind the open scratchpad
        dim_inactive     = true, -- dims unfocused windows so the focused one stands out
        dim_strength     = 0.25,

        blur = {
            enabled           = false,
            size              = 5,
            passes            = 4,
            new_optimizations = false,
            vibrancy          = 0.0,
            ignore_opacity    = true,
            special           = true,
            popups            = false,
        },

        -- screen_shader = "~/.config/hypr/shaders/crt.glsl",
    },

    animations = {
        enabled = true,
    }
})

hl.animation({ leaf = "windows",          enabled = false, speed = 1, bezier = "default" })
hl.animation({ leaf = "border",           enabled = false })
hl.animation({ leaf = "fade",             enabled = false })
hl.animation({ leaf = "workspaces",       enabled = false, speed = 3, bezier = "default" })
hl.animation({ leaf = "specialWorkspace",    enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 3, bezier = "default", style = "slidevert" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 3, bezier = "default", style = "slidevert" })

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_options  = "caps:escape", -- ctrl:swap_lwin_lctl
        follow_mouse = 0,

        touchpad = {
            tap_to_click         = false,
            natural_scroll       = true,
            clickfinger_behavior = true,
            drag_lock            = true,
            scroll_factor        = 0.25,
            disable_while_typing = true,
        },
    },
})

-------------
---- GESTURES ----
-------------

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up",   action = "special", workspace_name = "scratchpad" })
hl.gesture({ fingers = 3, direction = "down", action = "special", workspace_name = "scratchpad" })

-- Ignore maximize requests from apps:
-- local suppressMaximize = hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- Fix some dragging issues with XWayland:
-- hl.window_rule({
--     name  = "fix-xwayland-drags",
--     match = { class = "^$", title = "^$", xwayland = true, floating = true, fullscreen = false, pinned = true },
--     no_focus = true,
-- })
