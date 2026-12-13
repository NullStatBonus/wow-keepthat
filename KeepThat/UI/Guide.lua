-- A reusable practice window keeps AceConfig's recycled controls and the active profile untouched.
local _, ns = ...
local L = ns.L
local Guide = {}
ns.Guide = Guide

local function build()
    local gui = LibStub("AceGUI-3.0")
    local w = gui:Create("Frame")
    Guide.window = w
    w:SetTitle(L["KeepThat guide"])
    w:SetWidth(440)
    w:SetHeight(390)
    w:SetLayout("List")
    w:SetStatusText(L["Practice only. Your settings stay the same."])
    local function add(parent, kind, title)
        local c = gui:Create(kind)
        c:SetFullWidth(true)
        if kind == "EditBox" or kind == "CheckBox" then c:SetLabel(title)
        elseif kind == "InlineGroup" then c:SetTitle(title)
        else c:SetText(title) end
        parent:AddChild(c)
        return c
    end
    local marks = add(w, "InlineGroup", L["What to mark"])
    marks:SetLayout("List")
    local endgame = add(marks, "CheckBox", L["Endgame materials"])
    local leveling = add(marks, "CheckBox", L["Leveling materials"])
    local search = add(w, "EditBox", L["Search materials"])
    local result = add(w, "Label", " ")
    local preview = add(w, "Button", L["Preview loot toast"])
    local steps = {
        { id = "marks", target = marks.frame, title = L["What to mark"],
          text = L["Try either category or both. Endgame covers crafting at maximum level. Leveling follows profession progress."] },
        { id = "search", target = search.frame, title = L["Search materials"],
          text = L["Type part of a material name and press Enter. Try Arcanite Bar."] },
        { id = "preview", target = preview.frame, title = L["Preview loot toast"], action = true, side = "TOP",
          text = L["Select Preview loot toast to see a sample without turning on loot notifications."] },
        { id = "finish", target = preview.frame, title = L["Ready to use KeepThat"], side = "TOP",
          text = L["The stripe shows the category. Choose your real settings on Home and look up items in Materials."] },
    }
    local tour, current
    local function enter(id, i)
        current = id
        if not steps[i].target:IsVisible() then tour.Skip() end
    end
    local function close(done)
        current = nil
        if done then ns.addon.db.global.guideComplete = true end
        w:Hide()
        ns.Options.NotifyChange()
    end
    tour = ns.Libraries.Call("NewTutorial", w.frame, 324, steps,
        { back = L["Back"], skip = L["Skip"], next = L["Next"], finish = L["Finish"] }, enter, close)
    if type(tour) ~= "table" or type(tour.Start) ~= "function" or type(tour.Advance) ~= "function"
        or type(tour.Skip) ~= "function" or type(tour.Next) ~= "function" or type(tour.Back) ~= "function" then
        gui:Release(w)
        Guide.window = nil
        return
    end
    w:SetCallback("OnClose", tour.Skip)
    for _, step in ipairs(steps) do
        step.target:HookScript("OnHide", function() if current == step.id then tour.Skip() end end)
    end
    local function find(query)
        for _, match in ipairs(ns.Options.Find(query)) do
            local f = match.flags
            if (f.endgame and endgame:GetValue()) or (f.leveling and leveling:GetValue())
                or not (endgame:GetValue() or leveling:GetValue()) then
                result:SetText(L["%s — %s"]:format(match.name, match.professionName))
                return true
            end
        end
        result:SetText(L['No materials match "%s".']:format(query))
    end
    local function mark()
        result:SetText(" ")
        tour.Advance("marks")
    end
    endgame:SetCallback("OnValueChanged", mark)
    leveling:SetCallback("OnValueChanged", mark)
    search:SetCallback("OnEnterPressed", function(_, _, query)
        if query ~= "" and find(query) then tour.Advance("search") end
    end)
    preview:SetCallback("OnClick", function()
        if current == "finish" then tour.Advance("finish")
        else
            local ok, shown = pcall(ns.Toast.Demo, 1)
            if ok and shown then tour.Advance("preview")
            else result:SetText(L["The preview is unavailable. Select Skip to close the guide."]) end
        end
    end)
    Guide.tour = tour
    function Guide.Replay()
        local p = ns.addon.db.profile
        endgame:SetValue(p.endgame)
        leveling:SetValue(p.leveling)
        search:SetText("")
        result:SetText(" ")
        marks.frame:Show()
        search.frame:Show()
        preview.frame:Show()
        w:Show()
        w:DoLayout()
        return tour.Start()
    end
end

function Guide.Open()
    local ok, opened = pcall(function()
        if not Guide.Replay then build() end
        return Guide.Replay and Guide.Replay()
    end)
    if not ok or not opened then
        if Guide.window then Guide.window:Hide() end
        ns.addon:Print(L["The KeepThat guide is unavailable. You can still use Home and Materials."])
    end
end
