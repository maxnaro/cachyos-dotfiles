local callbacks, rules, events = {}, {}, {}
local monitors = {}
local config
local noop = function() end
local function dispatchers()
    return setmetatable({}, { __index = function() return noop end })
end

hl = {
    bind = noop,
    unbind = noop,
    config = function(options) config = options end,
    on = function(name, fn)
        callbacks[name] = callbacks[name] or {}
        table.insert(callbacks[name], fn)
    end,
    dsp = setmetatable({
        window = dispatchers(),
        workspace = dispatchers(),
        event = function(state) return state end,
    }, { __index = function() return noop end }),
    dispatch = function(event) table.insert(events, event) end,
    get_monitors = function() return monitors end,
    get_workspace = noop,
    workspace_rule = function(rule) rules[rule.workspace] = rule end,
}

dofile("desktop/.config/hypr/dotfiles-parity.lua")
assert(config.input.follow_mouse == 1, "Windows should receive focus on hover")

local key = callbacks["input.keyboard.key"][1]
key(64, 0, 1)
key(64, 0, 2)
key(30, 0, 1)
key(108, 0, 1)
key(64, 0, 0)
assert(#events == 1 and events[1] == "dotfiles-overlay:hold")
key(108, 0, 0)
assert(#events == 2 and events[2] == "dotfiles-overlay:release")

local function output(name, x)
    return { name = name, position = { x = x, y = 0 } }
end
local layout = callbacks["monitor.layout_changed"][1]
monitors = { output("left", 0) }
layout()
assert(rules["1"].monitor == "left" and rules["9"].monitor == "left")
monitors = { output("right", 1920), output("left", 0) }
layout()
assert(rules["4"].monitor == "left" and rules["5"].monitor == "right")
assert(rules["5"].default and not rules["4"].default)
monitors = { output("center", 1920), output("right", 3840), output("left", 0) }
layout()
assert(rules["3"].monitor == "left" and rules["4"].monitor == "center")
assert(rules["6"].monitor == "center" and rules["7"].monitor == "right")
