-- Workspaces are pinned to monitors and persistent, so Noctalia's indicator
-- always shows the full set. Numbers are what binds and rules target; the
-- names are only what the bar displays. Each app's home is set in rules.lua.
--
-- DP-2, the Alienware OLED (main screen): one full-screen app each.
--   1 t3       T3 Code
--   2 helium   Helium
--   3 discord  Discord
-- DP-1, the ASUS:
--   4 comms    Telegram | Slack, half the screen each
--   5 spotify  Spotify
--   6 extra    spare full screen, e.g. a popped-out Discord stream
-- Apps without a home open on the focused workspace.

local function full(id, monitor, name, default)
    hl.workspace_rule({
        workspace = id,
        monitor = monitor,
        default = default,
        default_name = name,
        persistent = true,
        layout = "monocle",
    })
end

full("1", "DP-2", "t3", true)
full("2", "DP-2", "helium", false)
full("3", "DP-2", "discord", false)

-- Equal columns, with Telegram always on the left and Slack on the right
-- whatever order they launched in. Anything else lands after them.
local column_order = { ["org.telegram.desktop"] = 1, telegramdesktop = 1, slack = 2 }
local function rank(target)
    local class = target.window and target.window.class:lower() or ""
    return column_order[class] or math.huge
end
hl.layout.register("comms", {
    recalculate = function(ctx)
        local targets = {}
        for i, target in ipairs(ctx.targets) do
            targets[i] = { target = target, rank = rank(target), index = i }
        end
        table.sort(targets, function(a, b)
            if a.rank ~= b.rank then
                return a.rank < b.rank
            end
            return a.index < b.index
        end)
        for i, entry in ipairs(targets) do
            entry.target:place(ctx:column(i, #targets))
        end
    end,
})

hl.workspace_rule({
    workspace = "4",
    monitor = "DP-1",
    default = true,
    default_name = "comms",
    persistent = true,
    layout = "lua:comms",
    gaps_out = 4,
    border_size = 2,
})

full("5", "DP-1", "spotify", false)
full("6", "DP-1", "extra", false)
