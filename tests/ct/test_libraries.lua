-- covers: Core/Libraries.lua, Options/Options.lua
local ct = ...

ct.test("the settings card toggles and About rereads active library versions", function(ctx)
    local ns = ctx.ns
    local gui = LibStub("AceGUI-3.0")
    local home = ns.Options.Home(1).args
    ctx.eq(home.endgame.dialogControl, "KeepThatChoice")
    local card = gui:Create(home.endgame.dialogControl)
    card:SetLabel(string.rep("Lange Bezeichnung ", 4))
    card:SetDescription(string.rep("Beschreibung ", 5))
    card:SetWidth(300)
    card:SetValue(true)
    card.frame:GetScript("OnMouseUp")(card.frame)
    ctx.eq(card:GetValue(), false, "mouse release toggles the card")
    gui:Release(card)

    local about = ns.Options.About(6).args
    local report = ns.Log.Report()
    ctx.eq(#ns.LibThatThatPins, 11)
    for i, pin in ipairs(ns.LibThatThatPins) do
        local active, status = ns.Libraries.Row(pin)
        ctx.eq(active, pin.minor, pin.major)
        ctx.eq(status, "matching")
        ctx.ok(about["library" .. i].name():find(pin.major, 1, true))
        ctx.ok(report:find(pin.sha256, 1, true))
    end
    LibStub:NewLibrary("LibThatThat-1.0", 7)
    ctx.ok(about.library1.name():find("active 7", 1, true))
    ctx.ok(ns.Log.Report():find("active=7 status=newer", 1, true))
end)
