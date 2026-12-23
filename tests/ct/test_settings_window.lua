-- covers: Shared Materials views
local ct = ...

local function deckFor(window)
    return {buttons={window.form.rows[5].frame:GetChildren()}}
end

ct.test("Home cards apply one independent edit and survive reload", function(ctx)
    local function check(endgame, leveling)
        local ns = ctx.ns
        local p, options = ns.addon.db.profile, ns.Options
        ctx.eq(p.endgame, endgame)
        ctx.eq(p.leveling, leveling)
        ctx.eq(options.Tree().args.home.args.noCategories.hidden(), endgame or leveling)
        ctx.eq(ns.Context.Get().settings.endgame, endgame)
        ctx.eq(ns.Context.Get().settings.leveling, leveling)
        local w = options.window
        local deck = deckFor(w)
        ctx.eq(deck.buttons[1].title:GetText():sub(1, 3), endgame and "[x]" or "[ ]")
        ctx.eq(deck.buttons[2].title:GetText():sub(1, 3), leveling and "[x]" or "[ ]")
        return deck
    end
    ctx.ns.Adapter.ItemName(12360) -- Load CheckThat’s item recording before measuring the slash handler.
    ctx.slash("/kt")
    local deck = check(true, false)
    for _, step in ipairs({ {2,true,true}, {1,false,true}, {2,false,false}, {1,true,false} }) do
        local options = ctx.ns.Options
        local key = step[1] == 1 and "endgame" or "leveling"
        local control = options.Tree().args.home.args[key]
        local set, calls = control.set, 0
        control.set = function(...) calls = calls + 1; return set(...) end
        deck.buttons[step[1]]:Click()
        ctx.eq(calls, 1)
        ctx.advance(0.05)
        check(step[2], step[3])
        assert(options.window.Refresh())
        check(step[2], step[3])
        options.Close()
        ctx.reload()
        ctx.ns.Options.Open()
        deck = check(step[2], step[3])
    end
end)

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

ct.test("material links share selection, counts and marks across all three modes", function(ctx)
    local ns, options = ctx.ns, ctx.ns.Options
    local p = ns.addon.db.profile
    options.Open("materials")
    local w = options.window
    local b = w.collection
    ctx.ok(b,tostring(options.fallbackReason))
    ctx.eq(b.mode,"tree")
    ctx.eq(p.materialView,nil)
    ctx.eq(b.SetMode("tree"),false)
    ctx.eq(p.materialView,nil)
    options.OpenSearch("Arcanite Bar",options.Find("Arcanite Bar"))
    ctx.eq(w.collection,b)
    ctx.eq(b.query,"Arcanite Bar")
    ctx.ok(b.Select("blacksmithing","i12360"))
    local node=options.Tree().args.materials.args.blacksmithing.args.i12360
    local toggle=node.args.keep_endgame
    local orig,n=toggle.set,0
    toggle.set=function(...) n=n+1; return orig(...) end
    ctx.ok(b.ToggleMark("endgame"))
    ctx.eq(n,1)
    ctx.eq(toggle.get(),false)
    ctx.click(b.modes.ledger)
    ctx.eq(b.mode,"ledger")
    ctx.eq(b.query,"Arcanite Bar")
    ctx.eq(b.selected[1],"blacksmithing")
    ctx.click(b.modes.gallery)
    ctx.eq(b.mode,"gallery")
    ctx.eq(b.query,"Arcanite Bar")
    ctx.ok(b.inspector.frame:IsShown())
    local inspector=b.inspector
    ctx.ok(b.Select("engineering","i12360"))
    ctx.eq(options.Tree().args.materials.args.engineering.args.i12360.args.keep_endgame.get(),false)
    ctx.eq(b.inspector,inspector)
    b.inspector.Close()
    ctx.ok(w.frame:IsShown())
    b.SetQuery("")
    ctx.eq(p.materialView,"gallery")
    ctx.eq(n,1)
    ctx.eq(toggle.get(),false)
    ctx.ok(b.ToggleMark("endgame"))
    ctx.eq(toggle.get(),true)
    options.OpenMaterial({profession="blacksmithing",itemID=12360})
    ctx.eq(w.collection,b)
    ctx.eq(b.selected[2],"i12360")
    ctx.eq(p.materialView,"gallery")
    options.Close()
    ctx.reload()
    options=ctx.ns.Options
    options.Open("materials")
    ctx.eq(options.window.collection.mode,"gallery")
    ctx.ns.addon.db.profile.materialView="retired"
    options.window.Refresh()
    ctx.eq(options.window.collection.mode,"tree")
    ctx.eq(ctx.ns.addon.db.profile.materialView,"retired")
end)

