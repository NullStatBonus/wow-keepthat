package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq
local ns = H.locale({ Start = function() end })
H.load("Core/Defaults.lua", ns)
H.load("Core/Presentation.lua", ns)
H.load("Core/Slash.lua", ns)
H.load("Model/RecipeKnowledge.lua", ns)
H.load("Model/Wording.lua", ns)
ns.Adapter = { Resolve = function() end }
local invalidations = 0
ns.Context = { Invalidate = function() invalidations = invalidations + 1 end,
    Classify = function() return { endgame = { { profession = "alchemy" } } } end }
H.load("UI/Toast.lua", ns)
local p = { toastOpacity = 0.37, toast = false, tooltip = true, colors = ns.defaults.profile.colors }
local current = "Default"
ns.addon = { db = { profile = p, global = { log = { "old" } }, GetCurrentProfile = function() return current end } }
local P, T = ns.Presentation, ns.Toast
local fresh = {}
P.Migrate(fresh)
eq(fresh.toastBackgroundOpacity, 0.8, "80 percent black surface")
eq(fresh.toastTextOpacity, 1, "independent ink")
eq(T.SPACING, 48, "40 plus 8 gap")
local page, query, preview, confirm
local deps = { open = function(v) page = v end, find = function(v) query = v; return {} end,
    preview = function(v) preview = v end, clearLog = function() confirm = true end }
local function run(s) return ns.Slash.Run(s, deps) end
P.Migrate(p)
eq(p.toastBackgroundOpacity, 0.37, "background migration")
eq(p.toastTextOpacity, 0.37, "ink migration")
eq(p.toast, false, "migration does not enable toast")
p.toastTextOpacity = 0.2; P.Migrate(p)
eq(p.toastTextOpacity, 0.2, "migration does not overwrite new settings")
for _, s in ipairs({ "set toast", "set toast yes", "set toast on surplus", "get toast surplus",
    "set arbitrary.path on", "set appearance.toast.scale 24", "set appearance.toast.scale 251",
    "set appearance.toast.scale 100.5", "set appearance.toast.scale nan", "set appearance.toast.background-opacity -1",
    "set appearance.toast.text-opacity 101", "set" }) do
    local n = invalidations; run(s); eq(invalidations, n, "invalid input never refreshes: " .. s)
    eq(p.toast, false, "invalid input never writes: " .. s)
