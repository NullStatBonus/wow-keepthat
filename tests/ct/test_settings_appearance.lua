-- covers: Shared Materials views
local ct = ...

ct.test("the Notices tab shows one silent sample above settings, and Sound plays the cue",function(ctx)
    local ns=ctx.ns
    ns.addon.db.profile.toast=true
    local calls=0
    PlaySound=function() calls=calls+1; return true end
    ns.Adapter.PlaySound=PlaySound
    ns.Options.Open("appearance")
    local w=ns.Options.window
    ctx.click(w.tabs.buttons[2])
    ctx.click(w.form.rows[2].buttons[1])
    ctx.advance(0.1)
    ctx.eq(#ns.Toast.samples,1)
    ctx.eq(calls,0,"the sample is silent")
    local root=LibStub("LibThatThat-1.0").notices.root
    local layers={BACKGROUND=1,LOW=2,MEDIUM=3,HIGH=4,DIALOG=5,FULLSCREEN=6,FULLSCREEN_DIALOG=7,TOOLTIP=8}
    local sample
    for _,place in ipairs({root:GetChildren()}) do
        for _,row in ipairs({place:GetChildren()}) do if row.notice and row:IsVisible() then sample=row end end
    end
    ctx.ok(sample and layers[sample:GetFrameStrata()]>layers[w.frame:GetFrameStrata()],"the sample is above settings")
    local titles={}
    for i,button in ipairs(w.tabs.buttons) do titles[i]=button.title:GetText() end
    ctx.eq(table.concat(titles,"|"),"Theme|Notices|Tooltip and tint|Sound")
    ctx.click(w.tabs.buttons[4])
    w.appearance.audio.play:Click()
    ctx.eq(calls,1)
end)

ct.test("the icon tint sample draws above settings", function(ctx)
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
    previews.tint.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    CreateFrame = create
end)

ct.test("percent edits validate input and discard drafts on Escape or scope change",function(ctx)
    local ns=ctx.ns
    local db=ns.addon.db
    local p=db.profile
    p.mask=true
    ns.Options.Open("appearance")
    local w=ns.Options.window
    ctx.click(w.tabs.buttons[3])
    local row=w.form.rows[8]
    local box=row.inputs.value
    local function draft(text)
        box:SetFocus()
        box:SetText(text)
        box:GetScript("OnTextChanged")(box,true)
    end
    local function press(key) box:GetScript(key)(box) end
    draft("101")
    press("OnEnterPressed")
    ctx.eq(p.maskOpacity,0.5)
    ctx.ok(row.error:GetText()~="")
    press("OnEscapePressed")
    ctx.eq(box:GetText(),"50")
    draft("35")
    press("OnEnterPressed")
    ctx.eq(p.maskOpacity,0.35)
    draft("80")
    db:SetProfile("Second")
    w.Refresh()
    press("OnEnterPressed")
    ctx.eq(p.maskOpacity,0.35)
    ctx.eq(db.profile.maskOpacity,0.5)
end)

ct.test("Appearance initializes numeric sliders",function(ctx)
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
    p.mask=true
    o.Open("home")
    o.Open("appearance")
    o.window.tabs.buttons[3]:Click()
    CreateFrame=create
    ctx.eq(invalid,nil,"slider initialized with non-number")
    ctx.ok(o.window.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    ctx.ok(o.window.form.rows[8].slider)
end)

ct.test("Custom Appearance failure stays in the shared window",function(ctx)
    local o=ctx.ns.Options
    local w=o.window
    local lib=LibStub("LibThatThat-1.0")
    local make=lib.NewForm
    local calls=0
    lib.NewForm=function() calls=calls+1;error("form sentinel") end
    o.Open("appearance")
    ctx.ok(w.frame:IsShown() and not LibStub("AceConfigDialog-3.0",true))
    ctx.eq(w.id,"appearance")
    w.Refresh()
    w.frame:SetSize(480,340)
    ctx.eq(calls,1)
    w.Retry()
    ctx.eq(calls,2)
    lib.NewForm=make
    ctx.ok(w.Retry())
    ctx.ok(w.form and w.frame:IsShown() and not w.status)
    w.frame:SetSize(340,270)
    o.Open("profiles")
    ctx.ok(w.profiles and w==o.window and not LibStub("AceConfigDialog-3.0",true))
    ctx.ok(tostring(o.fallbackReason):find("form sentinel"),tostring(o.fallbackReason))
end)

ct.test("Appearance retries refresh and resize errors using the current profile",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    local w=o.window
    ns.addon.db.profile.mask=true
    o.Open("appearance")
    w.tabs.buttons[3]:Click()
    for _,phase in ipairs({"refresh","resize"}) do
        local arg=o.Tree().args.appearance.args.maskOpacity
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
        ns.addon.db.profile.maskOpacity=0.35
        w.Retry()
        ctx.ok(not w.status)
        w.tabs.buttons[3]:Click()
        ctx.eq(w.form.rows[8].inputs.value:GetText(),"35")
        ctx.ok(not LibStub("AceConfigDialog-3.0",true))
    end
end)

ct.test("LTT color fields ignore cancelled and stale choices and write accepted RGB once",function(ctx)
    local ns=ctx.ns
    local lib=LibStub("LibThatThat-1.0")
    local pick=lib.PickColor
    local accept,cancelled
    lib.PickColor=function(_,apply)
        accept=apply
        return true,function() cancelled=true end
    end
    local o=ns.Options
    o.Open("appearance")
    o.window.tabs.buttons[3]:Click()
    local option=o.Tree().args.appearance.args.color_endgame
    local writes,set=0,option.set
    option.set=function(...) writes=writes+1; set(...) end
    local field=o.window.form.rows[6]
    field.control:Click()
    local stale=accept
    -- Deliver the field hide explicitly. The simulator hides only the parent scroll frame.
    field.frame:Hide()
    o.Open("profiles")
    ctx.ok(cancelled)
    stale({0.2,0.3,0.4})
    ctx.eq(writes,0)
    o.Open("appearance")
    o.window.tabs.buttons[3]:Click()
    field.frame:Show()
    field.control:Click()
    accept({0.2,0.3,0.4})
    accept({0.3,0.4,0.5})
    ctx.eq(writes,1)
    ctx.eq(ns.addon.db.profile.colors.endgame.r,0.2)
    field.control:Click()
    ns.addon.db:SetProfile("Other")
    accept({0.1,0.5,0.7})
    ctx.eq(writes,1)
    lib.PickColor=pick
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
    p.toast=false
    o.Open("appearance")
    local w=o.window
    ctx.click(w.tabs.buttons[4])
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
    blocked("Loot notices are off. Turn them on in Home to change the sound.")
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
    ctx.click(w.tabs.buttons[2])
    local sample=w.form.rows[2].buttons[1]
    local live={itemID=12}
    ns.Toast.live[12]=live
    sample:Click()
    ctx.eq(ns.Toast.live[12],live)
    local busy=notices["Wait for the current loot notices to finish."]
    ctx.eq(busy[2],"Sample busy")
    ns.Toast.live[12]=nil
    busy[3]:Click()
    ctx.eq(#ns.Toast.samples,1)
    ctx.eq(#calls,2)
    ns.Tooltip.Preview=function() return false end
    ns.Adapter.ShowTintSample=function() return false end
    ctx.click(w.tabs.buttons[3])
    local example,show=w.form.rows[1],w.form.rows[2].buttons[1]
    show:Click()
    ctx.ok(notices["The item tooltip could not open."])
    example.control:Click()
    example.menu.buttons[2]:Click()
    show:Click()
    ctx.ok(notices["The icon tint sample could not open."])
    ctx.ok(o.window==w and not w.status)
    lib.NewStatus=create
end)
