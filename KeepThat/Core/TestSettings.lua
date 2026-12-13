-- Test settings (spec test-settings; design D1 to D6). On: this character switches to the profile
-- "KeepThat Test", made from the defaults with the icon mask and leveling marks on and the player's debug
-- log setting. Off: back to the player's own profile, and the test profile is deleted. The player's own
-- profile is never written while test settings are on, so it is the copy put aside: what changed during a
-- run is in the test profile and goes with it. Recorded data (db.global: log, stock, recipes) is not a
-- setting and is never touched.
--
-- The marker, db.char.testSettings = { profile = <the player's profile>, runId = <run or nil> }, is per
-- character, as CheckThat runs are. A runId means a CheckThat run turned test settings on (or took over
-- test settings turned on by hand); without one, only /kt testsettings off turns them off.
-- Integrations/CheckThat.lua calls Enter and RunEnded from the run hook; this file makes no CheckThat call.
local _, ns = ...

local TS = { PROFILE = "KeepThat Test", AREA = "testsettings" }
ns.TestSettings = TS

local function db() return ns.addon and ns.addon.db end
local function log(message) if ns.Log then ns.Log.Record(TS.AREA, message) end end
local function fail(message) if ns.Log then ns.Log.Failure(TS.AREA, message) end end

function TS.Marker()
    local d = db()
    return d and d.char and d.char.testSettings or nil
end

-- "on" or "off", and the run id (nil when off or turned on by hand).
function TS.State()
    local m = TS.Marker()
    if not m then return "off" end
    return "on", m.runId
end

-- Closes what holds the old settings before a swap: the toast move mode (it would save its position into
-- the other profile) and the KeepThat window. Samples on screen are redrawn by refresh().
local function closeOpen()
    if ns.Toast and ns.Toast.CancelMove then pcall(ns.Toast.CancelMove) end
    if ns.Options and ns.Options.Close then pcall(ns.Options.Close) end
end

-- After a swap every setting changed at once: redraw what reads them (the toast anchor, marks, tooltips).
local function refresh()
    local d = db()
    if ns.Presentation then
        pcall(ns.Presentation.Migrate, d.profile)
        pcall(ns.Presentation.Refresh)
    end
    if ns.Overlay and ns.Overlay.Refresh then pcall(ns.Overlay.Refresh) end
end

-- A fresh test profile: drop any old one, switch to it, then set the test values.
local function useTestProfile(debug)
    local d = db()
    if d:GetCurrentProfile() == TS.PROFILE then d:ResetProfile(nil, true)
    else
        if d.profiles and d.profiles[TS.PROFILE] then d:DeleteProfile(TS.PROFILE, true) end
        d:SetProfile(TS.PROFILE)
    end
    local p = d.profile
    p.mask, p.leveling, p.debug = true, true, debug and true or false
end

local function enter(runId)
    local d = db()
    local m = TS.Marker()
    if m then
        if runId == nil then return "already" end
        if m.runId == runId then return "kept" end
        -- A new run, or a run taking over test settings turned on by hand: fresh test values.
        closeOpen()
        useTestProfile(d.profile.debug)
        m.runId = runId
        return "on"
    end
    local mine = d:GetCurrentProfile()
    local debug = d.profile.debug
    closeOpen()
    d.char.testSettings = { profile = mine, runId = runId }
    useTestProfile(debug)
    return "on"
end

-- Turns test settings on. runId: the CheckThat run, or nil by hand. Returns "on", "kept" (the same run
-- started again after a reload) or "already" (by hand while on), or nil after a failure.
function TS.Enter(runId)
    if not db() then return end
    local ok, result = pcall(enter, runId)
    if not ok then fail("swap: " .. tostring(result)); return end
    if result == "on" then refresh() end
    local who = runId and ("run " .. tostring(runId)) or "by hand"
    if result == "kept" then log(("on: %s, kept"):format(who))
    elseif result == "already" then log("on: already")
    else log("on: " .. who) end
    return result
end

local function leave()
    local d = db()
    local m = TS.Marker()
    if not m then return "already" end
    closeOpen()
    local mine = type(m.profile) == "string" and m.profile or "Default"
    d:SetProfile(mine)
    if d.profiles and d.profiles[TS.PROFILE] then d:DeleteProfile(TS.PROFILE, true) end
    d.char.testSettings = nil
    return "off"
end

-- Gives the player's own settings back. reason: "hand", "login", or the run's end reason. Returns "off",
-- "already" or nil after a failure.
function TS.Leave(reason)
    if not db() then return end
    local ok, result = pcall(leave)
    if not ok then fail("restore: " .. tostring(result)); return end
    if result == "off" then refresh(); log("off: " .. tostring(reason)) else log("off: already") end
    return result
end

-- A run ended: gives the player's settings back only when a run turned test settings on.
function TS.RunEnded(reason)
    local m = TS.Marker()
    if m and m.runId ~= nil then return TS.Leave(reason or "ended") end
end

-- At login: test settings a run left behind are given back unless that run is still open. runOpen is
-- true only when CheckThat has ActiveRun and it names an open run of KeepThat.
function TS.LoginCleanup(runOpen)
    local m = TS.Marker()
    if m and m.runId ~= nil and not runOpen then return TS.Leave("login") end
end

ns.Start(function(addon)
    local target = addon
    if type(addon.NewModule) == "function" then
        local ok, module = pcall(addon.NewModule, addon, "TestSettings", "AceEvent-3.0")
        if ok and module then target = module end
    end
    local function atLogin()
        local CT = ns.CheckThat
        TS.LoginCleanup(CT and CT.RunOpen and CT.RunOpen() or false)
    end
    if ns.Adapter.LoggedIn and ns.Adapter.LoggedIn() then atLogin()
    elseif not ns.Listen(target, "PLAYER_LOGIN", atLogin) then atLogin() end
end)
