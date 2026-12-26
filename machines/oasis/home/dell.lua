local dell = "desc:Dell Inc. Dell AW3423DW"
local panel = "eDP-1"
hl.monitor({ output = dell, mode = "3440x1440@100", position = "-696x-1440", scale = 1 })

-- Keep the laptop and Xreal workspace policy untouched when undocked.
local rules = {}
for id = 1, 10 do
    rules[id] = hl.workspace_rule({
        workspace = tostring(id),
        monitor = id == 2 and panel or dell,
        default = id <= 2,
        enabled = false,
    })
end

local function sync_dell()
    local external = hl.get_monitor(dell)
    local internal = hl.get_monitor(panel)
    local docked = external ~= nil and internal ~= nil
    for _, rule in ipairs(rules) do
        rule:set_enabled(docked)
    end
    if not docked then return end

    -- Rules place new workspaces. Reconcile existing ones on hotplug, too.
    local first = internal.active_workspace
    local second = external.active_workspace
    if first and second and first.id == 1 and second.id == 2 then
        hl.dispatch(hl.dsp.workspace.swap_monitors({ monitor1 = panel, monitor2 = external.name }))
    end
    for id = 1, 10 do
        local ws = hl.get_workspace(id)
        local target = id == 2 and panel or external.name
        if ws and ws.monitor and ws.monitor.name ~= target then
            hl.dispatch(hl.dsp.workspace.move({ workspace = id, monitor = target }))
        end
    end
end

hl.on("hyprland.start", sync_dell)
hl.on("config.reloaded", sync_dell)
hl.on("monitor.added", sync_dell)
hl.on("monitor.removed", sync_dell)
