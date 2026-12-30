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
    ctx.advance(0.1) -- shared notices report on the next update
    ctx.same(ctx.reports(), { "[KeepThat] toast.seq=1" }, "first toast")
    ctx.ns.Toast.OnLoot("You receive loot: |cffffffff|Hitem:12359::::::::60:::::|h[Thorium Bar]|h|r.")
    ctx.advance(0.1)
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

ct.test("a login writes a line that differs every time", {
    savedVariables = { KeepThatDB = { profiles = { Default = { debug = true } } } },
    mocks = { GetServerTime = { returns = { 1764100000 } } },
}, function(ctx)
    local function logins()
        local lines, sessions = {}, {}
        for _, line in ipairs(KeepThatDB.global.log or {}) do
            if line:find("[core] login", 1, true) then
                lines[#lines + 1] = line
                sessions[#sessions + 1] = line:match("^%d%d:%d%d:%d%d %[KeepThat%] %[DEBUG%] %[core%] login %d+%.%d+%.%d+ %a+ session=(%d+)$") or "bad format: " .. line
            end
        end
        return lines, sessions
    end
    local before, sessions = logins()
    ctx.same(sessions, { "1764100000" }, "the first login writes its session")
    ctx.mock("GetServerTime", { returns = { 1764100060 } })
    ctx.reload()
    local after
    after, sessions = logins()
    ctx.same(sessions, { "1764100000", "1764100060" }, "the reload adds one line with the new session")
    ctx.eq(after[1], before[1], "the first line stays")
end)
