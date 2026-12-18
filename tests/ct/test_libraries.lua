-- covers: Shared helpers and diagnostics
local ct = ...

ct.test("the settings card toggles and About rereads active library versions", function(ctx)
    local ns = ctx.ns
    ctx.eq(ns.Options.Home(1).args.endgame.dialogControl, nil)
    ctx.eq(LibStub("AceGUI-3.0"):GetWidgetVersion("KeepThatChoice"), nil)
    local about = ns.Options.About(6).args
    local report = ns.Log.Report()
    ctx.eq(#ns.LibThatThatPins, 13)
    for i, pin in ipairs(ns.LibThatThatPins) do
        local active, status = ns.Libraries.Row(pin)
        ctx.eq(active, pin.minor, pin.major)
        ctx.eq(status, "matching")
        ctx.ok(about["library" .. i].name():find(pin.major, 1, true))
        ctx.ok(report:find(pin.sha256, 1, true))
    end
    LibStub:NewLibrary("LibThatThat-1.0", 12)
    ctx.ok(about.library1.name():find("active 12", 1, true))
    ctx.ok(ns.Log.Report():find("active=12 status=newer", 1, true))
end)
