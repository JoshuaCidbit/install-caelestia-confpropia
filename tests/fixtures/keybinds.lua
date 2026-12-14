local vars = require("variables")
local fn   = require("hyprland.functions")

local function resize_active(dx, dy)
    return function()
        local size = fn.resize_active_window(dx, dy)
        if size then
            hl.dispatch(hl.dsp.window.resize(size))
        end
    end
end

-- Launcher
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd("qs ipc call launcher toggle"), { release = true })

-- Misc
hl.bind(vars.kbSession, hl.dsp.exec_cmd("qs ipc call session toggle"))
hl.bind(vars.kbShowSidebar, hl.dsp.exec_cmd("qs ipc call controlcentre toggle"))
hl.bind(vars.kbClearNotifs, hl.dsp.exec_cmd("qs ipc call notifs clear"), { locked = true })
hl.bind(vars.kbShowPanels, hl.dsp.exec_cmd("qs ipc call controlcentre toggle"))
hl.bind(vars.kbLock, hl.dsp.exec_cmd("qs ipc call lock lock"))

-- Restore lock
hl.bind(vars.kbRestoreLock, function()
    hl.dispatch(hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/lucid/launch-shell.sh -d"))
    hl.dispatch(hl.dsp.exec_cmd("qs ipc call lock lock"))
end)

-- Brightness
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

-- Media
hl.bind("CTRL + SUPER + Space", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("CTRL + SUPER + Equal", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("CTRL + SUPER + Minus", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), { locked = true })

-- Kill/restart
hl.bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd("qs kill -p " .. os.getenv("HOME") .. "/.config/quickshell"), { release = true })
hl.bind(
    "CTRL + SUPER + ALT + R",
    hl.dsp.exec_cmd("qs kill -p " .. os.getenv("HOME") .. "/.config/quickshell; sleep .1; " .. os.getenv("HOME") .. "/.config/lucid/launch-shell.sh -d"),
    { release = true }
)

hl.bind(vars.kbWallpaperPicker, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/wal/bin/wallpaper_picker.sh"))
hl.bind(vars.kbWallpaperToggle, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/wal/bin/toggle_mpvpaper.sh"))

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(vars.kbGoToWs .. " + " .. key, fn.wsaction("focus", "", i))
    hl.bind(vars.kbMoveWinToWs .. " + " .. key, fn.wsaction("move", "", i))
    hl.bind(vars.kbGoToWsGroup .. " + " .. key, fn.wsaction("focus", "group", i))
    hl.bind(vars.kbMoveWinToWsGroup .. " + " .. key, fn.wsaction("move", "group", i))
end

-- Go to workspace -1/+1
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "-1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "+1" }))
hl.bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "e-1" }), { repeating = true })
hl.bind(vars.kbNextWs, hl.dsp.focus({ workspace = "e+1" }), { repeating = true })
hl.bind("SUPER + Page_Up", hl.dsp.focus({ workspace = "-1" }), { repeating = true })
hl.bind("SUPER + Page_Down", hl.dsp.focus({ workspace = "+1" }), { repeating = true })

-- Go to workspace group -1/+1
hl.bind("CTRL + SUPER + mouse_down", hl.dsp.focus({ workspace = "-10" }))
hl.bind("CTRL + SUPER + mouse_up", hl.dsp.focus({ workspace = "+10" }))

-- Move window to workspace -1/+1
hl.bind("SUPER + ALT + Page_Up", hl.dsp.window.move({ workspace = "-1" }), { repeating = true })
hl.bind("SUPER + ALT + Page_Down", hl.dsp.window.move({ workspace = "+1" }), { repeating = true })
hl.bind("SUPER + ALT + mouse_down", hl.dsp.window.move({ workspace = "-1" }))
hl.bind("SUPER + ALT + mouse_up", hl.dsp.window.move({ workspace = "+1" }))
hl.bind("CTRL + SUPER + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }), { repeating = true })
hl.bind("CTRL + SUPER + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }), { repeating = true })

-- Move window to/from special workspace
hl.bind("CTRL + SUPER + SHIFT + up", hl.dsp.window.move({ workspace = "special:special" }))
hl.bind("CTRL + SUPER + SHIFT + down", hl.dsp.window.move({ workspace = "e+0" }))
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special" }))

-- Window groups
hl.bind(vars.kbWindowGroupCycleNext, hl.dsp.window.cycle_next(), { repeating = true })
hl.bind(vars.kbWindowGroupCyclePrev, hl.dsp.window.cycle_next({ next = false }), { repeating = true })
hl.bind("CTRL + ALT + Tab", hl.dsp.group.next(), { repeating = true })
hl.bind("CTRL + SHIFT + ALT + Tab", hl.dsp.group.prev(), { repeating = true })
hl.bind(vars.kbToggleGroup, hl.dsp.group.toggle())
hl.bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }))
hl.bind("SUPER + SHIFT + Comma", hl.dsp.group.lock({ action = "toggle" }))

