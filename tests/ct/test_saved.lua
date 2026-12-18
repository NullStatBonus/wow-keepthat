-- Saved settings through a real load, logout and reload, and the character key of each client.
-- The migration's guards and failure paths are unit tests in tests/test_profilekey.lua.
local ct = ...

local OLD, NEW = "Tester - Realm", "Tester Smith"

-- WoW Forever has regional unique names, so AceDB's character key is "Name Surname" (docs/contracts.md, "AceDB
-- character keys"). Real saves prove the shape of both values; CTProbe cannot record them (one holds a name).
local function forever(saved, surname)
    return {
        clients = { "forever" },
        savedVariables = saved and { KeepThatDB = saved } or nil,
        mocks = {
            RegionalUniqueNamesEnabled = { returns = { true } },
            UnitNameUnmodified = { returns = { "Tester", surname or "Smith" } },
        },
    }
end

-- A 0.4.2 save: Tester chose its own profile, named after the old key; Alt is on the shared settings.
local function oldSave()
    return {
        profileKeys = { [OLD] = OLD, ["Alt - Realm"] = "Default" },
        profiles = { [OLD] = { toastScale = 1.5, toast = true }, Default = { toast = false } },
    }
end

ct.test("a changed setting survives a reload", function(ctx)
    local value = not ctx.ns.defaults.profile.tooltip
    ctx.ns.addon.db.profile.tooltip = value
    ctx.reload()
    ctx.eq(ctx.ns.addon.db.profile.tooltip, value, "tooltip setting")
end)

ct.test("an older save with one toast opacity keeps it for the background and the text", {
    savedVariables = { KeepThatDB = { profiles = { Default = { toastOpacity = 0.5 } } } },
}, function(ctx)
    local p = ctx.ns.addon.db.profile
    ctx.eq(p.toastBackgroundOpacity, 0.5, "background")
    ctx.eq(p.toastTextOpacity, 0.5, "text")
    ctx.reload()
    ctx.eq(ctx.ns.addon.db.profile.toastTextOpacity, 0.5, "text after a reload")
end)

ct.test("Classic Era keeps the character key and the saved profiles", { clients = { "era" }, savedVariables = { KeepThatDB = oldSave() } }, function(ctx)
    local db = ctx.ns.addon.db
    ctx.eq(db.keys.char, OLD, "character key")
    ctx.eq(db:GetCurrentProfile(), OLD, "the profile choice stays")
    ctx.eq(db.profile.toastScale, 1.5, "with its values")
    ctx.eq(KeepThatDB.profileKeys[OLD], OLD, "the saved choice is untouched")
    ctx.eq(KeepThatDB.profiles[NEW], nil, "nothing was renamed")
end)

ct.test("Forever moves an old profile to the new character name, once", forever(oldSave()), function(ctx)
    local db = ctx.ns.addon.db
    ctx.eq(db.keys.char, NEW, "character key")
    ctx.eq(db:GetCurrentProfile(), NEW, "the profile has the new name")
    ctx.eq(db.profile.toastScale, 1.5, "with its values")
    ctx.eq(KeepThatDB.profiles[OLD], nil, "the old name is gone")
    ctx.eq(KeepThatDB.profileKeys[OLD], nil, "and the old choice")
    ctx.reload()
    db = ctx.ns.addon.db
    ctx.eq(db:GetCurrentProfile(), NEW, "a second load changes nothing")
    ctx.eq(db.profile.toastScale, 1.5, "and keeps the values")
    -- Another character that used the shared settings still does.
    ctx.mock("UnitNameUnmodified", { returns = { "Alt", "Smith" } })
    ctx.reload({ character = { name = "Alt" } })
    ctx.eq(ctx.ns.addon.db.keys.char, "Alt Smith", "the alt's key")
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), "Default", "the alt stays on the shared settings")
    ctx.mock("UnitNameUnmodified", { returns = { "Tester", "Smith" } })
    ctx.reload({ character = { name = "Tester" } })
    db = ctx.ns.addon.db
    -- Off and on again: the same settings come back, also across a reload.
    db:SetProfile("Default")
    ctx.reload()
    db = ctx.ns.addon.db
    ctx.eq(db:GetCurrentProfile(), "Default", "stays on the shared settings")
    db:SetProfile(db.keys.char)
    ctx.eq(db.profile.toastScale, 1.5, "its own settings are still there")
end)

