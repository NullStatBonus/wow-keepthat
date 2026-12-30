-- /kt testsettings, its log lines and its place in the debug report. Kept apart from test_testsettings.lua: on
-- Forever at offline level 11 both together need about 260 seconds, close to the 300 that ct test gives one file.
local ct = ...

local fixture = require("testsettings_fixture")
local TEST, mine, back, marker = fixture.TEST, fixture.mine, fixture.back, fixture.marker

---- /kt testsettings ----------------------------------------------------------------------------------

local function said(ctx) local s = ctx.said(); return s[#s] end

ct.test("/kt testsettings on and off", { savedVariables = mine() }, function(ctx)
    ctx.slash("/kt testsettings")
    ctx.ok(said(ctx):find("Test settings are off.", 1, true), "state off: " .. tostring(said(ctx)))
    ctx.slash("/kt testsettings on")
    ctx.ok(said(ctx):find("Test settings are on.", 1, true), "on: " .. tostring(said(ctx)))
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), TEST, "the test profile is active")
    ctx.eq(marker().runId, nil, "no run marker: turned on by hand")
    ctx.ns.addon.db.profile.tooltip = false
    ctx.slash("/kt testsettings on")
    ctx.ok(said(ctx):find("Test settings are already on.", 1, true), "already on: " .. tostring(said(ctx)))
    ctx.eq(ctx.ns.addon.db.profile.tooltip, false, "a second on does not start over")
    ctx.slash("/kt testsettings off")
    ctx.ok(said(ctx):find("Your own settings are back.", 1, true), "off: " .. tostring(said(ctx)))
    back(ctx)
    ctx.slash("/kt testsettings off")
    ctx.ok(said(ctx):find("Test settings are already off.", 1, true), "already off: " .. tostring(said(ctx)))
end)

ct.test("/kt testsettings with a wrong word shows its usage", function(ctx)
    ctx.slash("/kt testsettings maybe")
    ctx.ok(said(ctx):find("Usage: /kt testsettings on||off.", 1, true), "usage: " .. tostring(said(ctx)))
end)

ct.test("a run end does not turn off test settings turned on by hand after the run", { savedVariables = mine() }, function(ctx)
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.slash("/kt testsettings off")
    back(ctx)
    ctx.slash("/kt testsettings on")
    ctx.run("end", { reason = "ended" })
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), TEST, "the hand toggle stays on")
end)

ct.test("a run started over test settings turned on by hand gives the player's settings back at its end", { savedVariables = mine() }, function(ctx)
    ctx.slash("/kt testsettings on")
    ctx.ns.addon.db.profile.tooltip = false
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.eq(marker().runId, "r1", "the run takes the test settings over")
    ctx.eq(ctx.ns.addon.db.profile.tooltip, true, "the run starts from fresh test settings")
    ctx.run("end", { reason = "ended" })
    back(ctx)
end)

---- log lines -------------------------------------------------------------------------------------------

local function logged(prefix)
    local n = 0
    for _, line in ipairs(KeepThatDB.global.log or {}) do
        if line:gsub("^%d%d:%d%d:%d%d %[KeepThat%] %[DEBUG%] ", ""):sub(1, #prefix) == prefix then n = n + 1 end
    end
    return n
end

ct.test("each swap and restore writes one line, and the run hook line is written at login", { savedVariables = mine() }, function(ctx)
    ctx.eq(logged("[checkthat] run hook registered"), 1, "one run hook line at the first login")
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.eq(logged("[testsettings] on: run r1"), 1, "on line")
    ctx.reload()
    ctx.eq(logged("[checkthat] run hook registered"), 2, "one more run hook line at the reload")
    ctx.eq(logged("[testsettings] on: run r1, kept"), 1, "kept line after the reload")
    ctx.run("end", { reason = "replaced" })
    ctx.eq(logged("[testsettings] off: replaced"), 1, "off line")
end)

ct.test("a refused run hook is logged once", { savedVariables = mine() }, function(ctx)
    CheckThat.OnRun = function() return false end
    ctx.ns.CheckThat.runHook = nil
    ctx.ns.CheckThat.RegisterRunHook()
    ctx.ns.CheckThat.RegisterRunHook()
    ctx.eq(logged("[checkthat] run hook refused"), 1, "one refusal line")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "a refusal does not turn the integration off")
end)

ct.test("an error from OnRun turns the integration off", function(ctx)
    CheckThat.OnRun = function() error("boom") end
    ctx.ns.CheckThat.runHook = nil
    ctx.ns.CheckThat.RegisterRunHook()
    ctx.ok(ctx.entry("integration", "checkthat"):find("^failed"), "integration failed")
end)

ct.test("the debug report shows the test settings state", { savedVariables = mine() }, function(ctx)
    ctx.ok(ctx.ns.Log.Report():find("Test settings:\n  state = off\n  run = %(none%)"), "off in the report")
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.ok(ctx.ns.Log.Report():find("Test settings:\n  state = on\n  run = r1"), "on in the report")
end)
