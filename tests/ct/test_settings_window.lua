-- covers: Shared Materials views
local ct = ...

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