ct.test("material journal refresh preserves valid paths and drops removed selections",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    ns.addon.db.profile.leveling=true
    o.Open("materials")
    local b=o.window.collection
    b.SetQuery("Arcanite Bar")
    ctx.ok(b.Select("blacksmithing","i12360"))
    ns.ProfessionJournal={On=function() return true end,PROFESSIONS={"alchemy"},Items=function() return {999999} end}
    ns.Context.extra=function() end
    ns.Context.Invalidate()
    ctx.advance(0.1)
    ctx.eq(b.selected[2],"i12360")
    ctx.eq(b.query,"Arcanite Bar")
    b.SetQuery("")
    ctx.ok(b.Select("alchemy","i999999"))
    ns.Context.extra=nil
    ns.Context.Invalidate()
    ctx.advance(0.1)
    ctx.eq(b.selected,nil)
end)

ct.test("Appearance uses independent layers, silent samples and a single move session",function(ctx)
    local ns=ctx.ns
    local p=ns.addon.db.profile
    p.toast=true
    local calls=0
    ns.Adapter.PlaySound=function() calls=calls+1;return true end
    ns.Options.Open("appearance")
    local w=ns.Options.window
    local page=w.appearance
    ctx.ok(page,tostring(ns.Options.fallbackReason))
    ctx.eq(calls,0)
    page.preview.preview:Click()
    ctx.eq(calls,0)
    ctx.eq(#ns.Toast.samples,1)
    ctx.click(w.tabs.buttons[3])
    w.appearance.audio.play:Click()
    ctx.click(w.tabs.buttons[1])
    ctx.eq(calls,1)
    local ed=page.editor
    ed.rows.scale.slider:GetScript("OnValueChanged")(ed.rows.scale.slider,190)
    ctx.eq(p.toastScale,1.9)
    ed.rows.icon.slider:GetScript("OnValueChanged")(ed.rows.icon.slider,30)
    ed.rows.text.slider:GetScript("OnValueChanged")(ed.rows.text.slider,80)
    ctx.eq(p.toastIconOpacity,0.3)
    ctx.eq(p.toastTextOpacity,0.8)
    local before=p.toastPosition
    page.form.rows[7].buttons[2]:Click()
    ctx.ok(ns.Toast.move)
    ns.Toast.CancelMove()
    ctx.eq(ns.Toast.move,nil)
    ctx.eq(p.toastPosition,before)
    page.form.rows[7].buttons[2]:Click()
    page.form.rows[8].buttons[2]:Click()
    ctx.eq(ns.Toast.move,nil)
    page.form.rows[7].buttons[1]:Click()
    ctx.eq(p.toastScale,1.9)
    ctx.eq(p.toastIconOpacity,0.3)
    page.form.rows[7].buttons[2]:Click()
    w.Close()
    ctx.eq(ns.Toast.move,nil)
end)

ct.test("clear diagnostics rejects stale and repeated confirmations",function(ctx)
    local ns=ctx.ns
    local lines=ns.addon.db.global.log
    lines[1]="one"
    local n=0
    local function ask() ns.Adapter.ConfirmClearLog(function() n=n+1;ns.Log.Clear() end) end
    ask()
    local d=ns.Adapter.clearDialog
    ctx.ok(d and d.frame:IsShown())
    lines[2]="two"
    d.confirm:Click()
    ctx.eq(n,0)
    d.cancel:Click()
    ask()
    table.insert(ns.Log.failures,{area="mock",message="new"})
    d.confirm:Click()
    ctx.eq(n,0)
    d.cancel:Click()
    ask()
    ask()
    d.confirm:Click()
    d.confirm:Click()
    ctx.eq(n,1)
    ctx.eq(#lines,0)
end)

ct.test("compact navigation, Escape and a failed render use one opener", function(ctx)
    local options = ctx.ns.Options
    local w = options.window
    w.frame:SetSize(480, 340)
    options.Open("home")
    ctx.ok(w.frame:IsShown())
    local alt = IsAltKeyDown
    IsAltKeyDown = function() return true end
    local key = w.frame:GetScript("OnKeyDown")
    key(w.frame, "DOWN")
    ctx.eq(w.id, "materials")
    key(w.frame, "UP")
    ctx.eq(w.id, "home")
    IsAltKeyDown = alt
    key(w.frame, "ESCAPE")
    ctx.eq(options.IsOpen(), false)
    local lib=LibStub("LibThatThat-1.0")
    local create=lib.NewFormPage
    lib.NewFormPage=nil
    options.Open("advanced")
    lib.NewFormPage=create
    ctx.ok(w.frame:IsShown() and options.IsOpen() and w.status)
    ctx.eq(w.id, "advanced")
    ctx.ok(w.Retry())
    options.Close()
    options.window = nil
    ctx.eq(options.Open("advanced"),false)
    ctx.eq(LibStub("AceConfigDialog-3.0",true),nil)
    options.Close()
    options.NotifyChange()
    ctx.advance(0.1)
    ctx.eq(options.IsOpen(), false)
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

ct.test("zero preview background hides the fill and edges but preserves ink", function(ctx)
    local ns = ctx.ns
    local lib = LibStub("LibThatThat-1.0")
    local apply, layers = lib.ApplySurface
    lib.ApplySurface = function(targets, ...)
        if targets.icon then layers = targets end
        return apply(targets, ...)
    end
    local p = ns.addon.db.profile
    p.toastBackgroundOpacity, p.toastTextOpacity = 0, 0.6
    ctx.ok(ns.Toast.Demo(1))
    lib.ApplySurface = apply
    ctx.eq(layers.fill:IsShown(), false)
    ctx.eq(layers.accent:IsShown(), false)
    ctx.eq(layers.edge, nil)
    ctx.eq(layers.icon:GetAlpha(), 0.6)
end)

local function pickProfile(control,key)
    control.buttons[1]:Click()
    for _,button in ipairs(control.menu.buttons) do
        if button:IsShown() and button.title:GetText():find(key,1,true) then button:Click(); return end
    end
    error("Missing profile "..key)
end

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

ct.test("Home has no guide or merchant controls and keep decisions need no opt-in", function(ctx)
    local ns = ctx.ns
    local home = ns.Options.Home(1).args
    ctx.eq(home.guide, nil)
    ctx.eq(home.merchantCompanion, nil)
    ctx.eq(ns.MerchantCompanion, nil)
    ns.Adapter.ItemName = function() return "Arcanite Bar" end
    ctx.eq(KeepThat_ShouldKeep(12360), true)
    ns.Options.Open()
    local w = ns.Options.window
    ctx.ok(w.close, "native close button")
    w.close:Click()
    ctx.eq(ns.Options.IsOpen(), false)
end)

ct.test("Appearance samples and mover draw above settings without raising live loot", function(ctx)
    local ns = ctx.ns
    ns.Options.Open("appearance")
    local appearance = ns.Options.Tree().args.appearance.args
    local previews = appearance.previews.args
    local create, frames = CreateFrame, {}
    CreateFrame = function(...)
        local f = create(...)
        frames[#frames + 1] = f
        return f
    end
    previews.toast.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    frames = {}
    previews.tint.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    frames = {}
    appearance.position.args.move.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    appearance.position.args.cancel.func()
    frames = {}
    ns.Toast.factory()
    ctx.eq(frames[1]:GetFrameStrata(), "HIGH")
    CreateFrame = create
end)

ct.test("Profiles cancels movement and rejects stale owners, locks and assignments",function(ctx)
    local ns=ctx.ns
    local o,db=ns.Options,ns.addon.db
    o.Open("appearance")
    local w=o.window
    w.appearance.form.rows[7].buttons[2]:Click()
    ctx.ok(ns.Toast.move)
    o.Open("profiles")
    ctx.eq(ns.Toast.move,nil)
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

ct.test("shared settings controls remain bounded through resize and repeated searches",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    local p=ns.addon.db.profile
    p.leveling=true
    o.Open("materials")
    local w=o.window
    local b=w.collection
    local function cycle()
        for _,width in ipairs({340,580,940}) do
            w.frame:SetSize(width,390)
            b.SetQuery("a")
            b.SetQuery("")
            for _,m in ipairs({"ledger","gallery","tree"}) do b.SetMode(m) end
            ctx.eq(w.collection,b)
            ctx.ok(w.frame:IsShown(),tostring(o.fallbackReason))
        end
    end
    cycle()
    local allocated=#b.buttons
    cycle()
    ctx.eq(#b.buttons,allocated)
    ctx.ok(allocated<100)
    o.Open("appearance")
    for _,width in ipairs({340,580,940}) do
        w.frame:SetSize(width,390)
        ctx.ok(w.frame:IsShown(),tostring(o.fallbackReason))
        ctx.eq(p.toast,false)
        ctx.eq(p.toastScale,1)
    end
    for _,width in ipairs({320,480,760}) do
        ctx.ok(w.appearance.layout(width)>0)
    end
    local preview=w.appearance.preview
    p.toastSound="lsm:Air Horn"
    w.Refresh()
    ctx.ok(w.appearance.missing)
    ns.Adapter.SoundPacks=function() return {["Air Horn"]="test.ogg"} end
    w.Refresh()
    ctx.eq(w.appearance.missing,false)
    ctx.eq(w.appearance.preview,preview)
    ctx.eq(p.toastSound,"lsm:Air Horn")
    preview.preview:Click()
    ctx.eq(#ns.Toast.samples,1)
    ctx.eq(p.toast,false)
end)

ct.test("each settings page keeps its scroll position through resize and refresh",function(ctx)
    local o=ctx.ns.Options
    local w=o.window
    local function pageScroll(frame)
        for _,child in ipairs({frame:GetChildren()}) do
            if child:IsVisible() then
                if child.GetVerticalScrollRange and child:GetVerticalScrollRange()>60 then return child end
                local found=pageScroll(child)
                if found then return found end
            end
        end
    end
    for _,id in ipairs({"home","appearance","materials","advanced","profiles","about"}) do
        w.frame:SetSize(340,270)
        o.Open(id)
        -- The game updates a scroll range in the frame after its content.
        ctx.advance(.1)
        local s=pageScroll(w.frame)
        ctx.ok(s,id.." scrolls in a compact window")
        ctx.scroll(s,-1)
        local offset=s:GetVerticalScroll()
        ctx.ok(offset>0,id.." moves with the wheel")
        w.frame:SetSize(340,280)
        ctx.advance(.1)
        ctx.eq(s:GetVerticalScroll(),offset,id.." after a resize")
        w.Refresh()
        ctx.advance(.1)
        ctx.eq(s:GetVerticalScroll(),offset,id.." after a refresh")
    end
end)

ct.test("a failed collection constructor recovers inside Materials",function(ctx)
    local lib=LibStub("LibThatThat-1.0")
    local make=lib.NewCollectionBrowser
    lib.NewCollectionBrowser=function() return nil,"unsupported" end
    local o=ctx.ns.Options
    o.OpenMaterial({profession="blacksmithing",itemID=12360})
    lib.NewCollectionBrowser=make
    ctx.ok(o.window.frame:IsShown() and o.window.status)
    ctx.ok(not LibStub("AceConfigDialog-3.0",true))
    ctx.ok(o.window.Retry())
    ctx.ok(o.window.collection)
end)

ct.test("percent edits validate input and discard drafts on Escape or scope change",function(ctx)
    local ns=ctx.ns
    local db=ns.addon.db
    local p=db.profile
    p.toast=true
    ns.Options.Open("appearance")
    local w=ns.Options.window
    local row=w.appearance.editor.rows.scale
    local box=row.inputs.value
    local function draft(text)
        box:SetFocus()
        box:SetText(text)
        box:GetScript("OnTextChanged")(box,true)
    end
    local function press(key) box:GetScript(key)(box) end
    draft("201")
    press("OnEnterPressed")
    ctx.eq(p.toastScale,1)
    ctx.ok(row.error:GetText()~="")
    press("OnEscapePressed")
    ctx.eq(box:GetText(),"100")
    draft("51")
    press("OnEnterPressed")
    ctx.eq(p.toastScale,0.51)
    draft("200")
    db:SetProfile("Second")
    w.Refresh()
    press("OnEnterPressed")
    ctx.eq(p.toastScale,0.51)
    ctx.eq(db.profile.toastScale,1)
end)

ct.test("Appearance initializes numeric sliders without changing the lock",function(ctx)
    local ns=ctx.ns
    local create=CreateFrame
    local invalid
    CreateFrame=function(kind,...)
        local frame=create(kind,...)
        if kind=="Slider" then
            local set=frame.SetValue
            frame.SetValue=function(self,v)
                if type(v)~="number" then invalid=type(v);error("numeric slider required") end
                return set(self,v)
            end
        end
        return frame
    end
    local o=ns.Options
    local p=ns.addon.db.profile
    p.toast=true
    p.toastLocked=true
    o.Open("home")
    o.Open("appearance")
    CreateFrame=create
    ctx.eq(invalid,nil,"slider initialized with non-number")
    ctx.ok(o.window.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    ctx.eq(p.toastLocked,true)
end)

ct.test("Use LTT recovery on a throwing registered field",function(ctx)
    local o=ctx.ns.Options
    local w=o.window
    local field=o.Tree().args.advanced.args.debug
    local get=field.get
    local count=0
    field.get=function() count=count+1;error("broken pane") end
    o.Open("advanced")
    ctx.eq(w.id,"advanced")
    ctx.ok(tostring(o.fallbackReason):find("advanced.debug",1,true),tostring(o.fallbackReason))
    ctx.ok(w.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    w.Refresh()
    w.frame:SetSize(480,340)
    ctx.eq(count,1)
    w.Retry()
    ctx.eq(count,2)
    field.get=get
    ctx.ok(w.Retry())
    ctx.ok(w.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    o.Open("appearance")
    ctx.eq(w.id,"appearance")
    ctx.ok(w==o.window and w.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    w.frame:GetScript("OnKeyDown")(w.frame,"ESCAPE")
    ctx.eq(w.frame:IsShown(),false)
end)
ct.test("Custom Appearance failure stays in the shared window",function(ctx)
    local o=ctx.ns.Options
    local w=o.window
    local lib=LibStub("LibThatThat-1.0")
    local make=lib.NewAppearanceEditor
    local calls=0
    lib.NewAppearanceEditor=function() calls=calls+1;error("editor sentinel") end
    o.Open("appearance")
    ctx.ok(w.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    ctx.eq(w.id,"appearance")
    w.Refresh()
    w.frame:SetSize(480,340)
    ctx.eq(calls,1)
    w.Retry()
    ctx.eq(calls,2)
    lib.NewAppearanceEditor=make
    ctx.ok(w.Retry())
    ctx.ok(w.appearance and w.frame:IsShown())
    w.frame:SetSize(340,270)
    o.Open("profiles")
    ctx.ok(w.profiles and w==o.window and not LibStub("AceConfigDialog-3.0",true))
    ctx.ok(tostring(o.fallbackReason):find("editor sentinel"),tostring(o.fallbackReason))
end)

ct.test("LTT renders the saved layers at both scale limits without profile writes",function(ctx)
    local ns=ctx.ns
    local p=ns.addon.db.profile
    p.toast=true
    p.toastBackgroundOpacity=0
    p.toastIconOpacity=0.4
    p.toastTextOpacity=0.7
    for _,scale in ipairs({0.5,1,2}) do
        p.toastScale=scale
        ns.Options.Open("appearance")
        local view=ns.Options.window
        ctx.ok(not view.status,tostring(ns.Options.fallbackReason))
        ctx.eq(view.appearance.editor.rows.scale.inputs.value:GetText(),tostring(scale*100))
        ctx.eq(p.toastScale,scale)
        ctx.ok(ns.Toast.Demo())
        ctx.eq(#ns.Toast.samples,3)
        ctx.eq(p.toastBackgroundOpacity,0)
        ctx.eq(p.toastIconOpacity,0.4)
        ctx.eq(p.toastTextOpacity,0.7)
        ns.Options.Close()
    end
end)

ct.test("Appearance retries refresh and resize errors using the current profile",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    local w=o.window
    o.Open("appearance")
    for _,phase in ipairs({"refresh","resize"}) do
        local arg=o.Tree().args.appearance.args.scale
        local get=arg.get
        local calls=0
        arg.get=function() calls=calls+1; error("range failure") end
        if phase=="refresh" then w.Refresh() else w.frame:GetScript("OnSizeChanged")(w.frame,580,430) end
        ctx.ok(w.status and w.frame:IsShown(),phase)
        ctx.ok(ns.Log.Report():find("range failure",1,true))
        local summary=ns.Log.SupportReport()
        ctx.ok(summary:find("options appearance "..phase,1,true))
        ctx.ok(not summary:find("range failure",1,true))
        ctx.eq(calls,1)
        w.Refresh()
        ctx.eq(calls,1)
        arg.get=get
        ns.addon.db.profile.toastScale=1.73
        w.Retry()
        ctx.ok(not w.status)
        ctx.eq(w.appearance.editor.rows.scale.inputs.value:GetText(),"173")
        ctx.ok(not LibStub("AceConfigDialog-3.0",true))
    end
end)

ct.test("LTT color fields ignore cancelled and stale choices and write accepted RGB once",function(ctx)
    local ns=ctx.ns
    local lib=LibStub("LibThatThat-1.0")
    local make,appearance=lib.NewNotificationPreview
    lib.NewNotificationPreview=function(parent,opts)
        appearance=opts.appearance
        return make(parent,opts)
    end
    local pick=lib.PickColor
    local accept,cancelled,preview
    lib.PickColor=function(_,apply,show)
        accept,preview=apply,show
        return true,function() cancelled=true end
    end
    local o=ns.Options
    o.Open("appearance")
    local option=o.Tree().args.appearance.args.color_background
    local writes,set=0,option.set
    option.set=function(...) writes=writes+1; set(...) end
    local field=o.window.appearance.editor.rows.color
    field.control:Click()
    local original=ns.addon.db.profile.colors.background.r
    preview({0.6,0.4,0.5},false)
    ctx.eq(appearance().color[1],0.6)
    ctx.eq(ns.addon.db.profile.colors.background.r,original)
    ctx.eq(writes,0)
    preview({0,0,0},true)
    ctx.eq(appearance().color[1],original)
    local stale=accept
    -- Deliver the field hide explicitly. The simulator hides only the parent scroll frame.
    field.frame:Hide()
    o.Open("profiles")
    ctx.ok(cancelled)
    stale({0.2,0.3,0.4})
    ctx.eq(writes,0)
    o.Open("appearance")
    field.frame:Show()
    field.control:Click()
    accept({0.2,0.3,0.4})
    accept({0.3,0.4,0.5})
    ctx.eq(writes,1)
    ctx.eq(ns.addon.db.profile.colors.background.r,0.2)
    field.control:Click()
    ns.addon.db:SetProfile("Other")
    accept({0.1,0.5,0.7})
    ctx.eq(writes,1)
    lib.PickColor,lib.NewNotificationPreview=pick,make
end)

ct.test("Each shared Appearance range makes one independent write",function(ctx)
    local ns=ctx.ns
    local p=ns.addon.db.profile
    p.toast,p.toastLocked=true,false
    p.toastBackgroundOpacity,p.toastIconOpacity,p.toastTextOpacity=0,0.4,0.7
    local o=ns.Options
    local writes={}
    local ranges={
        {"background","backgroundOpacity","toastBackgroundOpacity",35},
        {"icon","iconOpacity","toastIconOpacity",0},
        {"text","textOpacity","toastTextOpacity",25},
        {"scale","scale","toastScale",200},
    }
    local expected={}
    for i,r in ipairs(ranges) do
        local arg=o.Tree().args.appearance.args[r[2]]
        local set=arg.set
        arg.set=function(...) writes[#writes+1]=i;return set(...) end
        expected[i]=p[r[3]]
    end
    o.Open("home")
    o.Open("appearance")
    ctx.eq(#writes,0)
    for i,r in ipairs(ranges) do
        local slider=o.window.appearance.editor.rows[r[1]].slider
        slider:GetScript("OnValueChanged")(slider,r[4])
        expected[i]=r[4]/100
        ctx.eq(#writes,i)
        ctx.eq(writes[i],i)
        for j,other in ipairs(ranges) do ctx.eq(p[other[3]],expected[j],other[1]) end
        ctx.eq(p.toastLocked,false)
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
    ctx.ok(o.window.appearance and not o.window.status)
    lib.NewProfilesPage=make
end)

ct.test("Home leaves a disabled card untouched and the other card usable",function(ctx)
    local ns=ctx.ns
    local args=ns.Options.Tree().args.home.args
    local calls=0
    args.endgame.disabled=function() return true end
    args.endgame.set=function() calls=calls+1 end
    ns.Options.Open("home")
    local w=ns.Options.window
    local deck=deckFor(w)
    deck.buttons[1]:Click()
    ctx.eq(calls,0)
    deck.buttons[2]:Click()
    ctx.eq(ns.addon.db.profile.leveling,true)
    ctx.eq(calls,0)
end)

ct.test("background opacity accepts 0 and 80 and rejects 101 without a write",function(ctx)
    local ns=ctx.ns
    local p=ns.addon.db.profile
    p.toast=true
    local field=ns.Options.Tree().args.appearance.args.backgroundOpacity
    local set,writes=field.set,0
    field.set=function(...) writes=writes+1; return set(...) end
    ns.Options.Open("home")
    ns.Options.Open("appearance")
    local box=ns.Options.window.appearance.editor.rows.background.inputs.value
    ctx.eq(writes,0)
    for i,text in ipairs({"0","80","101"}) do
        box:SetFocus()
        box:SetText(text)
        box:GetScript("OnTextChanged")(box,true)
        box:GetScript("OnEnterPressed")(box)
        ctx.eq(writes,math.min(i,2))
        ctx.eq(p.toastBackgroundOpacity,i==1 and 0 or 0.8)
    end
end)

ct.test("Appearance explains blocked actions and retries a silent preview",function(ctx)
    local ns=ctx.ns
    local o,p=ns.Options,ns.addon.db.profile
    local lib=assert(ns.LTTProvider(14,"NewStatus","SetButtonStyle"))
    local create=lib.NewStatus
    local notices={}
    lib.NewStatus=function(parent)
        local view=create(parent)
        local render=view.Render
        view.Render=function(width,kind,title,message,...)
            notices[message]={kind,title,view.button}
            return render(width,kind,title,message,...)
        end
        return view
    end
    local calls,muted,packs={},false,nil
    ns.Adapter.SoundMuted=function() return muted end
    ns.Adapter.SoundPacks=function() return packs end
    ns.Adapter.PlaySound=function(id) calls[#calls+1]=id; return true end
    ns.Adapter.PlaySoundFile=ns.Adapter.PlaySound
    p.toast,p.toastLocked=false,true
    o.Open("appearance")
    local w=o.window
    local preview=w.appearance.preview
    ctx.eq(notices["Clear Lock position to move or reset the toast."][2],"Position locked")
    ctx.click(w.tabs.buttons[3])
    local audio=w.appearance.audio
    local function blocked(text)
        notices={}
        w.Refresh()
        ctx.eq(audio.reason,text)
        ctx.ok(not notices[text],"picker owns the blocked reason")
        local count=#calls
        audio.play:Click()
        ctx.eq(#calls,count)
    end
    blocked("Loot toast is off. You can still preview without sound.")
    p.toast,p.toastSound=true,"lsm:Air Horn"
    w.Refresh()
    ctx.ok(notices["Play and live loot use Auction open until the sound pack is available."])
    audio.play:Click()
    ctx.eq(calls[1],5274)
    ctx.eq(p.toastSound,"lsm:Air Horn")
    packs={["Air Horn"]="horn.ogg"}
    w.Refresh()
    audio.play:Click()
    ctx.eq(calls[2],"horn.ogg")
    p.toastSound="none"
    blocked("Select a sound to enable Play.")
    p.toastSound,muted=ns.Sounds.default,true
    blocked("The selected channel is muted. Check your sound settings.")
    muted=false
    ns.Adapter.PlaySound=function() return false end
    w.Refresh()
    audio.play:Click()
    ctx.eq(audio.reason,"Sound could not play. Check the channel and sound pack.")
    ctx.click(w.tabs.buttons[1])
    local live={itemID=12}
    ns.Toast.queue[1]=live
    preview.preview:Click()
    ctx.eq(ns.Toast.queue[1],live)
    local busy=notices["Wait for the current loot notifications to finish."]
    ctx.eq(busy[2],"Preview busy")
    ns.Toast.queue[1]=nil
    busy[3]:Click()
    ctx.eq(#ns.Toast.samples,1)
    ctx.eq(#calls,2)
    ns.Tooltip.Preview=function() return false end
    ns.Adapter.ShowTintSample=function() return false end
    ctx.eq(preview.actions[1],preview.preview)
    ctx.click(w.tabs.buttons[2])
    local marks=w.appearance.form.rows[6].buttons
    marks[1]:Click()
    ctx.ok(notices["The item tooltip could not open."])
    marks[2]:Click()
    ctx.ok(notices["The icon tint sample could not open."])
    ctx.ok(o.window==w and not w.status and p.toastLocked)
    lib.NewStatus=create
end)

ct.test("Shopping lists stay outside material rows and preserve browser state",function(ctx)
    local ns=ctx.ns
    local o,w=ns.Options,ns.Options.window
    local calls,available=0,false
    ns.addon.db.profile.leveling=true
    ns.AuctionatorExport={
        Available=function() return available end,
        EstimateLines=function() return {"At least 12g."} end,
        Export=function(profession,category)
            ctx.eq(profession,"blacksmithing")
            ctx.eq(category,"endgame")
            calls=calls+1
            return true,1
        end,
    }
    o.Open("materials")
    ctx.ok(not w.shopping or not w.shopping.button.frame:IsShown())
    available=true
    w.Refresh()
    local b,shop=w.collection,w.shopping
    ctx.ok(shop and shop.button.frame:IsShown(),"Shopping lists launcher")
    b.SetQuery("Arcanite Bar")
    ctx.ok(b.Select("blacksmithing","i12360"))
    local offset=b.scroll:GetVerticalScroll()
    local function open()
        shop.button.buttons[1]:Click()
        ctx.ok(shop.drawer.frame:IsShown())
    end
    b.SetMode("gallery")
    b.search:SetFocus()
    ctx.ok(b.Select("blacksmithing","i12360"))
    ctx.ok(b.inspector.frame:IsShown())
    offset=b.scroll:GetVerticalScroll()
    open()
    ctx.ok(not b.inspector.frame:IsShown() and not b.search:HasFocus())
    ctx.ok(shop.forms.tailoring.frame:IsShown(),"search does not filter professions")
    local _,_,_,_,selectedY=shop.forms.blacksmithing.frame:GetPoint()
    local _,_,_,_,otherY=shop.forms.alchemy.frame:GetPoint()
    ctx.ok(selectedY>otherY,"selected profession before alphabetically earlier lists")
    local export=shop.forms.blacksmithing.rows[3].buttons[1]
    ctx.eq(calls,0)
    export:Click()
    ctx.eq(calls,1)
    shop.drawer.back:Click()
    ctx.ok(not shop.drawer.frame:IsShown())
    ctx.eq(b.query,"Arcanite Bar")
    ctx.eq(b.selected[2],"i12360")
    ctx.eq(b.scroll:GetVerticalScroll(),offset)
    local inspect=b.inspector.frame
    ctx.ok(inspect:IsShown())
    inspect:GetScript("OnKeyDown")(inspect,"ESCAPE")
    ctx.ok(not inspect:IsShown() and b.search:HasFocus())
    open()
    local f=shop.drawer.frame
    f:GetScript("OnKeyDown")(f,"ESCAPE")
    ctx.ok(not f:IsShown() and w.frame:IsShown())
    for _,mode in ipairs({"ledger","gallery","tree"}) do
        b.SetMode(mode)
        open()
        ctx.eq(shop.forms.blacksmithing.rows[3].buttons[1],export)
        shop.drawer.Close()
        ctx.eq(b.mode,mode)
    end
    open()
    ctx.slash("/kt find Arcanite Bar")
    ctx.ok(not shop.drawer.frame:IsShown() and b.frame:IsVisible(),"/kt find uncovers the material")
    ctx.eq(b.selected[2],"i12360")
    open()
    available=false
    export:Click()
    ctx.eq(calls,1)
    w.Refresh()
    ctx.ok(not f:IsShown() and not shop.button.frame:IsShown())
    available=true
    w.Refresh()
    open()
    o.Open("home")
    ctx.ok(not f:IsShown())
end)

ct.test("Shopping lists use the full profession on Forever and stay hidden on Era",function(ctx)
    local ns=ctx.ns
    local o,w=ns.Options,ns.Options.window
    local p=ns.addon.db.profile
    local lists={}
    Auctionator={API={v1={
        ConvertToSearchString=function(_,term) return term.searchString end,
        CreateShoppingList=function(_,name,items) lists[#lists+1]={name=name,items=items} end,
    }}}
    p.integrations.auctionator=true
    w.frame:SetSize(340,270)
    o.Open("materials")
    if ct.client=="era" then
        ctx.ok(not w.shopping)
        return
    end
    local b,shop=w.collection,w.shopping
    b.SetQuery("Arcanite Bar")
    shop.button.buttons[1]:Click()
    local s=shop.drawer.scroll
    ctx.ok(s:GetHeight() < 100,"the compact drawer fits the visible page")
    -- The game updates a scroll range in the frame after its content, before a player can scroll.
    ctx.advance(.1)
    ctx.ok(s:GetVerticalScrollRange()>0)
    ctx.scroll(s,-1)
    local offset=s:GetVerticalScroll()
    ctx.ok(offset>0,"the drawer moves with the wheel")
    w.frame:SetSize(340,280)
    ctx.advance(.1)
    ctx.eq(s:GetVerticalScroll(),offset,"the drawer keeps its position after a resize")
    w.Refresh()
    ctx.advance(.1)
    ctx.eq(s:GetVerticalScroll(),offset,"the drawer keeps its position after a refresh")
    s:SetVerticalScroll(s:GetVerticalScrollRange())
    local btn=shop.forms.tailoring.rows[3].buttons[1]
    btn:Click()
    ctx.eq(#lists,1)
    ctx.eq(lists[1].name,"KeepThat: Tailoring Endgame")
    ctx.ok(#lists[1].items>1,"selection and search do not limit the export")
    shop.drawer.Close()
    btn:Click()
    ctx.eq(#lists,1,"a hidden button cannot export")
    ctx.eq(b.query,"Arcanite Bar")
    p.integrations.auctionator=false
    w.Refresh()
    ctx.ok(not shop.button.frame:IsShown())
end)
