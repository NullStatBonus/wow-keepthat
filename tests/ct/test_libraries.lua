-- covers: Shared helpers and diagnostics
local ct = ...

ct.test("About lists every provider and rereads active library versions", function(ctx)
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
    ctx.eq(about.toggle,nil)
    ctx.eq(about.form.rows[3].title:GetText(),"Getting started")
    ctx.eq(about.copyControl,nil,"reports belong in Debug")
    ctx.eq(about.cells[0][1]:GetText(),"Library")
    local report = ns.Log.Report()
    ctx.eq(#ns.LibThatThatPins, 7)
    for i, pin in ipairs(ns.LibThatThatPins) do
        -- Another addon can bring a newer copy, which then serves every addon.
        local _, live = LibStub(pin.major)
        local active, status = ns.Libraries.Row(pin)
        ctx.eq(active, live, pin.major)
        ctx.eq(status, live == pin.minor and "matching" or "newer")
        ctx.eq(about.cells[i][1]:GetText(),pin.major)
        ctx.eq(about.cells[i][2]:GetText(),tostring(pin.minor))
        ctx.eq(about.cells[i][4]:GetText(),live == pin.minor and "Matching" or "Newer")
        ctx.ok(report:find(pin.sha256, 1, true))
    end
    local newer = select(2, LibStub("LibThatThat-1.0")) + 1
    LibStub:NewLibrary("LibThatThat-1.0", newer)
    ns.Options.Open("home")
    ns.Options.Open("about")
    ctx.eq(about.cells[1][3]:GetText(),tostring(newer))
    ctx.eq(about.cells[1][4]:GetText(),"Newer")
    ctx.ok(ns.Log.Report():find("active="..newer.." status=newer", 1, true))
end)
