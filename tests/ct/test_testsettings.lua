-- Test settings and the CheckThat run hook (spec test-settings; the integration contract's rule "Test settings
-- never outlive a run", doc 6). KeepThatDB.profiles.Default is the player's own settings; "KeepThat Test" is
-- the profile test settings use; KeepThatDB.char[key].testSettings is the run marker.
local ct = ...

local KEY, TEST = "Tester - Realm", "KeepThat Test"

-- The player's settings, not the defaults, in the form AceDB saves them: only the values that differ from
-- the defaults. Every key Presentation.Migrate would add is present.
local function own()
    return { tooltip = false, toast = true, debug = true,
        toastPosition = { point = "BOTTOM", x = 12, y = 200 },
        toastBackgroundOpacity = 0.5, toastTextOpacity = 0.8,
        locations = { bank = false }, theme = "black" }
end

-- A profile as AceDB writes it at logout: AceDB copies the defaults into the active profile and drops the
-- values equal to them when it saves, so the whole table is compared in that form.
local function saved(t, defaults)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do
        local d = defaults and defaults[k]
        if type(v) == "table" then
            local sub = saved(v, type(d) == "table" and d or nil)
            if next(sub) ~= nil then out[k] = sub end
        elseif v ~= d then
            out[k] = v
        end
    end
    return out
end

-- What a run that ended while KeepThat was off leaves behind: this character on the test profile, with a
-- marker naming the player's profile and the run (nil for test settings turned on by hand).
local function left(run)
    return { KeepThatDB = {
        profileKeys = { [KEY] = TEST },
        profiles = { Default = own(), [TEST] = { mask = true, leveling = true, tooltip = true, debug = true } },
        char = { [KEY] = { testSettings = { profile = "Default", runId = run } } },
    } }
end

local function mine() return { KeepThatDB = { profiles = { Default = own() } } } end

local function back(ctx)
    ctx.same(saved(KeepThatDB.profiles.Default, ctx.ns.defaults.profile), own(), "the player's own settings")
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), "Default", "the player's profile is active")
    ctx.eq(KeepThatDB.profiles[TEST], nil, "the test profile is gone")
    local char = KeepThatDB.char and KeepThatDB.char[KEY]
    ctx.eq(char and char.testSettings, nil, "no run marker")
end

local function marker() return KeepThatDB.char[KEY].testSettings end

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
    local before = logged("[checkthat] run hook registered")
    ctx.ok(before >= 1, "run hook line at the first login")
    ctx.reload()
    ctx.eq(logged("[checkthat] run hook registered"), before + 1, "one run hook line for each login")
    ctx.run("start", { plan = "Test plan", runId = "r1" })
    ctx.eq(logged("[testsettings] on: run r1"), 1, "on line")
    ctx.reload()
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
