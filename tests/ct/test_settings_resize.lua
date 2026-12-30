-- The settings window at narrow and wide sizes. Kept apart from test_settings_window.lua: at offline level 11 both
-- together need about 290 seconds on Forever, close to the 300 seconds that ct test gives one file.
local ct = ...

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
    for tab=1,4 do
        w.tabs.buttons[tab]:Click()
        for _,width in ipairs({340,580,940}) do
            w.frame:SetSize(width,390)
            w.Refresh()
            ctx.ok(w.frame:IsShown() and not w.status,tostring(o.fallbackReason))
            ctx.eq(p.toast,false)
        end
    end
    w.tabs.buttons[4]:Click()
    local page=w.appearance
    p.toastSound="lsm:Air Horn"
    w.Refresh()
    ctx.ok(w.appearance.missing)
    ns.Adapter.SoundPacks=function() return {["Air Horn"]="test.ogg"} end
    w.Refresh()
    ctx.eq(w.appearance.missing,false)
    ctx.eq(w.appearance,page)
    ctx.eq(p.toastSound,"lsm:Air Horn")
    w.tabs.buttons[2]:Click()
    w.form.rows[2].buttons[1]:Click()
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
        if id=="appearance" then w.tabs.buttons[3]:Click() end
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

ct.test("both About tabs keep the page width of the other pages",function(ctx)
    local ns=ctx.ns
    local o,call,made=ns.Options,ns.Libraries.Call,{}
    ns.Libraries.Call=function(name,...)
        local value,why=call(name,...)
        if name=="NewAbout" or name=="NewForm" then made[#made+1]=value end -- in tab order
        return value,why
    end
    o.Open("about")
    local w=o.window
    w.tabs.buttons[2]:Click()
    ns.Libraries.Call=call
    ctx.eq(#made,2)
    for i=1,2 do
        w.tabs.buttons[i]:Click()
        for _,width in ipairs({940,340}) do
            w.frame:SetSize(width,620)
            w.Refresh()
            local got=(made[i].form or made[i]).frame:GetWidth()
            ctx.ok(width==940 and got==600 or width==340 and got>0 and got<340,"tab "..i.." at "..width..": "..got)
        end
    end
end)
