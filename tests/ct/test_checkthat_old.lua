-- KeepThat against a CheckThat of API level 1: Report exists, Entry, OnRun, ActiveRun and Commands do not.
local ct = ...

ct.test("loads with no Entry and still reports through Report", { checkThat = { api = 1 } }, function(ctx)
    ctx.eq(CheckThat.API_VERSION, 1, "old API level")
    ctx.eq(CheckThat.Entry, nil, "Entry absent")
    ctx.eq(type(CheckThat.Report), "function", "Report present")
    ctx.eq(ctx.ns.CheckThat.Detect(), true, "integration detects CheckThat")
    ctx.eq(ctx.ns.CheckThat.RegisterEntries(), 0, "no entries stored without Entry")
    ctx.run("start", { plan = "Old" })
    ctx.ns.CheckThat.Report("toast.seq", 1)
    ctx.same(ctx.reports(), { "[KeepThat] toast.seq=1" }, "fact reached Report")
end)
