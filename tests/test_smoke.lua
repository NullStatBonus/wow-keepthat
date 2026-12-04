-- Runs every startup function of each client with stubbed Ace libraries, to its end. Only the end of the Options
-- starter needs this: CheckThat's fake client has no Blizzard Settings categories, so it stops there in
-- tests/ct/test_startup.lua, which covers the rest of startup with the libraries KeepThat ships.
package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq
local stubs = require("stubs")

local function deepcopy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = deepcopy(v) end
    return o
end

local function fakeFrame()
    local f = {}
    setmetatable(f, { __index = function() return function() return f end end })
    return f
end

local function fakeAce()
    local libs = {}
    libs["AceAddon-3.0"] = { NewAddon = function(_, name)
        local a = { name = name }
        function a:RegisterEvent() end
        function a:UnregisterEvent() end
        function a:RegisterChatCommand() end
        function a:Print() end
        function a:SecureHook() end
        function a:HookScript() end
        return a
    end }
    libs["AceDB-3.0"] = { New = function(_, _, defaults)
        local db = { profile = deepcopy(defaults.profile), global = deepcopy(defaults.global), keys = { char = "Me - Realm" } }
        function db:RegisterCallback() end
        function db:GetCurrentProfile() return "Default" end
        function db:SetProfile() end
        return db
    end }
    libs["AceConfig-3.0"] = { RegisterOptionsTable = function() end }
    libs["AceConfigRegistry-3.0"] = { RegisterOptionsTable = function() end, NotifyChange = function() end }
    libs["AceConfigDialog-3.0"] = { AddToBlizOptions = function() return {} end, Open = function() end, SelectGroup = function() end, SetDefaultSize = function() end }
    libs["AceGUI-3.0"] = { Create = function() return fakeFrame() end }
    return function(name) return libs[name] or error("unexpected library " .. tostring(name)) end
end

local function tocFiles(name)
    local files = {}
    for line in io.lines("KeepThat/KeepThat_" .. name .. ".toc") do
        line = line:gsub("\r", "")
        if line ~= "" and not line:find("^#") and line:find("%.lua$") then files[#files + 1] = (line:gsub("\\", "/")) end
    end
    return files
end

for toc, client in pairs({ Vanilla = "era", Camelot = "forever" }) do
    stubs.install({
        LibStub = fakeAce(),
        CreateFrame = function() return fakeFrame() end,
        UIParent = fakeFrame(),
        hooksecurefunc = function() end,
        C_Timer = { After = function() end },
        GetTime = function() return 0 end,
        LOOT_ITEM_SELF = "You receive loot: %s.",
        LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d.",
        -- Forever's tooltip hook, or Era's OnTooltipSetItem script.
        TooltipDataProcessor = client == "forever" and { AddTooltipPostCall = function() end } or nil,
        Enum = client == "forever" and { TooltipDataType = { Item = 0 } } or nil,
        GameTooltip = client == "era" and { HasScript = function() return true end, HookScript = function() end } or nil,
    })
    local ns = {}
    for _, file in ipairs(tocFiles(toc)) do
        local chunk = assert(loadfile("KeepThat/" .. file))
        local ok, err = pcall(chunk, "KeepThat", ns)
        eq(ok, true, toc .. ": " .. file .. " loads (" .. tostring(err) .. ")")
    end
    eq(ns.client, client, toc .. ": client")
    local addon = ns.addon
    local ok, err = pcall(addon.OnInitialize, addon)
    eq(ok, true, toc .. ": OnInitialize runs (" .. tostring(err) .. ")")
    if addon.OnEnable then
        ok, err = pcall(addon.OnEnable, addon)
        eq(ok, true, toc .. ": OnEnable runs (" .. tostring(err) .. ")")
    end
    eq(ns.Log.failures[1] == nil, true, toc .. ": nothing failed at startup (" .. tostring(ns.Log.failures[1] and ns.Log.failures[1].message) .. ")")
    stubs.restore()
end

-- The AddOns list icon: both TOCs name the same file, which ships in the addon folder as a
-- square, power-of-two, 32-bit TGA with alpha (what the game can load).
local function iconOf(name)
    for line in io.lines("KeepThat/KeepThat_" .. name .. ".toc") do
        local path = line:gsub("\r", ""):match("^## IconTexture:%s*(.-)%s*$")
        if path then return path end
    end
end
local icon = iconOf("Vanilla")
eq(icon, "Interface\\AddOns\\KeepThat\\Media\\icon.tga", "Classic Era TOC names the icon")
eq(iconOf("Camelot"), icon, "WoW Forever TOC names the same icon")
local file = icon and io.open((icon:gsub("^Interface\\AddOns\\", ""):gsub("\\", "/")), "rb")
eq(file ~= nil, true, "the icon file ships in the addon folder")
if file then
    local h = file:read(18); file:close()
    local w, hgt = h:byte(13) + h:byte(14) * 256, h:byte(15) + h:byte(16) * 256
    eq(h:byte(3), 2, "uncompressed truecolor TGA")
    eq(w == hgt and (w == 64 or w == 128 or w == 256), true, "square, power of two")
    eq(h:byte(17), 32, "32 bits per pixel")
    eq(h:byte(18) % 16, 8, "with an 8-bit alpha channel")
end
H.done()
