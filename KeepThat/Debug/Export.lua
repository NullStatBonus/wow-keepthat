-- Keep only the supplied, redacted snapshot. Retry never runs the export again.
local _, ns = ...
local L = ns.L
local Export = {}
ns.Export = Export

local controller, factory, pending
local status, history, selectAll

local function clear()
    pending=nil
    if status then status.frame:Hide() end
    if selectAll then selectAll.frame:Hide() end
    if history then
        history.frame:Hide()
        pcall(history.Refresh,history.frame:GetWidth())
    end
end

function Export.Close()
    clear()
    if controller then pcall(controller.Close) end
end

local function present(snapshot)
    local lib = ns.LTTProvider and ns.LTTProvider(17,"NewCopyWindow","NewMultiline")
    if not lib then return false end
    if factory~=lib.NewCopyWindow or not controller then
        controller=ns.Libraries.Call("NewCopyWindow",nil,ns.Libraries.Colored({native=true,
            selectTitle=L["Select all"],closeStyle=ns.Libraries.CloseStyle()}))
        factory=lib.NewCopyWindow
    end
    if type(controller)~="table" then controller=nil; return false end
    local ok,shown=pcall(controller.Show,snapshot.kind,snapshot.title,snapshot.text,snapshot.hint)
    if ok and shown then return true end
    pcall(controller.Close)
    controller=nil
    return false
end

function Export.Show(title, text, kind)
    Export.Close()
    local hint = kind=="quick" and L["Press Ctrl+C to copy."] or L["Press Ctrl+A to select everything, then Ctrl+C to copy."]
    local snapshot={kind=kind or "export",title=title,text=text,hint=hint}
    if present(snapshot) then return true end
    if not (ns.Options and ns.Options.window) then return false end
    pending=snapshot
    ns.Options.Open("advanced")
    return false
end

function Export.Recovery(body,width,view,height)
    if not pending then return height end
    view.OnLeave(clear,"report")
    status=status or assert(ns.Libraries.Call("NewStatus",body))
    local snapshot=pending
    local retry=view.Guard(function()
        if pending==snapshot and present(snapshot) then clear();view.Refresh() end
    end)
    status.frame:SetPoint("TOPLEFT",0,-height-8)
    status.frame:Show()
    height=height+8+status.Render(width,"warning",L["Copy window unavailable"],
        L["The original report is still local."],L["Retry"],retry)
    if not ns.Libraries.Has("NewMultiline") then return height end
    history=history or ns.Libraries.Call("NewMultiline",body,{mode="history",height=160,
        get=function() return pending and pending.text or "" end})
    if not history then return height end
    history.frame:SetPoint("TOPLEFT",0,-height-8)
    history.frame:Show()
    local ok,h=pcall(history.Refresh,width)
    if not ok or not h then history.frame:Hide();return height end
    height=height+8+h
    selectAll=selectAll or ns.Libraries.Call("NewControl",body,{kind="button",title=L["Select all"],
        run=function() if pending then history.SelectAll() end end})
    if not selectAll then return height end
    selectAll.frame:SetPoint("TOPLEFT",0,-height-8)
    selectAll.frame:Show()
    return height+8+selectAll.Refresh(math.min(width,180))
end
