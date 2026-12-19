-- A window with a read-only, selectable text box, so reports can be copied (Ctrl+A, Ctrl+C).
-- Uses AceGUI's standard Frame and MultiLineEditBox.
local _, ns = ...
local L = ns.L

local Export = {}
ns.Export = Export

local window, copy

function Export.Show(title, text, kind)
    local AceGUI = LibStub("AceGUI-3.0")
    kind = kind or "export"
    local hint = kind=="quick" and L["Press Ctrl+C to copy."] or L["Press Ctrl+A to select everything, then Ctrl+C to copy."]
    if window then
        local old = window
        window = nil
        AceGUI:Release(old)
    end
    if copy then pcall(copy.Close); copy = nil end
    if ns.Libraries then
        copy = ns.Libraries.Call("NewCopyWindow", AceGUI)
        if type(copy) == "table" then
            local ok, shown = pcall(copy.Show, kind, title, text, hint)
            if ok and shown then return true end
            pcall(copy.Close)
        end
        copy = nil
    end
    window = AceGUI:Create("Frame")
    window:SetTitle(title)
    window:SetStatusText(hint)
    window:SetLayout("Fill")
    window:SetCallback("OnClose", function(w)
        if window == w then window = nil; AceGUI:Release(w) end
    end)
    local box = AceGUI:Create("MultiLineEditBox")
    box:SetLabel("")
    box:DisableButton(true)
    box:SetText(text)
    box:SetCallback("OnTextChanged", function(b) b:SetText(text) end)
    window:AddChild(box)
    box:SetFocus()
    box:HighlightText()
end
