-- Saved variables and checks that test_testsettings.lua and test_testsettings_commands.lua share.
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

return { KEY = KEY, TEST = TEST, own = own, saved = saved, left = left, mine = mine, back = back, marker = marker }