ct.test("Forever keeps a choice already made under the new name", forever({
    profileKeys = { [OLD] = OLD, [NEW] = NEW },
    profiles = { [OLD] = { toastScale = 1.5 }, [NEW] = { toastScale = 0.7 } },
}), function(ctx)
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), NEW, "current profile")
    ctx.eq(ctx.ns.addon.db.profile.toastScale, 0.7, "its own values")
    ctx.eq(KeepThatDB.profiles[OLD].toastScale, 1.5, "the old profile is left as it is")
end)

ct.test("Forever moves the old profile of a character on the shared settings without switching it", forever({
    profileKeys = { [NEW] = "Default" }, profiles = { [OLD] = { toastScale = 1.5 }, Default = {} },
}), function(ctx)
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), "Default", "stays on the shared settings")
    ctx.eq(KeepThatDB.profiles[OLD], nil, "old name gone")
    ctx.eq(KeepThatDB.profiles[NEW].toastScale, 1.5, "moved to the new name")
end)

-- Two Forever characters with one first name on one realm shared the old key; the profile is Smith's.
ct.test("Forever does not hand one character's profile to another with the same first name", forever({
    profileKeys = { [NEW] = OLD }, profiles = { [OLD] = { toastScale = 1.5 } },
}, "Jones"), function(ctx)
    ctx.eq(ctx.ns.addon.db.keys.char, "Tester Jones", "Jones logs in first")
    ctx.eq(KeepThatDB.profiles["Tester Jones"], nil, "Smith's profile was not handed over")
    ctx.mock("UnitNameUnmodified", { returns = { "Tester", "Smith" } })
    ctx.reload()
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), NEW, "Smith's own login renames it")
    ctx.eq(ctx.ns.addon.db.profile.toastScale, 1.5, "with its settings")
end)

ct.test("an invalid saved profile name leaves the shared settings and is recorded", forever({
    profileKeys = { [OLD] = "   " }, profiles = { ["   "] = { toastScale = 2 }, Default = {} },
}), function(ctx)
    ctx.eq(ctx.ns.addon.db:GetCurrentProfile(), "Default", "shared settings")
    local found
    for _, f in ipairs(ctx.ns.Log.failures) do found = found or f.area == "profile" end
    ctx.ok(found, "the failure is in the log")
end)

-- Synthetic account saves. Legacy opacity zero and saved false values must survive Ace defaults.
for _, version in ipairs({"0.7.3", "0.10.0"}) do
    local legacy = version == "0.7.3"
    local profile = {
        endgame = false, leveling = true, tooltip = false, toast = true,
        disabled = {leveling = {[14047] = true}}, integrations = {auctionator = false},
        colors = {endgame = {r=0, g=0.5, b=1}}, toastPosition = {point="CENTER",x=0,y=15},
        toastOpacity = 0,
    }
    if not legacy then
        profile.toastTextOpacity, profile.toastIconOpacity, profile.materialView = 0.35, 0, "gallery"
    end
    local saved = {profiles={Default=profile, Craft={endgame=true, leveling=false}},
        global={stock={version=1,realms={Other={Alliance={Alt={seen=4102444800,bags={[14047]=17}}}}}}}}
    ct.test(version .. " upgrades preserve marks, stock and presentation twice", {
        savedVariables={KeepThatDB=saved}
    },function(ctx)
        for pass=1,3 do
            local db=ctx.ns.addon.db
            local p=db.profile
            ctx.eq(p.tooltip,false)
            ctx.eq(p.toast,true)
            ctx.eq(p.endgame,false)
            ctx.eq(p.leveling,true)
            ctx.eq(p.disabled.leveling[14047],true)
            ctx.eq(p.integrations.auctionator,false)
            ctx.eq(p.colors.endgame.r,0)
            ctx.eq(p.toastPosition.y,15)
            ctx.eq(p.toastBackgroundOpacity,0)
            ctx.eq(p.toastTextOpacity,legacy and 0 or 0.35)
            ctx.eq(ctx.ns.Presentation.Value("appearance.toast.icon-opacity"),"0")
            ctx.eq(p.materialView or "tree", legacy and "tree" or "gallery")
            ctx.eq(db.global.stock.realms.Other.Alliance.Alt.bags[14047],17)
            db:SetProfile("Craft")
            ctx.eq(db.profile.endgame,true)
            db:SetProfile("Default")
            if pass < 3 then ctx.reload() end
        end
    end)
end

ct.test("a newer stock store stays untouched", {
    savedVariables={KeepThatDB={global={stock={version=99,extra="preserve"}}}}
}, function(ctx)
    ctx.reload()
    ctx.same(ctx.ns.addon.db.global.stock,{version=99,extra="preserve"})
end)
