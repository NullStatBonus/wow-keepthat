-- Test settings and the CheckThat run hook (spec test-settings; the integration contract's rule "Test settings
-- never outlive a run", doc 6). KeepThatDB.profiles.Default is the player's own settings; "KeepThat Test" is
-- the profile test settings use; KeepThatDB.char[key].testSettings is the run marker.
local ct = ...

local fixture = require("testsettings_fixture")
local TEST, own, saved, left, mine, back, marker = fixture.TEST, fixture.own, fixture.saved, fixture.left, fixture.mine, fixture.back, fixture.marker

for _, reason in ipairs({ "ended", "replaced", "deleted" }) do
    ct.test("the run end gives the player's settings back: " .. reason, { savedVariables = mine() }, function(ctx)
        ctx.run("start", { plan = "Test plan", runId = "r1" })
        ctx.ok(marker(), "test settings on")
        ctx.eq(marker().runId, "r1", "marked with the run")
        ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), TEST, "the test profile is active")
        ctx.ns.addon.db.profile.tooltip = false -- a change during the run is dropped
        ctx.ns.addon.db.profile.toastPosition = { point = "TOP", x = 1, y = 2 }
        ctx.reload() -- CheckThat sends start again: the copy put aside stays the player's
        ctx.eq(marker().runId, "r1", "still the same run after the reload")
        ctx.eq(ctx.ns.addon.db.profile.tooltip, false, "the run's own change lasts until the run ends")
        ctx.run("end", { reason = reason })
        back(ctx)
    end)
end

ct.test("test settings are the defaults with the mask and leveling marks on, and the player's debug log", { savedVariables = mine() }, function(ctx)
    ctx.run("start", { plan = "Test plan" })
    local p = ctx.ns.addon.db.profile
    ctx.eq(p.mask, true, "icon mask on")
    ctx.eq(p.leveling, true, "leveling marks on")
    ctx.eq(p.debug, true, "debug log as the player had it")
    ctx.eq(p.tooltip, true, "tooltip at its default")
    ctx.eq(p.toast, false, "toast at its default")
    ctx.same(p.toastPosition, { point = "TOP", x = 0, y = -140 }, "toast anchor at its default")
    ctx.same(p.locations, { bags = true, bank = true, merchant = true }, "Show marks in at its defaults")
end)

ct.test("a new run while test settings are on starts fresh and keeps the player's copy", { savedVariables = mine() }, function(ctx)
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.ns.addon.db.profile.tooltip = false
    ctx.run("start", { plan = "Test plan", runId = "r2" })
    ctx.eq(marker().runId, "r2", "marked with the new run")
    ctx.eq(ctx.ns.addon.db.profile.tooltip, true, "the first run's change is gone")
    ctx.run("end", { reason = "ended" })
    back(ctx)
end)

ct.test("recorded data stays through a run", { savedVariables = mine() }, function(ctx)
    KeepThatDB.global = KeepThatDB.global or {}
    KeepThatDB.global.stock = { marker = 1 }
    ctx.run("start", { plan = "Test plan" })
    ctx.run("end", { reason = "ended" })
    ctx.same(KeepThatDB.global.stock, { marker = 1 }, "stock kept")
end)

ct.test("a login with no run open gives back what a run left", { savedVariables = left("r1") }, function(ctx)
    back(ctx)
end)

ct.test("a login without CheckThat gives back what a run left", { checkThat = "missing", savedVariables = left("r1") }, function(ctx)
    back(ctx)
end)

ct.test("a CheckThat without the run hook gives back what a run left", { checkThat = { api = 2 }, savedVariables = left("r1") }, function(ctx)
    ctx.eq(CheckThat.OnRun, nil, "OnRun absent")
    back(ctx)
end)

ct.test("test settings turned on by hand stay on", { checkThat = "missing", savedVariables = left(nil) }, function(ctx)
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), TEST, "the test profile is still active")
    ctx.eq(ctx.ns.addon.db.profile.mask, true, "test settings kept")
    ctx.same(saved(KeepThatDB.profiles.Default, ctx.ns.defaults.profile), own(), "the player's own settings are untouched")
end)

ct.test("test settings turned on by hand stay on at a login with CheckThat and no run", { savedVariables = left(nil) }, function(ctx)
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), TEST, "the test profile is still active")
end)

ct.test("a run open at login keeps its test settings", { savedVariables = left("r1") }, function(ctx)
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.eq(ctx.ns.addon.db.profile.tooltip, true, "the left test settings")
    ctx.ns.addon.db.profile.tooltip = false
    ctx.reload()
    ctx.eq(ctx.ns.addon.db.profile.tooltip, false, "the open run's test settings were not reset at login")
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), TEST, "the test profile is still active")
    ctx.eq(marker().runId, "r1", "same run")
    ctx.same(saved(KeepThatDB.profiles.Default, ctx.ns.defaults.profile), own(), "the player's own settings are untouched")
end)
