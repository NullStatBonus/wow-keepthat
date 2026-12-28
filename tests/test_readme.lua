-- Every command listed in README.md and docs/commands.md is one Core/Slash.lua handles (AGENTS.md, Documentation).
package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq

local ns = H.locale({})
H.load("Core/Slash.lua", ns)

local function fakeDeps()
    local noop = function() return "" end
    return { find = function() return {} end, openMaterial = noop, open = noop, setDebug = noop, report = noop, show = noop, demo = noop, testToast = noop, testTooltip = noop, testCopy = noop,
        probe = { Run = noop, Hover = noop, Path = noop } }
end
local usage = ns.Slash.Run("nonsense-command-xyz", fakeDeps())[1]

local function checkSection(path, heading, minCommands)
    local f = assert(io.open(path))
    local text = f:read("*a")
    f:close()
    local section = text:match("## " .. heading .. "\n(.-)\n## ") or text:match("## " .. heading .. "\n(.+)")
    eq(section ~= nil, true, path .. " has a " .. heading .. " section")
    local listed = 0
    for cmd in section:gmatch("`(/kt[^`]*)`") do
        listed = listed + 1
        local args = cmd:gsub("^/kt%s*", ""):gsub("preview <name>", "preview toast"):gsub("<name>", "Foo"):gsub("<page>", "appearance"):gsub("<on/off>", "on"):gsub("%[page%]", "appearance"):gsub("%[topic%]", "appearance"):gsub("%[kind%]", "toast"):gsub("<key>", "toast"):gsub("<value>", "on")
        local out = ns.Slash.Run(args, fakeDeps())
        eq(args == "" or out[1] ~= usage, true, path .. " command is handled: " .. cmd)
    end
    eq(listed >= minCommands, true, path .. " lists at least " .. minCommands .. " commands (" .. listed .. ")")
end

checkSection("README.md", "Commands", 4)
checkSection("docs/commands.md", "Slash commands", 15)

H.done()
