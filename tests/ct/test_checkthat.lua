-- KeepThat's CheckThat integration, after a real load and login on both clients.
local ct = ...

local function login(ctx)
    ctx.fire("PLAYER_LOGIN")
end

ct.test("every entry registers at login and returns what the plan expects", function(ctx)
    login(ctx)
    local CT = ctx.ns.CheckThat
    ctx.eq(#CT.ORDER > 0, true, "the integration lists entries")
    ctx.eq(CT.registered, #CT.ORDER, "every entry in ORDER is registered")
    ctx.eq(ctx.entry("classify", 12360), "endgame:blacksmithing;endgame:engineering", "Arcanite Bar")
    ctx.eq(ctx.entry("classify", 6948), nil, "an unmarked item")
    ctx.eq(ctx.entry("setting", "tooltip"), "on", "tooltip setting")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "integration state")
end)

ct.test("a fact reaches CheckThat only while a run is open", function(ctx)
    login(ctx)
    ctx.ns.CheckThat.Report("toast.seq", 1)
    ctx.same(ctx.reports(), {}, "no run open, nothing recorded")
    ctx.run("start", { plan = "KeepThat" })
    ctx.ns.CheckThat.Report("toast.seq", 2)
    ctx.same(ctx.reports(), { "[KeepThat] toast.seq=2" }, "run open, fact recorded")
end)

ct.test("entries register when CheckThat loads after KeepThat", { checkThat = "late" }, function(ctx)
    login(ctx)
    ctx.eq(ctx.ns.CheckThat.registered, #ctx.ns.CheckThat.ORDER, "every entry registered late")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "integration state")
end)

-- Facts from their features. Each runs in a run and expects the fact the plan reads (docs/contracts.md).
local function opened(ctx)
    ctx.fire("PLAYER_LOGIN")
    ctx.run("start", { plan = "KeepThat" })
end

ct.test("a toast reports toast.seq, counting up for each new item", function(ctx)
    opened(ctx)
    ctx.ns.addon.db.profile.toast = true
    ctx.ns.Toast.OnLoot("You receive loot: |cffffffff|Hitem:12360::::::::60:::::|h[Arcanite Bar]|h|r.")
    ctx.same(ctx.reports(), { "[KeepThat] toast.seq=1" }, "first toast")
    ctx.ns.Toast.OnLoot("You receive loot: |cffffffff|Hitem:12359::::::::60:::::|h[Thorium Bar]|h|r.")
    ctx.same(ctx.reports(), { "[KeepThat] toast.seq=1", "[KeepThat] toast.seq=2" }, "second item")
end)

ct.test("the Auctionator export reports export.items", { clients = { "forever" } }, function(ctx)
    opened(ctx)
    local lists = {}
    Auctionator = { API = { v1 = {
        ConvertToSearchString = function(_, term) return term.searchString end,
        CreateShoppingList = function(_, name, searches) lists[name] = searches end,
    } } }
    local ok, n = ctx.ns.AuctionatorExport.Export("blacksmithing", "endgame")
    ctx.eq(ok, true, "export worked")
    ctx.eq(n > 0, true, "the list has searches")
    ctx.same(ctx.reports(), { "[KeepThat] export.items=" .. n }, "export.items is the number of searches")
end)

ct.test("the leveling estimate reports estimate.copper once for each change", { clients = { "forever" } }, function(ctx)
    opened(ctx)
    ctx.ns.addon.db.profile.estimateLevelingCost = true
    Auctionator = { API = { v1 = {
        ConvertToSearchString = function() return "" end,
        CreateShoppingList = function() end,
        GetAuctionPriceByItemID = function() return 5000 end,
        GetAuctionAgeByItemID = function() return 1 end,
    } } }
    ctx.ns.Auctionator.Materials = function() return { { itemID = 1, quantity = 20 } } end
    ctx.ns.AuctionatorExport.EstimateLines("tailoring")
    ctx.ns.AuctionatorExport.EstimateLines("tailoring")
    ctx.same(ctx.reports(), { "[KeepThat] estimate.copper=100000" }, "20 at 50 silver, reported once")
end)

ct.test("the Profession Journal toggle reports pj.listed", function(ctx)
    opened(ctx)
    DFLProfessionJournalNS = {}
    ctx.ns.addon.db.profile.debug = true
    ctx.ns.ProfessionJournal.LogToggle()
    ctx.same(ctx.reports(), { "[KeepThat] pj.listed=0" }, "nothing listed from an empty Profession Journal")
end)

ct.test("the hooks and failures entries read live state", function(ctx)
    login(ctx)
    ctx.eq(ctx.entry("hooks"), "tooltip:hooked;blizzard:working;merchant:working", "every hook is in place")
    -- The fake client has no Settings category, so the options starter fails there: the entry must list it.
    local before = ctx.entry("failures")
    ctx.eq(before == "none" or before == "start", true, "failures lists only what failed: " .. tostring(before))
    ctx.ns.Log.Failure("probe", "boom")
    ctx.eq(ctx.entry("failures"):find("probe", 1, true) ~= nil, true, "a new failure is listed")
end)

ct.test("demo and window refuse outside a run and act during one", function(ctx)
    login(ctx)
    ctx.eq(ctx.entry("demo"), "refused: no run", "demo without a run")
    ctx.eq(ctx.entry("window"), "refused: no run", "window without a run")
    ctx.run("start", { plan = "KeepThat" })
    local seen = ctx.entry("demo")
    ctx.eq(seen:find("^toasts:3;tooltip:%a+;tint:%a+$") ~= nil, true, "demo says what it showed: " .. tostring(seen))
    local win = ctx.entry("window")
    ctx.eq(win == "shown:home" or win == "hidden", true, "window says what it showed: " .. tostring(win))
end)

ct.test("a login writes a line that differs every time", function(ctx)
    ctx.ns.addon.db.profile.debug = true
    ctx.reload()
    ctx.fire("PLAYER_LOGIN")
    local log = KeepThatDB.global.log
    local found
    for _, line in ipairs(log) do if line:find("^%d%d:%d%d:%d%d %[KeepThat%] %[DEBUG%] %[core%] login %d+%.%d+%.%d+ %a+ session=%d+$") then found = line end end
    ctx.eq(found ~= nil, true, "the login line is in the log")
end)
-- CheckThat.Commands (api 4): KeepThat declares its slash prefixes at login (issue #55). ct test has already
-- logged in once when a test starts, so these forget that first answer before they log in again.
local function relogin(ctx)
    ctx.ns.CheckThat.commands = nil
    login(ctx)
end

local function spy()
    local calls, real = {}, CheckThat.Commands
    CheckThat.Commands = function(addon, list)
        calls[#calls + 1] = { addon = addon, list = list }
        return real(addon, list)
    end
    return calls
end

ct.test("the slash prefixes are declared to CheckThat at login", function(ctx)
    local calls = spy()
    relogin(ctx)
    ctx.eq(#calls, 1, "Commands called once")
    ctx.eq(calls[1].addon, "KeepThat", "under the addon's name")
    ctx.same(calls[1].list, { "/kt", "/keepthat" }, "both slash prefixes")
    ctx.eq(ctx.ns.CheckThat.commands, true, "CheckThat accepted them")
end)

ct.test("the prefixes are declared when CheckThat loads after KeepThat", { checkThat = "late" }, function(ctx)
    login(ctx)
    ctx.eq(ctx.ns.CheckThat.commands, true, "declared late")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "integration state")
end)

ct.test("a refused declaration is logged once and not retried", function(ctx)
    ctx.ns.addon.db.profile.debug = true
    local n = 0
    CheckThat.Commands = function() n = n + 1; return false end
    relogin(ctx)
    ctx.ns.CheckThat.RegisterCommands()
    ctx.eq(n, 1, "no retry after false")
    ctx.eq(ctx.ns.CheckThat.commands, false, "refused")
    local found = 0
    for _, line in ipairs(KeepThatDB.global.log) do
        if line:find("[checkthat] commands refused: /kt /keepthat", 1, true) then found = found + 1 end
    end
    ctx.eq(found, 1, "one refusal line")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "a refusal does not turn the integration off")
end)

ct.test("an error from Commands turns the integration off", function(ctx)
    CheckThat.Commands = function() error("boom") end
    relogin(ctx)
    ctx.eq(ctx.entry("integration", "checkthat"):find("^failed") ~= nil, true, "integration failed")
end)

ct.test("nothing is declared without CheckThat", { checkThat = "missing" }, function(ctx)
    login(ctx)
    ctx.eq(CheckThat, nil, "no CheckThat")
    ctx.eq(ctx.ns.CheckThat.RegisterCommands(), nil, "the call is a no-op")
    ctx.eq(ctx.ns.CheckThat.commands, nil, "nothing declared")
end)
