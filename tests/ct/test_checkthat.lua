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
