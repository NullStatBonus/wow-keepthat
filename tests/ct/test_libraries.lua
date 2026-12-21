-- covers: Shared helpers and diagnostics
local ct = ...

ct.test("the settings card toggles and About rereads active library versions", function(ctx)
    local ns = ctx.ns
    ctx.eq(ns.Options.Home(1).args.endgame.dialogControl, nil)
    for _,name in ipairs({"AceGUI-3.0","AceConfigDialog-3.0","AceDBOptions-3.0"}) do
        ctx.eq(LibStub(name,true), nil)
    end
    local lib=LibStub("LibThatThat-1.0")
    local make,about=lib.NewAbout
    lib.NewAbout=function(...)
        about=make(...)
        return about
    end
    local features=lib.NewFeaturePage
    lib.NewFeaturePage=function() error("About descriptions must not navigate") end
    ns.Options.Open("about")
    lib.NewFeaturePage=features
    lib.NewAbout=make
    ctx.ok(about,tostring(ns.Options.fallbackReason))
    ctx.eq(about.detail:IsShown(),false)
    ctx.ok(about.copyControl,"real support report action")
    about.toggle:Click()
    ctx.ok(about.detail:IsShown())
    local report = ns.Log.Report()
    ctx.eq(#ns.LibThatThatPins, 7)
    for i, pin in ipairs(ns.LibThatThatPins) do
        local active, status = ns.Libraries.Row(pin)
        ctx.eq(active, pin.minor, pin.major)
        ctx.eq(status, "matching")
        ctx.ok((about.title:GetText()..about.detail:GetText()):find(pin.major, 1, true))
        ctx.ok(report:find(pin.sha256, 1, true))
    end
    local newer = ns.LibThatThatPins[1].minor + 1
    LibStub:NewLibrary("LibThatThat-1.0", newer)
    ns.Options.Open("home")
    ns.Options.Open("about")
    ctx.ok(about.title:GetText():find("active "..newer, 1, true))
    ctx.ok(ns.Log.Report():find("active="..newer.." status=newer", 1, true))
end)
