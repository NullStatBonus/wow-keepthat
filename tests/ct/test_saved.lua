-- Saved settings through a real load, logout and reload.
local ct = ...

ct.test("a changed setting survives a reload", function(ctx)
    local value = not ctx.ns.defaults.profile.tooltip
    ctx.ns.addon.db.profile.tooltip = value
    ctx.reload()
    ctx.eq(ctx.ns.addon.db.profile.tooltip, value, "tooltip setting")
end)

ct.test("a new player, a new profile and a reset start with the Classic theme", function(ctx)
    ctx.eq(ctx.ns.Libraries.Themes().Selected(), "classic")
    ctx.reload()
    local db = ctx.ns.addon.db
    ctx.eq(db.profile.theme, "classic", "after a reload")
    db:SetProfile("Second")
    ctx.eq(db.profile.theme, "classic", "a new profile")
    db.profile.theme = "black"
    db:ResetProfile()
    ctx.eq(db.profile.theme, "classic", "a reset")
end)

ct.test("a player from before the themes keeps the black windows in every profile", {
    savedVariables = { KeepThatDB = { profiles = { Default = {}, Craft = { toast = true }, Mine = { theme = "frostguard" } } } },
}, function(ctx)
    local db = ctx.ns.addon.db
    for name, theme in pairs({ Default = "black", Craft = "black", Mine = "frostguard" }) do
        db:SetProfile(name)
        ctx.eq(ctx.ns.Libraries.Themes().Selected(), theme, name)
    end
    db:SetProfile("Default")
    db:ResetProfile()
    ctx.eq(db.profile.theme, "classic", "a reset gives the new start look")
    ctx.reload()
    ctx.eq(ctx.ns.addon.db.profile.theme, "classic", "and stays")
end)

ct.test("a newer stock store stays untouched", {
    savedVariables={KeepThatDB={global={stock={version=99,extra="preserve"}}}}
}, function(ctx)
    ctx.reload()
    ctx.same(ctx.ns.addon.db.global.stock,{version=99,extra="preserve"})
end)
