local mod = "SUPER"
local hyper = "CTRL + ALT + SHIFT + SUPER"
local noctalia = "noctalia msg "

-- Launch through UWSM so every app gets its own systemd scope instead of
-- living (and dying) inside Hyprland's unit.
local function launch(desktop_id)
    hl.exec_cmd("uwsm app -- " .. desktop_id .. ".desktop")
end

-- Mapped windows whose class is in `classes` (a set of lowercased classes).
local function windows_of(classes)
    local found = {}
    for _, w in ipairs(hl.get_windows()) do
        if w.mapped and classes[w.class:lower()] then
            table.insert(found, w)
        end
    end
    return found
end

local function set(list)
    local s = {}
    for _, v in ipairs(list) do
        s[v:lower()] = true
    end
    return s
end

-- Focus the app's window, or launch it if it has none. Pressing again while
-- one of its windows is focused moves on to the next one, wrapping. Same
-- behaviour as `kde-apps focus` on Plasma. Apps with a home workspace open
-- there silently (rules.lua), so launching one also goes to that workspace.
local function focus_or_launch(classes, desktop_id, home)
    classes = set(classes)
    return function()
        local wins = windows_of(classes)
        if #wins == 0 then
            launch(desktop_id)
            if home then
                hl.dispatch(hl.dsp.focus({ workspace = home }))
            end
            return
        end
        local active = hl.get_active_window()
        local target = wins[1]
        for i, w in ipairs(wins) do
            if active and w.address == active.address then
                target = wins[i % #wins + 1]
                break
            end
        end
        hl.dispatch(hl.dsp.focus({ window = "address:" .. target.address }))
    end
end

-- Hyper+<letter> apps, matching the Plasma task-manager pins and hotkeys.
-- The third field is the app's home workspace, where there is one.
local apps = {
    A = { { "helium" }, "helium", "2" },
    C = { { "com.mitchellh.ghostty" }, "com.mitchellh.ghostty" },
    D = { { "discord" }, "discord", "3" },
    T = { { "spotify" }, "spotify", "5" },
    G = { { "grok-bot" }, "grok-bot" },
    O = { { "obsidian" }, "obsidian" },
    P = { { "jetbrains-datagrip" }, "datagrip" },
    M = { { "bruno" }, "bruno" },
    F = { { "com.t3tools.t3code" }, "t3-code", "1" },
    S = { { "slack" }, "slack", "4" },
}
for key, app in pairs(apps) do
    hl.bind(hyper .. " + " .. key, focus_or_launch(app[1], app[2], app[3]))
end

-- Hyper+V: open whichever comms app is missing (rules.lua sends Slack and
-- Telegram to comms on DP-1, Discord to its own workspace on DP-2), then
-- jump to comms.
local comms = {
    { { "slack" }, "slack" },
    { { "org.telegram.desktop", "telegramdesktop" }, "org.telegram.desktop" },
    { { "discord" }, "discord" },
}
hl.bind(hyper .. " + V", function()
    for _, app in ipairs(comms) do
        if #windows_of(set(app[1])) == 0 then
            launch(app[2])
        end
    end
    hl.dispatch(hl.dsp.focus({ workspace = "4" }))
end)

-- Wispr Flow's push-to-talk. Wispr reads the keyboard from evdev and never
-- grabs it, so without this bind the focused app also gets Shift+Space and
-- auto-repeats spaces for as long as it is held.
hl.bind("SHIFT + Space", function() end)

-- Shell (Noctalia).
hl.bind(mod .. " + Space", hl.dsp.exec_cmd(noctalia .. "panel-toggle launcher"))
hl.bind(mod .. " + V", hl.dsp.exec_cmd(noctalia .. "panel-toggle clipboard"))
hl.bind(mod .. " + S", hl.dsp.exec_cmd(noctalia .. "panel-toggle control-center"))
hl.bind(mod .. " + comma", hl.dsp.exec_cmd(noctalia .. "settings-toggle"))
hl.bind(mod .. " + ALT + L", hl.dsp.exec_cmd(noctalia .. "session lock"))
hl.bind(mod .. " + SHIFT + Q", hl.dsp.exec_cmd(noctalia .. "panel-toggle session"))
-- Screenshots go through grimblast: Noctalia's ignore Hyprland's monitor
-- rotation and capture the portrait screens sideways (noctalia #4787).
-- Region to clipboard as on Plasma; Print also saves the focused screen to
-- ~/Pictures. No --freeze: its hyprpicker overlay also ignores rotation.
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("grimblast copy area"))
hl.bind("Print", hl.dsp.exec_cmd("grimblast --notify copysave output"))
hl.bind("ALT + Tab", hl.dsp.exec_cmd(noctalia .. "window-switcher hold"))

hl.bind(mod .. " + Return", hl.dsp.exec_cmd("uwsm app -- com.mitchellh.ghostty.desktop"))

-- Windows. Tab cycles the windows stacked on the current workspace, which on
-- a monocle screen is how you switch between fullscreen apps.
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + Tab", hl.dsp.window.cycle_next({ tiled = true }))
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false, tiled = true }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.float())

