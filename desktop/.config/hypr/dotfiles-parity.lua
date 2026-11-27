-- Loaded after the base CachyOS bindings and decorations.
local exec = hl.dsp.exec_cmd
local function replace(key, command, opts)
    hl.unbind(key)
    hl.bind(key, exec(command), opts)
end

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 6,
        col = { active_border = "rgb(f4aa2b)", inactive_border = "rgb(644c2c)" },
    },
    input = { follow_mouse = 1 },
    misc = { focus_on_activate = true },
    cursor = { warp_on_monitor_change = 1 },
})

local function overlay(state)
    hl.dispatch(hl.dsp.event("dotfiles-overlay:" .. state))
end

local held = {}
hl.on("input.keyboard.key", function(code, _, state)
    -- Physical right Alt is AltGr on the GB layout. Observe both without grabbing either.
    if (code ~= 64 and code ~= 108) or state == 2 then return end
    local wasHeld = next(held) ~= nil
    held[code] = state == 1 and true or nil
    local isHeld = next(held) ~= nil
    if isHeld ~= wasHeld then overlay(isHeld and "hold" or "release") end
end)
hl.on("config.reloaded", function() overlay("reset") end)

local function sortedOutputs()
    local outputs = hl.get_monitors()
    table.sort(outputs, function(a, b)
        if a.position.x ~= b.position.x then return a.position.x < b.position.x end
        if a.position.y ~= b.position.y then return a.position.y < b.position.y end
        return a.name < b.name
    end)
    return outputs
end

local previousLayout
local function assignWorkspaces()
    local outputs = sortedOutputs()
    local names = {}
    for i = 1, math.min(9, #outputs) do names[i] = outputs[i].name end
    if #names == 0 then return end
    local layout = table.concat(names, ",")
    if layout == previousLayout then return end
    previousLayout = layout
    local perMonitor = math.floor(9 / #names)
    for id = 1, 9 do
        local index = math.min(math.floor((id - 1) / perMonitor) + 1, #names)
        local output = names[index]
        hl.workspace_rule({
            workspace = tostring(id), monitor = output, persistent = true,
            default = id == (index - 1) * perMonitor + 1,
        })
        local workspace = hl.get_workspace(id)
        if workspace and workspace.monitor and workspace.monitor.name ~= output then
            hl.dispatch(hl.dsp.workspace.move({ workspace = id, monitor = output }))
        end
    end
end
-- Register startup rules before windows map, and reconcile output changes at runtime.
for id = 1, 9 do hl.workspace_rule({ workspace = tostring(id), persistent = true }) end
hl.on("monitor.layout_changed", assignWorkspaces)
hl.on("config.reloaded", assignWorkspaces)
hl.on("hyprland.start", function()
    assignWorkspaces()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
    hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("swaync")
    hl.exec_cmd("vicinae server")
    hl.exec_cmd("qs -c dotfiles-overlay")
end)
hl.workspace_rule({ workspace = "name:gaming" })

for _, direction in ipairs({ "Left", "Right", "Up", "Down" }) do
    hl.bind("ALT + " .. direction, hl.dsp.focus({ direction = direction:lower() }))
    hl.bind("ALT + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction:sub(1, 1):lower() }))
end
for i = 1, 9 do
    hl.bind("ALT + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("ALT + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind("CONTROL + ALT + Left", hl.dsp.focus({ workspace = "m-1" }))
hl.bind("CONTROL + ALT + Right", hl.dsp.focus({ workspace = "m+1" }))
for i, key in ipairs({ "H", "L" }) do
    hl.bind("CONTROL + ALT + " .. key, function()
        local output = sortedOutputs()[i]
        if output then hl.dispatch(hl.dsp.focus({ monitor = output.name })) end
    end)
end
hl.bind("ALT + Q", hl.dsp.window.close())
hl.bind("ALT + SHIFT + Q", hl.dsp.window.close())
hl.bind("ALT + F", hl.dsp.window.fullscreen())
hl.bind("ALT + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind("ALT + Return", exec("kitty"))
hl.bind("ALT + Space", exec("vicinae toggle"))

replace("SUPER + Tab", "vicinae cmd launch wm:switch-windows")
replace("SUPER + Space", "vicinae toggle")
replace("SUPER + V", "vicinae cmd launch clipboard:history")
replace("SUPER + period", "vicinae cmd launch core:search-emojis")
replace("SUPER + Z", "vicinae cmd launch core:settings")
replace("SUPER + X", "pavucontrol")
replace("SUPER + A", "swaync-client --toggle-panel")
replace("SUPER + L", "hyprlock")
replace("SUPER + ALT + C", "wlogout")
replace("SUPER + SHIFT + W", "dolphin ~/.local/share/wallpapers/dotfiles")
replace("Print", 'region=$(slurp) && grim -g "$region" - | satty -f -')
replace("SUPER + Print", "grim - | satty -f -")

local repeatLocked = { locked = true, repeating = true }
local locked = { locked = true }
replace("XF86AudioRaiseVolume", "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", repeatLocked)
replace("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", repeatLocked)
replace("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", locked)
replace("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", locked)
replace("XF86MonBrightnessUp", "brightnessctl set +5%", repeatLocked)
replace("XF86MonBrightnessDown", "brightnessctl set 5%-", repeatLocked)
replace("XF86AudioPlay", "playerctl play-pause", locked)
replace("XF86AudioPause", "playerctl play-pause", locked)
replace("XF86AudioNext", "playerctl next", locked)
replace("XF86AudioPrev", "playerctl previous", locked)