end
eq(#run("set ToAsT ON"), 1, "one acknowledgement")
eq(run("get toast")[1], "toast = on", "case insensitive key and enum")
eq(p.toast, true, "primary key persisted")
run("set toast off"); eq(p.toast, false, "false boolean is preserved")
run("settings ApPeArAnCe"); eq(page, "appearance", "case insensitive page")
run("settings unknown"); eq(page, "appearance", "unknown page does not navigate")
run("settings"); eq(page, "home", "settings defaults home")
run("find ArcANite Bar"); eq(query, "ArcANite Bar", "search case preserved")
run("preview tint"); eq(preview, "tint", "focused preview")
run("preview bogus"); eq(preview, "tint", "invalid preview no action")
run("log clear trailing"); eq(confirm, nil, "surplus log argument no action")
run("log clear"); eq(confirm, true, "clear requests confirmation")
eq(run("help appearance")[1]:find("appearance.toast.scale (25-250)", 1, true) ~= nil, true, "targeted keys")
eq(run("status all")[1], "Shared settings", "status includes scope")
eq(run("status diagnostics")[2], "Debug recording is off.", "focused diagnostics")
eq(run("status domain")[2], "Endgame materials are off.", "domain marks")
eq(table.concat(run("status appearance"), ";"):find("toast = off", 1, true) ~= nil, true, "appearance values")
ns.Options = { INTEGRATIONS = {{key="auctionator"}} }
run("settings integrations/auctionator")
eq(page, "integrations", "valid provider without shared page opens overview")
run("settings integrations/invalid")
eq(page, "integrations", "unknown provider ignored")
ns.Options = nil
eq(run("get stock.reminder")[1], "stock.reminder = on", "stock.reminder defaults on")
eq(run("set stock.reminder off")[1], "stock.reminder = off", "stock.reminder set")
eq(p.stockReminder, false, "the profile value changes")
eq(run("get stock.reminder")[1], "stock.reminder = off", "get reads back what set wrote")
run("set stock.reminder on"); eq(p.stockReminder, true, "and back on")
eq(run("set stock.reminder maybe")[1], "Wrong value. Use on or off.", "bad value rejected")
eq(run("set appearance.toast.scale 251")[1], "Wrong value. Use a whole number from 25 to 250.", "the values that fit")
eq(run("set toast")[1], "Wrong value. Use on or off.", "no value")
eq(run("get nosuch")[1], "Unknown setting. Type /kt get.", "unknown key")
eq(run("set nosuch 1")[1], "Unknown setting. Type /kt get.", "unknown key to write")
eq(#run("get"), 8, "get lists every setting")
eq(run("get")[8], "tooltip = on", "one line per setting, sorted")
eq(run("help appearance")[1]:find("stock.reminder (on|off)", 1, true) ~= nil, true, "help lists stock.reminder")
current = "Me - Realm"; eq(P.Scope(), "This character", "character scope")
-- Demos and live pickups use independent entries, queues and deduplication.
T.factory = function()
    return { Set = function() end, Place = function() end, SetAlpha = function() end, Show = function() end, Hide = function() end }
end
p.toast = true; T.Handle(12360, 2)
local live, seen = T.active[1], T.seen
eq(T.Demo(),false,"sample yields to live loot")
eq(#T.samples,0,"no sample obscures the live queue")
eq(T.active[1], live, "demo retains live entry")
eq(T.seen, seen, "demo retains dedup map")
T.Handle(12360, 3); eq(live.count, 5, "real loot combines only with live entry")
T.Tick(10); T.Demo(); T.Demo()
eq(#T.samples,3,"repeated samples replace one another")
eq(T.samples[1].count, 1, "sample count remains synthetic")
T.Tick(5); eq(#T.samples, 0, "samples expire")
H.load("Debug/Log.lua", ns)
ns.Log.failures = { { area = "test", message = "x" } }; ns.Log.Clear()
eq(#ns.addon.db.global.log, 0, "clear diagnostics")
eq(p.toast, true, "clear retains gameplay settings")
eq(p.toastTextOpacity, 0.2, "clear retains appearance")
-- UI and CLI share the same registry, normalization and refresh.
H.load("Options/Options.lua", ns)
local notices = 0
ns.Options.NotifyChange = function() notices = notices + 1 end
run("set toast off")
eq(ns.Options.Home(1).args.toast.get(), false, "CLI updates UI getter")
ns.Options.Home(1).args.toast.set(nil, true)
eq(run("get toast")[1], "toast = on", "UI writes the CLI value")
eq(notices, 2, "both setters notify open UI")
eq(ns.Options.Appearance(4).args.scale, nil, "Shared notices owns the size")
-- A missing confirmation cannot clear records. Only an accepted current answer can.
H.load("Core/Adapter.lua", ns)
ns.Adapter.env = {}
ns.addon.db.global.log = { "keep" }
eq(ns.Adapter.ConfirmClearLog(ns.Log.Clear),false,"no fallback confirmation")
local request
ns.Libraries={Has=function() return true end,Colored=function(o) return o end,Call=function()
    return {Open=function(o) request=o;return true end}
end}
ns.Adapter.ConfirmClearLog(ns.Log.Clear)
eq(#ns.addon.db.global.log, 1, "requesting confirmation leaves log intact")
ns.addon.db.global.log[2]="new line"
request.confirm()
eq(#ns.addon.db.global.log, 2, "stale approval ignored")
ns.Adapter.ConfirmClearLog(ns.Log.Clear)
request.confirm()
ns.Libraries=nil
eq(#ns.addon.db.global.log, 0, "explicit accept clears log")
eq(p.toastTextOpacity, 0.2, "confirmation never clears settings")
-- Render contract with actual drawing code and measured synthetic text heights.
local made = {}
local function node(kind)
    local n = { kind = kind, scripts = {} }; made[#made + 1] = n
    function n:SetSize(w, h) self.width, self.height = w, h end
    function n:SetWidth(w) self.width = w end
    function n:SetHeight(h) self.height = h end
    function n:GetHeight() return self.height end
    function n:SetAlpha(a) self.alpha = a end
    function n:SetScale(v) self.scale = v end
    function n:SetText(v) self.text = v end
    function n:SetTexture(v) self.texture = v end
    function n:SetColorTexture(r, g, b, a) self.r, self.g, self.b, self.a = r, g, b, a end
    function n:GetStringHeight() return math.ceil(#(self.text or "") / 30) * 12 end
    function n:SetScript(k, fn) self.scripts[k] = fn end
    function n:SetPoint(point, parent, relative, x, y) self.point, self.x, self.y = point, x, y end
    function n:GetPoint() return self.point, nil, self.point, self.x, self.y end
    function n:SetShown(value) self.shown=value end
    function n:SetFontObject() end
    function n:Show() self.shown = true end
    function n:Hide() self.shown = false end
    function n:IsShown() return self.shown end
    function n:CreateTexture() return node("texture") end
    function n:CreateFontString() return node("font") end
    for _, k in ipairs({ "SetFrameStrata", "SetAllPoints", "SetTexCoord", "SetJustifyH", "SetWordWrap", "SetTextColor",
        "ClearAllPoints", "EnableMouse", "SetMovable", "SetClampedToScreen", "RegisterForDrag", "StartMoving", "StopMovingOrSizing", "EnableKeyboard", "SetPropagateKeyboardInput" }) do
        n[k] = function() end
    end
    return n
end
H.load("Libs/LibStub/LibStub.lua", ns)
H.load("Libs/LibThatThat-1.0/LibThatThat-1.0.lua", ns)
H.load("Core/Libraries.lua", ns)
ns.Adapter.env = { CreateFrame = function(kind) return node(kind) end, UIParent = {} }
CreateFrame = ns.Adapter.env.CreateFrame
H.load("UI/Toast.lua", ns); T = ns.Toast
p.toastBackgroundOpacity, p.toastTextOpacity, p.toastIconOpacity, p.toastScale = 0, 0.8, 0.2, 1.5
local f = T.factory()
f:Set(nil, string.rep("Long localized title ", 8), string.rep("Endgame recommendation ", 10), p.colors.endgame)
eq(made[1].height > 40, true, "long copy grows frame")
eq(made[3].shown, false, "zero background alpha")
eq(made[4].shown, false, "zero accent alpha")
eq(made[5].alpha, 0.2, "changing text leaves icon opacity alone")
eq(made[5].texture, 134400, "missing icon fallback")
eq(made[6].alpha, 0.8, "new title follows independent ink")
eq(made[1].scale, 1.5, "scale applies to frame")
p.toastBackgroundOpacity = 1; p.toastTextOpacity = 0.25
f:Set(nil, "Item", "Reason", p.colors.endgame)
f:SetAlpha(0.5)
eq(made[1].alpha, 0.5, "lifetime fade is separate")
eq(made[3].alpha, 1, "background refresh applies")
eq(made[6].alpha, 0.25, "existing text refresh applies")
local panel = #made
local shared = T.factory()
p.toastBackgroundOpacity = 0
shared:Set(1, "Item", "Reason", p.colors.endgame)
eq(made[panel + 3].shown, false, "zero hides shared fill")
eq(made[panel + 4].shown, false, "zero hides shared stripe")
eq(made[panel + 5].width, 28, "compact icon")
eq(made[panel + 5].alpha, 0.2, "shared layer preserves icon opacity")
p.toastBackgroundOpacity = 0.8
shared:Set(1,"Item","Reason",p.colors.endgame)
shared:SetAlpha(1)
eq(made[panel + 3].shown, true, "restored fill")
eq(made[panel + 3].alpha, 0.8, "independent background")
H.done()
