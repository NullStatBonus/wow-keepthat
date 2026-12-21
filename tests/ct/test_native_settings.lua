-- covers: Shared helpers and diagnostics
local ct=...

ct.test("Home locations write independently and refresh once without moving either category",function(ctx)
    local o,p=ctx.ns.Options,ctx.ns.addon.db.profile
    local field=o.Tree().args.home.args.locations
    ctx.advance(.25)
    local set=field.set
    local edits,notifications=0,0
    field.set=function(...) edits=edits+1;return set(...) end
    o.registry.Subscribe("KeepThat",function() notifications=notifications+1 end)
    p.mask=true
    local w=o.window
    o.Open("home")
    for i,key in ipairs({"bags","bank","merchant"}) do
        w.frame:SetSize(({940,580,340})[i],520)
        ctx.eq(w.form.rows[10].title:GetText(),"Notifications")
        ctx.eq(w.form.rows[14].title:GetText(),"Bags, bank and merchant")
        local row=w.form.rows[17]
        local before=p.locations[key]
        row.buttons[i]:Click()
        ctx.advance(.05)
        ctx.eq(p.locations[key],not before,key)
        ctx.eq(edits,i)
        ctx.eq(notifications,i)
        w.Refresh()
        ctx.eq(edits,i)
        ctx.ok(w.form.rows[5].frame:IsVisible())
    end
    p.mask=false
    o.NotifyChange()
    ctx.advance(.05)
    for _,b in ipairs(w.form.rows[17].buttons) do
        ctx.ok(b.reason and #b.reason>0)
        b:Click()
    end
    ctx.eq(edits,3)
    ctx.eq(p.locations.bags or p.locations.bank or p.locations.merchant,false)
    ctx.ok(not w.status)
end)

ct.test("all active integration routes and advanced render through the same form contract",function(ctx)
    local o=ctx.ns.Options
    local w=o.window
    o.Open("integrations")
    if ct.client=="era" then
        ctx.ok(w.form.rows[1].frame:IsShown())
    else
        ctx.eq(w.id,"integrations/baganator")
        ctx.ok(not w.HasPage("integrations"))
        local field=o.Tree().args.integrations.args.use_baganator
        local before,set,writes=field.get(),field.set,0
        field.set=function(...) writes=writes+1;return set(...) end
        ctx.click(w.form.rows[2].control)
        ctx.advance(.05)
        ctx.eq(field.get(),not before)
        ctx.eq(writes,1)
        local integrations=ctx.ns.Integrations
        ctx.ns.Integrations={Status=function(key) return {detected=key=="auctionator"} end}
        o.Open("integrations")
        ctx.eq(w.id,"integrations/auctionator")
        ctx.ns.Integrations=integrations
        for _,provider in ipairs(o.INTEGRATIONS) do
            o.Open("integrations/"..provider.key)
            ctx.eq(w.id,"integrations/"..provider.key)
            ctx.ok(w.form and w.form.rows[2].control:IsVisible(),tostring(o.fallbackReason))
        end
        o.Open("integrations/auctionator")
        local reason="Load Auctionator"
        ctx.ns.AuctionatorExport={EstimateReason=function() return reason end}
        o.NotifyChange()
        ctx.advance(.05)
        local rows=w.form.rows
        ctx.ok(rows[6].frame:IsVisible() and not rows[4].control:IsEnabled())
        reason=nil
        o.NotifyChange()
        ctx.advance(.05)
        ctx.ok(rows[4].control:IsEnabled() and not rows[6].frame:IsVisible())
    end
    local debug=o.Tree().args.advanced.args.debug
    local set,writes=debug.set,0
    debug.set=function(...) writes=writes+1;return set(...) end
    o.Open("advanced")
    ctx.eq(w.form.rows[1].title:GetText(),"Recording")
    ctx.eq(w.form.rows[4].title:GetText(),"Debug report")
    w.form.rows[3].control:Click()
    ctx.advance(.05)
    ctx.eq(writes,1)
    ctx.ok(debug.get())
    ctx.eq(w.id,"advanced")
    ctx.ok(not w.status)
end)

ct.test("registering seven category identities twice publishes just one launcher",function(ctx)
    local o=ctx.ns.Options
    local game=CreateFrame("Frame",nil,UIParent)
    game:SetSize(480,340)
    local root=Settings.GetCategory("KeepThat")
    ctx.ok(root,"KeepThat Settings launcher registered")
    local children=root:GetSubcategories()
    SettingsPanel=game
    function game:Close(skip) assert(skip); self:Hide() end
    local original,count=o.Open,0
    o.Open=function(id) count=count+1; return original(id) end
    local launch=assert(o.RegisterLaunchers())
    ctx.eq(o.RegisterLaunchers(),launch)
    ctx.eq(Settings.GetCategory("KeepThat"),root)
    ctx.eq(#children,6)
    ctx.eq(root:GetName(),"KeepThat")
    for i,title in ipairs({"Materials","Integrations","Appearance","Advanced","Profiles","About"}) do
        ctx.eq(children[i]:GetName(),title)
    end
    local w=o.window
    -- Detection can change after registration. Resolve it when the player clicks.
    ctx.ns.Integrations={Status=function(key) return {detected=key=="auctionator"} end}
    local target=ct.client=="era" and "integrations" or "integrations/auctionator"
    for i,key in ipairs({"KeepThat Materials","KeepThat profiles","KeepThat integrations"}) do
        local frame=children[({1,5,2})[i]].frame
        frame:SetParent(game)
        frame:SetAllPoints(game)
        game:Show()
        frame:Show()
        ctx.ok(launch.Activate(key))
        ctx.eq(game:IsShown(),false)
        ctx.eq(count,i)
        ctx.eq(o.window,w)
        ctx.eq(w.id,({"materials","profiles",target})[i])
    end
end)

ct.test("report fallback retries the original snapshot without replaying or printing",function(ctx)
    local ns=ctx.ns
    local lib=LibStub("LibThatThat-1.0")
    local make,reader,create=lib.NewCopyWindow,lib.NewMultiline,lib.NewStatus
    local status,history
    lib.NewStatus=function(...) status=create(...);return status end
    lib.NewCopyWindow=function() error("unavailable") end
    lib.NewMultiline=function(...) history=reader(...);return history end
    local said=#ctx.said()
    local calls=0
    ns.Log.SupportReport=function() calls=calls+1;return "Redacted report "..calls end
    ns.Options.Open("advanced")
    local w=ns.Options.window
    w.form.rows[6].buttons[1]:Click()
    ctx.eq(calls,1)
    ctx.ok(history and history.frame:IsVisible(),tostring(ns.Options.fallbackReason))
    ctx.eq(history.edit:GetText(),"Redacted report 1")
    ctx.ok(status.frame:IsShown())
    lib.NewCopyWindow=make
    status.button:Click()
    ctx.eq(history.edit:GetText(),"Redacted report 1")
    ctx.eq(calls,1)
    ctx.eq(#ctx.said(),said)
    history.edit:GetScript("OnEscapePressed")(history.edit)
    ctx.ok(w.frame:IsShown())
    lib.NewMultiline=nil
    ns.Export.Show("Reader","private","diagnostics")
    ctx.eq(w.id,"advanced")
    ctx.ok(status.frame:IsShown())
    ctx.eq(#ctx.said(),said)
end)

ct.test("item cue tint is isolated and follows zero and full opacity",function(ctx)
    local ns=ctx.ns
    local lib=LibStub("LibThatThat-1.0")
    local make=lib.NewItemCue
    local opacity,frame,done={},nil,0
    lib.NewItemCue=function(...)
        local cue=make(...)
        local bind=cue.Bind
        frame=cue.frame
        cue.Bind=function(item,w)
            opacity[#opacity+1]=item.overlay.opacity
            return bind(item,w)
        end
        return cue
    end
    local p=ns.addon.db.profile
    p.maskOpacity=0
    ctx.ok(ns.Adapter.ShowTintSample(p,function() done=done+1 end))
    ctx.eq(opacity[1],0)
    p.maskOpacity=1
    ns.Presentation.Refresh()
    ctx.eq(opacity[#opacity],1)
    ctx.ok(frame:IsVisible())
    ctx.advance(4.1)
    ctx.eq(done,1)
    ctx.ok(not frame:IsVisible())
end)