-- Direction keys: focus moves within a tiled screen, and across monitors
-- when there's nothing further in that direction. J/K are taken by the
-- workspace stepping below; the arrow keys still focus up/down.
local directions = {
    H = "left", Left = "left",
    L = "right", Right = "right",
    K = "up", Up = "up",
    J = "down", Down = "down",
}
for key, dir in pairs(directions) do
    hl.bind(mod .. " + CTRL + " .. key, hl.dsp.window.swap({ direction = dir }))
    if key ~= "J" and key ~= "K" then
        hl.bind(hyper .. " + " .. key, hl.dsp.focus({ direction = dir }))
        hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ monitor = dir }))
    end
end

-- Hyper+J/K: next/previous workspace on the focused screen, wrapping round.
-- Super+Shift+J/K: take the focused window there too.
local screen_workspaces = {
    ["DP-2"] = { 1, 2, 3 },
    ["DP-1"] = { 4, 5, 6 },
}
local function neighbour_workspace(step)
    local monitor = hl.get_active_monitor()
    local list = monitor and screen_workspaces[monitor.name]
    if not list then
        return nil
    end
    local active = hl.get_active_workspace(monitor.name)
    local current = 1
    for i, id in ipairs(list) do
        if active and active.id == id then
            current = i
        end
    end
    return tostring(list[(current - 1 + step) % #list + 1])
end
local function step_workspace(step)
    return function()
        local target = neighbour_workspace(step)
        if target then
            hl.dispatch(hl.dsp.focus({ workspace = target }))
        end
    end
end
local function carry_window(step)
    return function()
        local target = neighbour_workspace(step)
        if target and hl.get_active_window() then
            hl.dispatch(hl.dsp.window.move({ workspace = target }))
        end
    end
end
hl.bind(hyper .. " + J", step_workspace(1))
hl.bind(hyper .. " + K", step_workspace(-1))
hl.bind(mod .. " + SHIFT + J", carry_window(1))
hl.bind(mod .. " + SHIFT + K", carry_window(-1))

-- Workspaces: Hyper+1..3 go to DP-2's t3, helium and discord, Hyper+4..6
-- to DP-1's comms, spotify and extra (workspaces.lua). Super+Ctrl+N sends
-- the focused window there without following it.
for i = 1, 6 do
    local key = tostring(i)
    hl.bind(hyper .. " + " .. key, hl.dsp.focus({ workspace = tostring(i) }))
    hl.bind(mod .. " + CTRL + " .. key, hl.dsp.window.move({ workspace = tostring(i), follow = false }))
end

-- Mouse: Super+drag moves, Super+right-drag resizes.
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Media and volume keys, routed through Noctalia so its OSD shows.
local media = {
    XF86AudioRaiseVolume = "volume-up",
    XF86AudioLowerVolume = "volume-down",
    XF86AudioMute = "volume-mute",
    XF86AudioMicMute = "mic-mute",
    XF86AudioPlay = "media toggle",
    XF86AudioPause = "media toggle",
    XF86AudioNext = "media next",
    XF86AudioPrev = "media previous",
}
for key, cmd in pairs(media) do
    hl.bind(key, hl.dsp.exec_cmd(noctalia .. cmd), { locked = true, repeating = cmd:find("volume") ~= nil })
end
