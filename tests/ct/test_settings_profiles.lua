-- covers: Shared Materials views
local ct = ...

local function pickProfile(control,key)
    control.buttons[1]:Click()
    for _,button in ipairs(control.menu.buttons) do
        if button:IsShown() and button.title:GetText():find(key,1,true) then button:Click(); return end
    end
    error("Missing profile "..key)
end

ct.test("shared pages, scope confirmation and preserved fields", function(ctx)
    local ns = ctx.ns
    local db, options = ns.addon.db, ns.Options
    local p = db.profile
    p.tooltip, p.maskOpacity, p.future = false, 0, { unknown = 7 }
    local w = options.window
    for _, id in ipairs({"home", "materials", "integrations", "appearance", "about", "advanced", "profiles"}) do
        options.Open(id)
        ctx.eq(w.id, id=="integrations" and ct.client~="era" and "integrations/baganator" or id)
        ctx.ok(w.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true), tostring(options.fallbackReason))
        if id == "integrations" then
            options.Open("integrations/baganator")
            if ct.client == "era" then
                ctx.eq(w.id, "integrations")
                ctx.eq(options.Tree().args.integrations.args.use_baganator, nil)
            else
                ctx.ok(w.form.rows[1].frame:IsShown())
            end
        end
    end
    local function switch(button)
        local page=w.profiles
        page.switch.buttons[1]:Click()
        ctx.ok(page.question.frame:IsShown(), "scope needs confirmation")
        page.question[button]:Click()
    end
    switch("cancel")
    ctx.eq(db:GetCurrentProfile(), "Default")
    switch("confirm")
    ctx.eq(db:GetCurrentProfile(), db.keys.char)
    db.profile.maskOpacity = 0.7
    switch("confirm")
    ctx.eq(db:GetCurrentProfile(), "Default")
    options.Close()
    ctx.reload()
    db = ctx.ns.addon.db
    ctx.eq(db.profile.tooltip, false)
    ctx.eq(db.profile.maskOpacity, 0)
    ctx.eq(db.profile.future.unknown, 7)
    ctx.eq(db.profile.toastOpacity, nil)
    ctx.ns.Options.Open("profiles")
    w=ctx.ns.Options.window
    switch("confirm")
    ctx.eq(db.profile.maskOpacity, 0.7)
end)

ct.test("temporary settings cannot switch into a saved profile", function(ctx)
    local ns = ctx.ns
    ns.Options.Open()
    ctx.slash("/kt testsettings on")
    ctx.eq(ns.Options.IsOpen(), false)
    ns.Options.Open("profiles")
    ctx.eq(ns.Presentation.Scope(), "Test settings")
    ctx.eq(ns.Options.Tree().args.profiles, nil)
    ctx.ok(not ns.Options.window.profiles.groups[1]:IsShown())
    ctx.eq(ns.Options.ProfileActions.apply("switch","Default","KeepThat Test"),false)
    ctx.eq(ns.addon.db:GetCurrentProfile(), "KeepThat Test")
    ctx.slash("/kt testsettings off")
    ctx.eq(ns.Presentation.Scope(), "Shared settings")
    ctx.eq(ns.Options.IsOpen(), false)
end)

