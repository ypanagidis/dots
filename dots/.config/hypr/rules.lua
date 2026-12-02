-- Class matches are RE2 regexes and unanchored, so always anchor them.
-- App ids are the ones niri reported (cfg/rules.kdl); (?i) covers the
-- X11-vs-Wayland casing differences (Slack vs slack, Spotify vs spotify).

-- Each app opens on its home workspace (workspaces.lua) without stealing
-- focus; its Hyper+<letter> shortcut (binds.lua) takes you there.
local homes = {
    { "t3", [[(?i)^com\.t3tools\.t3code$]], "1" },
    { "helium", [[(?i)^helium$]], "2" },
    { "discord", [[(?i)^discord$]], "3" },
    { "comms", [[(?i)^(slack|org\.telegram\.desktop|telegramdesktop)$]], "4" },
    { "spotify", [[(?i)^spotify$]], "5" },
}
for _, home in ipairs(homes) do
    hl.window_rule({
        name = "home-" .. home[1],
        match = { class = home[2] },
        workspace = home[3] .. " silent",
    })
end

-- Discord's pop-outs (a stream or call popped out of the main window) share
-- its class. They go to the ASUS's spare workspace instead, and show
-- straight away. Later rules win, so this overrides home-discord.
hl.window_rule({
    name = "discord-popout",
    match = { class = [[(?i)^discord$]], title = [[^Discord Popout$]] },
    workspace = "6",
})

-- Apps toggling their own maximize state would fight monocle; only the
-- layout decides window size.
hl.window_rule({
    name = "suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- ArgyllCMS test-patch window (dispcal/dispread/dispwin, classless X11
-- "TestWin"). Argyll's `-d N` only picks coordinates; Hyprland opens new X11
-- windows on the focused monitor, so focus the screen being measured before
-- starting (~/.local/share/icc/xg27jcg-study/measure.sh does).
hl.window_rule({
    name = "argyll-testwin",
    match = { class = "^$", title = "^TestWin$", xwayland = true },
    center = true,
    no_initial_focus = true,
})

-- Upstream default: invisible XWayland drag helpers must not take focus.
hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- Wispr Flow's status overlay is a transparent XWayland window; blurring
-- behind it draws a dark frosted box over whatever is underneath. Wispr
-- marks it click-through with an X11 input shape, which Hyprland ignores,
-- so the whole box eats clicks wherever it sits. Keep it off-screen; the
-- start/stop sounds are enough feedback. It opens as "Flow Status
-- Indicator" and renames itself "Status".
hl.window_rule({
    name = "wispr-flow-status",
    match = { class = "^wispr-flow$", title = "^(Flow Status Indicator|Status)$" },
    no_blur = true,
    no_shadow = true,
    suppress_event = "x11configurerequest",
})

-- Wispr still moves it back to the bottom centre of the screen under the
-- pointer now and then, without any event Hyprland reports, so check every
-- second. The monitors span 0..4480 x 0..1440 in layout coordinates.
-- Skipped under the Home Manager activation check: Hyprland 0.57's
-- --verify-config has no event loop and segfaults tearing down timers.
local WISPR_PARK_X = 5000
if os.getenv("HYPR_VERIFY_CONFIG") == nil then
    hl.timer(function()
        for _, w in ipairs(hl.get_windows()) do
            if w.class == "wispr-flow" and w.title == "Status" and w.at.x < WISPR_PARK_X then
                hl.dispatch(hl.dsp.window.move({
                    window = "address:" .. w.address,
                    x = WISPR_PARK_X,
                    y = 0,
                }))
            end
        end
    end, { timeout = 1000, type = "repeat" })
end

-- Noctalia, per its Hyprland guide: the settings window floats, and its
-- surfaces get blur but no Hyprland animations (it animates itself).
hl.window_rule({
    name = "noctalia-settings",
    match = { class = [[^dev\.noctalia\.Noctalia$]] },
    float = true,
    size = { 1080, 920 },
})

-- WorkVPN Bridge control panel floats, centered. Helium ignores --class on
-- Wayland; the app-id comes from the --app URL (http://127.0.0.1:8787/panel).
hl.window_rule({
    name = "workvpn-bridge-panel",
    match = { class = [[^chrome-127\.0\.0\.1__panel-Default$]] },
    float = true,
    size = { 600, 880 },
    center = true,
})

hl.layer_rule({
    name = "noctalia",
    match = {
        namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
    },
    no_anim = true,
    ignore_alpha = 0.5,
    blur = true,
    blur_popups = true,
})
