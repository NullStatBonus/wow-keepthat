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
