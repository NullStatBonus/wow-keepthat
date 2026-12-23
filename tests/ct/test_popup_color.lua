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
    ctx.same(options.rgb,{0,0,0})
    ctx.ns.Export.Close()
end)