-- Window actions
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }))
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind("SUPER + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind("SUPER + SHIFT + down", hl.dsp.window.move({ direction = "down" }))
hl.bind("SUPER + Minus", resize_active(-10, 0), { repeating = true })
hl.bind("SUPER + Equal", resize_active(10, 0), { repeating = true })
hl.bind("SUPER + SHIFT + Minus", resize_active(0, -10), { repeating = true })
hl.bind("SUPER + SHIFT + Equal", resize_active(0, 10), { repeating = true })
hl.bind("SUPER + ALT + left", resize_active(-10, 0), { repeating = true })
hl.bind("SUPER + ALT + right", resize_active(10, 0), { repeating = true })
hl.bind("SUPER + ALT + up", resize_active(0, -10), { repeating = true })
hl.bind("SUPER + ALT + down", resize_active(0, 10), { repeating = true })

hl.bind(vars.kbMoveWindow, hl.dsp.window.drag(), { mouse = true })
hl.bind(vars.kbResizeWindow, hl.dsp.window.resize(), { mouse = true })
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.center())
hl.bind("CTRL + SUPER + ALT + Backslash", function()
    local size = fn.resize_by_screen(55, 70)
    if size then
        hl.dispatch(hl.dsp.window.resize(size))
    end
    hl.dispatch(hl.dsp.window.center())
end)
hl.bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end)
hl.bind(vars.kbPinWindow, hl.dsp.window.pin())
hl.bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(vars.kbToggleWindowFloating, hl.dsp.window.float())
hl.bind(vars.kbCloseWindow, hl.dsp.window.close())
hl.bind(vars.kbKillWindow, hl.dsp.window.kill())

-- Special workspace toggles
hl.bind(vars.kbSpecialWs, hl.dsp.exec_cmd("hyprctl dispatch togglespecialworkspace special"))
hl.bind(vars.kbSystemMonitorWs, hl.dsp.exec_cmd("hyprctl dispatch togglespecialworkspace sysmon"))
hl.bind(vars.kbMusicWs, hl.dsp.exec_cmd("hyprctl dispatch togglespecialworkspace music"))
hl.bind(vars.kbCommunicationWs, hl.dsp.exec_cmd("hyprctl dispatch togglespecialworkspace communication"))
hl.bind(vars.kbTodoWs, hl.dsp.exec_cmd("hyprctl dispatch togglespecialworkspace todo"))

-- Apps
hl.bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal))
hl.bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser))
hl.bind(vars.kbPrivateBrowser, hl.dsp.exec_cmd(vars.privateBrowser))
hl.bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor))
hl.bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer))
hl.bind("CTRL + ALT + V", hl.dsp.exec_cmd(vars.audioSettings))
hl.bind(vars.kbYoutube, hl.dsp.exec_cmd(vars.youtube))

-- Utilities
hl.bind("Print", hl.dsp.exec_cmd("qs ipc call snap toggle"), { locked = true })
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("qs ipc call snap toggle"), { locked = true })
hl.bind("SUPER + SHIFT + ALT + S", hl.dsp.exec_cmd("qs ipc call screenshot full"), { locked = true })
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("qs ipc call recorder start"), { locked = true })
hl.bind("CTRL + ALT + R", hl.dsp.exec_cmd("qs ipc call recorder toggle"), { locked = true })
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd("qs ipc call snap video"), { locked = true })
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))
hl.bind(vars.kbGameMode, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/hypr/scripts/gamemode.sh"))

-- Dictation (Handy): limpio por OpenRouter / crudo (local)

-- Volume
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l " ..
        (vars.volumeMax / 100) .. " @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
    ),
    { locked = true, repeating = true }
)
hl.bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
    ),
    { locked = true, repeating = true }
)

-- Sleep
hl.bind("SUPER + SHIFT + L", hl.dsp.exec_cmd(vars.sleepGestureCmd), { locked = true })

-- Clipboard and emoji picker
hl.bind("SUPER + V", hl.dsp.exec_cmd("qs ipc call launcher clipboard"))
hl.bind("SUPER + ALT + V", hl.dsp.exec_cmd("qs ipc call launcher clipboard"))
hl.bind("SUPER + Period", hl.dsp.exec_cmd("qs ipc call moji toggle"))


-- Testing
hl.bind(
    "SUPER + ALT + F12",
    hl.dsp.exec_cmd(
        "notify-send -u low -i dialog-information-symbolic 'Test notification' " ..
        [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]] ..
        " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
    )
)
