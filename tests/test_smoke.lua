-- Smoke test both manifests with stub services. The client suite loads the real embeds.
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
    libs["AceConfigRegistry-3.0"] = { RegisterOptionsTable = function() end, NotifyChange = function() end }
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
    local function itemInfo(id)
        if id == 7073 then return "Broken Fang", nil, 0 end
        if id == 12360 or id == 2589 then return "Material" end
    end
    stubs.install({
        GetItemInfo = client == "era" and itemInfo or nil,
        C_Item = client == "forever" and { GetItemInfo = itemInfo } or nil,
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
        GameTooltip = { HasScript = function() return true end, HookScript = function() end },
    })
    local ns = {}
    for _, file in ipairs(tocFiles(toc)) do
        local chunk = assert(loadfile("KeepThat/" .. file))
        local ok, err = pcall(chunk, "KeepThat", ns)
        eq(ok, true, toc .. ": " .. file .. " loads (" .. tostring(err) .. ")")
    end
    eq(ns.client, client, toc .. ": client")
    local keep = KeepThat_ShouldKeep
    eq(keep(12360), nil, toc .. ": startup")
    local addon = ns.addon
    -- The client suite covers real shared hooks. This fixture loads only
    -- host files and stand-ins for their event and library services.
    local tips={Register=function() return function() end end,AttachWithShift=function() return function() end end}
    ns.LTTProvider=function(_,method)
        if method=="NewTooltipSections" then return {ItemTooltips=tips},17 end
        if method=="NewSettingsWindow" or method=="NewTabbedPage" then
            return {NewTabbedPage=function(page) return page end,NewSettingsWindow=function() return {frame=fakeFrame(),Open=function() end,Close=function() end} end},17
        end
    end
    local ok, err = pcall(addon.OnInitialize, addon)
    eq(ok, true, toc .. ": OnInitialize runs (" .. tostring(err) .. ")")
    if addon.OnEnable then
        ok, err = pcall(addon.OnEnable, addon)
        eq(ok, true, toc .. ": OnEnable runs (" .. tostring(err) .. ")")
    end
    eq(ns.Log.failures[1] == nil, true, toc .. ": nothing failed at startup (" .. tostring(ns.Log.failures[1] and ns.Log.failures[1].message) .. ")")
    for _, id in ipairs({ 0, -1, 1.5, "12360", false, {}, math.huge, 0/0 }) do
        eq(keep(id), nil, "invalid item ID")
    end
    eq(keep(nil), nil, "missing ID")
    eq(keep(999999), nil, "unknown item")
    local profile = addon.db.profile
    eq(keep(12360), true, toc .. ": Arcanite Bar")
    profile.disabled.endgame[12360] = true
    eq(keep(12360), false, "disabled material")
    profile.disabled.endgame[12360] = nil
    eq(keep(12360), true, "explicitly re-enabled material")
    profile.tooltip, profile.toast, profile.mask = false, false, false
    eq(keep(12360), true, "display controls do not determine protection")
    profile.tooltip = true
    addon.db.profile = deepcopy(profile)
    addon.db.profile.endgame = false
    eq(keep(12360), false, "replacement profile")
    addon.db.profile = profile
    ns.Context.SetDemo(7073, { endgame = {} }, 0)
    eq(keep(7073), false, "demo cannot protect unwanted grey")
    profile.leveling = true
    local rank, writes = 1, 0
    ns.Adapter.ProfessionSkills = function(visibleOnly)
        if not visibleOnly then writes = writes + 1 end
        return { tailoring = rank, firstaid = 300, engineering = 300, blacksmithing = 300,
            leatherworking = 300, enchanting = 300 }
    end
    ns.Recipes.Drop = function() writes = writes + 1 end
    ns.Context.Invalidate()
    eq(keep(2589), true, "Linen Cloth for tailoring")
    rank = 300
    ns.Context.SkillsChanged(true)
    eq(keep(2589), false, "finished route")
    ns.Adapter.ProfessionSkills = function() return {}, { Professions = true } end
    eq(keep(2589), nil, "a hidden rank could have finished the route")
    eq(keep(7073), false, "hidden ranks cannot affect an unrelated grey")
    eq(writes, 0, "no skill header changes or recipe cleanup")
    local routes = ns.Data.Routes
    ns.Data.Routes = nil
    eq(keep(7073), nil, "missing routes")
    ns.Data.Routes = routes
    addon.db.profile = nil
    eq(keep(7073), nil, "missing profile")
    addon.db.profile = profile
    ns.Classify.Item = nil
    eq(keep(7073), nil, "missing classifier")
    ns.Classify.Item = function() error("broken classifier") end
    profile.leveling = false
    eq(keep(7073), nil, "classifier failure")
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