ct.test("Profiles uses one LTT decision and one AceDB operation without opening Ace",function(ctx)
    local ns=ctx.ns
    local db,o=ns.addon.db,ns.Options
    local writes=0
    for _,method in ipairs({"SetProfile","CopyProfile","DeleteProfile","ResetProfile"}) do
        local fn=db[method]
        db[method]=function(...) writes=writes+1; return fn(...) end
    end
    db.profile.maskOpacity=0.42
    o.Open("profiles")
    ctx.ok(o.window.profiles)
    o.Close()
    ctx.slash("/kt settings profiles")
    local w=o.window
    local p=w.profiles
    ctx.eq(#p.rows,6)
    ctx.eq(o.Tree().args.profiles,nil)
    ctx.eq(o.Tree().args.advanced.args.charProfile,nil)
    local q=p.question
    local function decide(accept)
        ctx.ok(q.frame:IsShown())
        local before=writes
        q[accept and "confirm" or "cancel"]:Click()
        ctx.ok(not q.frame:IsShown())
        q.confirm:Click()
        ctx.eq(writes,before+(accept and 1 or 0))
    end
    p.input:SetText("KeepThat Test")
    p.create.buttons[1]:Click()
    ctx.eq(writes,0)
    p.input:SetText(" Crafting ")
    p.input:GetScript("OnEnterPressed")(p.input)
    ctx.eq(writes,1)
    ctx.eq(db:GetCurrentProfile(),"Crafting")
    ctx.eq(ns.Presentation.Scope(),"Named profile")
    pickProfile(p.copy,"Default")
    decide(false)
    ctx.eq(db.profile.maskOpacity,0.5)
    pickProfile(p.copy,"Default")
    decide(true)
    ctx.eq(db.profile.maskOpacity,0.42)
    p.reset.buttons[1]:Click()
    decide(true)
    ctx.eq(db.profile.maskOpacity,0.5)
    pickProfile(p.existing,"Default")
    decide(true)
    ctx.eq(db.profile.maskOpacity,0.42)
    pickProfile(p.delete,"Crafting")
    q.frame:GetScript("OnKeyDown")(q.frame,"ESCAPE")
    ctx.eq(writes,4)
    pickProfile(p.delete,"Crafting")
    decide(true)
    ctx.eq(db.profiles.Crafting,nil)
    ctx.eq(LibStub("AceConfigDialog-3.0",true),nil)
end)

ct.test("Profiles rejects stale owners, locks and assignments",function(ctx)
    local ns=ctx.ns
    local o,db=ns.Options,ns.addon.db
    o.Open("profiles")
    local w=o.window
    local p=w.profiles
    local q=p.question
    p.switch.buttons[1]:Click()
    db:SetProfile("Another")
    db:SetProfile("Default")
    q.confirm:Click()
    ctx.eq(db:GetCurrentProfile(),"Default")
    w.Refresh()
    db.profiles.Unused={}
    w.Refresh()
    pickProfile(p.delete,"Unused")
    db.sv.profileKeys["Alt - Realm"]="Unused"
    q.confirm:Click()
    ctx.ok(db.profiles.Unused)
    q.cancel:Click()
    for _,leave in ipairs({"home","close","test"}) do
        o.Open("profiles")
        p=w.profiles
        p.switch.buttons[1]:Click()
        if leave=="home" then o.Open("home")
        elseif leave=="close" then o.Close()
        else ctx.slash("/kt testsettings on") end
        p.question.confirm:Click()
        if leave=="test" then ctx.slash("/kt testsettings off") end
        ctx.eq(db:GetCurrentProfile(),"Default")
    end
end)

ct.test("Profiles owns the confirmed scope action and refreshes once per switch",function(ctx)
    local ns=ctx.ns
    local db,o=ns.addon.db,ns.Options
    o.Open("profiles")
    local w=o.window
    local old,changes=ns.Presentation.Refresh,0
    ns.Presentation.Refresh=function() changes=changes+1; old() end
    local function switch(accept)
        w.profiles.switch.buttons[1]:Click()
        ctx.ok(w.profiles.question.frame:IsShown())
        local frame=w.profiles.question.frame
        frame:GetScript("OnKeyDown")(frame,"ENTER")
        ctx.ok(frame:IsShown())
        w.profiles.question[accept and "confirm" or "cancel"]:Click()
    end
    switch(false)
    ctx.eq(changes,0)
    switch(true)
    ctx.eq(db:GetCurrentProfile(),db.keys.char)
    ctx.eq(changes,1)
    w.Refresh()
    switch(true)
    ctx.eq(db:GetCurrentProfile(),"Default")
    ctx.eq(changes,2)
    ns.Presentation.Refresh=old
end)

ct.test("Missing profile capabilities do not fall back to Ace",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    local lib=LibStub("LibThatThat-1.0")
    local make=lib.NewProfilesPage
    o.Open("profiles")
    local page=o.window.profiles
    page.switch.buttons[1]:Click()
    lib.NewProfilesPage=nil
    page.question.confirm:Click()
    ctx.eq(ns.addon.db:GetCurrentProfile(),"Default")
    o.window.Refresh()
    ctx.ok(not page.groups[1]:IsShown())
    ctx.eq(ns.Libraries.Call("NewProfilesPage",o.ProfileActions),nil)
    ctx.eq(o.Open("profiles"),false)
    ctx.eq(LibStub("AceConfigDialog-3.0",true),nil)
    o.Open("appearance")
    ctx.ok(o.window.form and not o.window.status)
    lib.NewProfilesPage=make
end)
