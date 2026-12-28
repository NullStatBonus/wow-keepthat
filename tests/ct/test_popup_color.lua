local ct=...
-- Record what each window paints. A solid texture has no color getter.
local function painted(run)
    local seen,create={},CreateFrame
    CreateFrame=function(...)
        local f=create(...)
        local texture=f.CreateTexture
        f.CreateTexture=function(self,...)
            local t=texture(self,...)
            local set=t.SetColorTexture
            t.SetColorTexture=function(region,r,g,b,a)
                if not seen[self] then seen[self]={r,g,b} end
                return set(region,r,g,b,a)
            end
            return t
        end
        return f
    end
    local ok,why=pcall(run)
    CreateFrame=create
    assert(ok,why)
    return seen
end

ct.test("the clear confirmation and copy window are black like settings",function(ctx)
    local dialog
    ctx.ns.addon.db.profile.theme="black"
    ctx.ns.Libraries.Themes().Refresh()
    ctx.ns.Adapter.clearDialog=nil
    local seen=painted(function()
        ctx.ns.Adapter.ConfirmClearLog(function() end)
        dialog=ctx.ns.Adapter.clearDialog
    end)
    ctx.same(seen[dialog.frame],{0,0,0})
    dialog.Close()
    local provider,made,options=ctx.ns.Libraries.Call
    ctx.ns.Libraries.Call=function(name,...)
        local value,why=provider(name,...)
        if name=="NewCopyWindow" then made,options=value,select(2,...) end
        return value,why
    end
    local ok=ctx.ns.Export.Show("Report","text","diagnostics")
    ctx.ns.Libraries.Call=provider
    ctx.ok(ok and made)
    ctx.same(options.style["surface.panel.fill"],{0,0,0})
    ctx.ns.Export.Close()
end)

ct.test("the player picks a theme for every KeepThat window and a profile keeps its own",function(ctx)
    local ns=ctx.ns
    local profile=ns.addon.db.profile
    ctx.eq(profile.theme,"classic")
    local themes=assert(ns.Libraries.Themes())
    ctx.slash("/kt settings appearance")
    local window=assert(ns.Options.window)
    ctx.ok(window.frame:IsVisible())
    ctx.ok(themes.Select("frostguard"))
    ctx.advance(1)
    ctx.eq(ns.addon.db.profile.theme,"frostguard")
    ctx.eq(themes.Selected(),"frostguard")
    ctx.ok(window.frame:IsVisible(),"the window stays open")
    local seen=ns.Libraries.Colored({}).style
    ctx.ok(seen["surface.panel.fill"]==nil,"black does not leak into another theme")
    profile.theme="gone"
    ctx.eq(themes.Selected(),"classic","an unknown theme shows the classic look")
    ctx.eq(profile.theme,"gone","and stays saved")
    profile.theme="black"
    ctx.ok(themes.Refresh())
    ctx.advance(1)
    ctx.eq(themes.Selected(),"black")
    window.Close()
    ctx.assertClean()
end)
