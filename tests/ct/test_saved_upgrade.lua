-- Saves of older versions through a real load, logout and reload.
local ct = ...

ct.test("an older save with one toast opacity keeps it for the background and the text", {
    savedVariables = { KeepThatDB = { profiles = { Default = { toastOpacity = 0.5 } } } },
}, function(ctx)
    local p = ctx.ns.addon.db.profile
    ctx.eq(p.toastBackgroundOpacity, 0.5, "background")
    ctx.eq(p.toastTextOpacity, 0.5, "text")
    ctx.reload()
    ctx.eq(ctx.ns.addon.db.profile.toastTextOpacity, 0.5, "text after a reload")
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
            ctx.eq(p.toastIconOpacity,not legacy and 0 or nil)
            local place=db.global.notices.scopes.Default
            ctx.eq(place.detached,nil,"a moved toast joins the shared stack")
            ctx.eq(place.own.point,"TOP","and its old place waits for its own group")
            ctx.eq(place.own.textOpacity,legacy and 0 or 0.35,"with its old look")
            ctx.eq(db.global.notices.scopes.Craft and db.global.notices.scopes.Craft.own,nil,"another profile does not inherit it")
            ctx.eq(p.materialView or "tree", legacy and "tree" or "gallery")
            ctx.eq(db.global.stock.realms.Other.Alliance.Alt.bags[14047],17)
            db:SetProfile("Craft")
            ctx.eq(db.profile.endgame,true)
            db:SetProfile("Default")
            if pass < 3 then ctx.reload() end
        end
    end)
end
