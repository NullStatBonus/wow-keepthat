-- The only place game functions are called. Every read is guarded and in pcall; a missing
-- function or an error gives nil. Feature modules call these instead of game globals, and
-- tests replace ns.Adapter.env with a fake table.
local _, ns = ...

local A = { env = _G }
ns.Adapter = A

-- Resolves "C_Container.GetContainerItemID" (or a plain global name) in env; nil when missing.
function A.Resolve(path, env)
    local t = env or A.env
    for part in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then return nil end
        local ok, v = pcall(function() return t[part] end)
        if not ok then return nil end
        t = v
    end
    return t
end

-- True when path names a function the client provides.
function A.Has(path, env)
    return type(A.Resolve(path, env)) == "function"
end

-- Calls the function at path; returns its results, or nil when it is missing or errors.
function A.Call(path, ...)
    local f = A.Resolve(path)
    if type(f) ~= "function" then return nil end
    local res = { pcall(f, ...) }
    if not res[1] then return nil end
    return unpack(res, 2, table.maxn(res))
end

-- Seconds since 1970 from the game's clock, or nil. The login line carries it so no two logins look alike.
function A.ServerTime()
    local t = A.Call("GetServerTime") or A.Call("time")
    return type(t) == "number" and math.floor(t) or nil
end

-- AceDB-3.0 minor 33's character key, "Name - Realm" (UnitName and GetRealmName, realm spaces kept), used
-- to find a profile choice saved before AceDB 40 changed the key on WoW Forever (Model/ProfileKey.lua).
-- nil when either part is missing or empty.
function A.LegacyCharacterKey()
    local name = A.Call("UnitName", "player")
    local realm = A.Call("GetRealmName")
    if type(name) ~= "string" or name == "" or type(realm) ~= "string" or realm == "" then return nil end
    return name .. " - " .. realm
end

-- Whether PLAYER_LOGIN has fired (IsLoggedIn); nil when the client cannot say.
function A.LoggedIn()
    local v = A.Call("IsLoggedIn")
    if v == nil then return nil end
    return v and true or false
end

-- Profession name keys by skill line ID (the same on both clients).
A.SKILL_LINES = {
    [171] = "alchemy", [164] = "blacksmithing", [333] = "enchanting", [202] = "engineering",
    [165] = "leatherworking", [197] = "tailoring", [185] = "cooking", [129] = "firstaid", [186] = "mining",
}

-- Known professions and their ranks: { [profession] = rank }. Forever has C_SkillInfo (with skill line
-- IDs); Classic Era has the GetSkillLineInfo globals, which give only localized names, so those are
-- matched against the localized names of the same skill lines. Also returns the names of the headers
-- still collapsed while reading (their rows were not read: with visibleOnly, or without ExpandSkillHeader)
-- and the header each profession sits under: { [profession] = header name }.
function A.ProfessionSkills(visibleOnly)
    local out = {}
    local byID = A.Resolve("C_SkillInfo.GetSkillLineInfoByID")
    if type(byID) == "function" then
        for id, key in pairs(A.SKILL_LINES) do
            local ok, info = pcall(byID, id)
            local rank = ok and type(info) == "table" and (info.skillLineRank or info.rank) or nil
            if type(rank) == "number" and rank > 0 then out[key] = rank end
        end
        if next(out) then return out, {}, {} end
    end
    local num = A.Resolve("C_SkillInfo.GetNumSkillLines") or A.Resolve("GetNumSkillLines")
    local info = A.Resolve("C_SkillInfo.GetSkillLineInfo") or A.Resolve("GetSkillLineInfo")
    if type(num) ~= "function" or type(info) ~= "function" then return out, {}, {} end
    local names = A.SkillLineNames()
    local function count()
        local ok, n = pcall(num)
        return ok and type(n) == "number" and n or nil
    end
    local function header(i)
        local ok, name, isHeader, isExpanded = pcall(info, i)
        if ok and type(name) == "table" then -- Forever's SkillLineAttributes has isCollapsed, not isExpanded
            local t = name
            name, isHeader = t.skillLineName or t.name, t.isHeader
            if t.isExpanded ~= nil then isExpanded = t.isExpanded else isExpanded = t.isCollapsed == false end
        end
        return ok and isHeader and name or nil, isExpanded
    end
    local n = count()
    if not n then return out, {}, {} end
    -- Classic Era lists only the rows under expanded headers. Unless visibleOnly, expand the collapsed
    -- ones bottom-up, read, then collapse each again, found by name (so one failed collapse cannot
    -- shift the others). This changes the Skills list, which fires SKILL_LINES_CHANGED; the skill
    -- event handler reads visibleOnly, which never changes it, so it cannot loop.
    local expand = A.Resolve("C_SkillInfo.ExpandSkillHeader") or A.Resolve("ExpandSkillHeader")
    local collapse = A.Resolve("C_SkillInfo.CollapseSkillHeader") or A.Resolve("CollapseSkillHeader")
    local collapsed, hidden, under = {}, {}, {}
    for i = n, 1, -1 do
        local name, isExpanded = header(i)
        if name and not isExpanded then
            if not visibleOnly and type(expand) == "function" and type(collapse) == "function" and pcall(expand, i) then
                collapsed[name] = true
            else
                hidden[name] = true
            end
        end
    end
    if next(collapsed) then n = count() or n end
    local current
    for i = 1, n do
        local okLine, name, isHeader, _, rank = pcall(info, i)
        if okLine and type(name) == "table" then -- C_SkillInfo returns a table
            name, isHeader, rank = name.skillLineName or name.name, name.isHeader, name.skillLineRank or name.rank
        end
        if okLine and isHeader then current = name end
        local key = okLine and not isHeader and names[name]
        if key and type(rank) == "number" then out[key] = rank; under[key] = current end
    end
    for _ = 1, 20 do
        if not next(collapsed) then break end
        local found
        for i = 1, count() or n do
            local name, isExpanded = header(i)
            if name and collapsed[name] then
                collapsed[name] = nil
                if isExpanded then pcall(collapse, i) end
                found = true
                break
            end
        end
        if not found then break end
    end
    return out, hidden, under
end

-- The apprentice spell of each profession; its spell name is the profession's localized name on both
-- clients (GetSpellInfo / C_Spell.GetSpellName), which is what Era's GetSkillLineInfo returns.
A.PROFESSION_SPELLS = {
    alchemy = 2259, blacksmithing = 2018, enchanting = 7411, engineering = 4036, leatherworking = 2108,
    tailoring = 3908, cooking = 2550, firstaid = 3273, mining = 2575,
}

-- Localized profession name -> key. English names always work; the client's own names are added from
-- its trade skill display names (Forever) or the profession spells' names (both clients).
function A.SkillLineNames()
    local out = {
        Alchemy = "alchemy", Blacksmithing = "blacksmithing", Enchanting = "enchanting", Engineering = "engineering",
        Leatherworking = "leatherworking", Tailoring = "tailoring", Cooking = "cooking", ["First Aid"] = "firstaid",
        Mining = "mining",
    }
    local display = A.Resolve("C_TradeSkillUI.GetTradeSkillDisplayName")
    if type(display) == "function" then
        for id, key in pairs(A.SKILL_LINES) do
            local ok, name = pcall(display, id)
            if ok and type(name) == "string" and name ~= "" then out[name] = key end
        end
    end
    local spellName = A.Resolve("C_Spell.GetSpellName") or A.Resolve("GetSpellInfo")
    if type(spellName) == "function" then
        for key, spell in pairs(A.PROFESSION_SPELLS) do
            local ok, name = pcall(spellName, spell)
            if ok and type(name) == "string" and name ~= "" then out[name] = key end
        end
    end
    return out
end

-- The client's localized profession names: { [profession] = name }, from the trade skill display names
-- (Forever) or the profession spells' names (both clients). Missing names are left out.
function A.ProfessionDisplayNames()
    local out = {}
    local display = A.Resolve("C_TradeSkillUI.GetTradeSkillDisplayName")
    if type(display) == "function" then
        for id, key in pairs(A.SKILL_LINES) do
            local ok, name = pcall(display, id)
            if ok and type(name) == "string" and name ~= "" then out[key] = name end
        end
    end
    local spellName = A.Resolve("C_Spell.GetSpellName") or A.Resolve("GetSpellInfo")
    if type(spellName) == "function" then
        for key, spell in pairs(A.PROFESSION_SPELLS) do
            if not out[key] then
                local ok, name = pcall(spellName, spell)
                if ok and type(name) == "string" and name ~= "" then out[key] = name end
            end
        end
    end
    return out
end


-- A small dialog with the text selected in an edit box, ready for Ctrl+C (the game's StaticPopup with
-- an edit box, the standard pattern for copying a link). Escape or Enter closes it.
local COPY = "KEEPTHAT_COPY_LINK"
local function copyEditBox(dialog)
    return dialog and (dialog.editBox or dialog.EditBox or (dialog.GetEditBox and dialog:GetEditBox()))
end

-- title: the popup's first line; a grey "Press Ctrl+C to copy." line is added under it.
function A.ShowCopyBox(title, text)
    local dialogs = A.Resolve("StaticPopupDialogs")
    local show = A.Resolve("StaticPopup_Show")
    if type(dialogs) ~= "table" or type(show) ~= "function" then return false end
    if not dialogs[COPY] then
        dialogs[COPY] = {
            text = "%s", button1 = A.Resolve("CLOSE") or "Close",
            hasEditBox = true, editBoxWidth = 350,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
            OnShow = function(dialog, data)
                local box = copyEditBox(dialog)
                if box then
                    box:SetText(data or "")
                    box:SetFocus()
                    box:HighlightText()
                end
            end,
            OnHide = function(dialog)
                local box = copyEditBox(dialog)
                if box then box:ClearFocus() end
            end,
            EditBoxOnEnterPressed = function(box) box:GetParent():Hide() end,
            EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
            -- An accidental edit would change the link: put it back, selected again. Our own SetText
            -- leaves the text equal, so this only acts on a real edit. (StaticPopup passes the dialog's
            -- data as the second argument, not a user-input flag.)
            EditBoxOnTextChanged = function(box)
                local dialog = box:GetParent()
                local want = dialog and dialog.data
                if want and box:GetText() ~= want then box:SetText(want); box:HighlightText() end
            end,
        }
    end
    local hint = ns.L and ns.L["Press Ctrl+C to copy."] or "Press Ctrl+C to copy."
    return (pcall(show, COPY, ("%s\n|cffaaaaaa%s|r"):format(title, hint), nil, text))
end

-- A button in an AceGUI Frame's footer, left of its Close button (same Blizzard template and size),
-- shown only while wanted. The status bar beside it is narrowed while it shows. AceGUI pools its
-- windows across addons, so one cleanup runs on the window's OnRelease callback (which AceGUI fires
-- whenever it releases a window, including Close and Escape), on a change of window, and when no
-- window is open: the button never stays in another addon's window.
local footer = {}

local function footerCleanup()
    local b = footer.button
    if b then
        b:Hide()
        b:SetScript("OnClick", nil)
    end
    if footer.statusbg then footer.statusbg:SetPoint("BOTTOMRIGHT", -132, 15) end
    footer.widget, footer.statusbg = nil, nil
end
A.FooterCleanup = footerCleanup

function A.FooterButton(widget, text, onClick, show)
    local frame = type(widget) == "table" and widget.frame
    if type(frame) ~= "table" then
        footerCleanup()
        return false
    end
    local create = A.Resolve("CreateFrame")
    if type(create) ~= "function" then return false end
    if footer.widget and footer.widget ~= widget then footerCleanup() end
    if not footer.button then
        footer.button = create("Button", nil, frame, "UIPanelButtonTemplate")
        footer.button:SetSize(100, 20)
    end
    local b = footer.button
    if footer.widget ~= widget then
        footer.widget = widget
        b:SetParent(frame)
        b:ClearAllPoints()
        b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -131, 17)
        if type(widget.SetCallback) == "function" then
            widget:SetCallback("OnRelease", function() footerCleanup() end)
        end
    end
    local statusbg = widget.statustext and widget.statustext.GetParent and widget.statustext:GetParent()
    footer.statusbg = statusbg
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    if show then
        b:Show()
        if statusbg then statusbg:SetPoint("BOTTOMRIGHT", -236, 15) end
    else
        b:Hide()
        if statusbg then statusbg:SetPoint("BOTTOMRIGHT", -132, 15) end
    end
    return true
end

-- Whether the client has an event: true or false from C_EventUtils.IsEventValid, nil when unknown.
function A.EventKnown(event)
    if not A.Has("C_EventUtils.IsEventValid") then return nil end
    local valid = A.Call("C_EventUtils.IsEventValid", event)
    if valid == nil then return nil end
    return valid and true or false
end

-- Closes the game's Settings window (SettingsPanel, or the older InterfaceOptionsFrame).
-- True when one was asked to close; nil when neither frame exists.
function A.CloseGameSettings()
    for _, name in ipairs({ "SettingsPanel", "InterfaceOptionsFrame" }) do
        local frame = A.Resolve(name)
        if type(frame) == "table" then
            if A.Has("HideUIPanel") then
                A.Call("HideUIPanel", frame)
            elseif type(frame.Hide) == "function" then
                pcall(frame.Hide, frame)
            end
            return true
        end
    end
    return nil
end

-- Native confirmation, with no write when unavailable or cancelled.
function A.ConfirmClearLog(accept)
    local lib = ns.Libraries
    if lib and lib.Has and lib.Has("NewConfirmation","NewStatus") then
        A.clearDialog = A.clearDialog or lib.Call("NewConfirmation", A.Resolve("UIParent"))
        local dialog = A.clearDialog
        if dialog and dialog.Open then
            local db = ns.addon.db
            local lines, profile = db.global.log, db.profile
            local count, last, failures = #lines, lines[#lines], ns.Log.failures
            local failureCount = #failures
            local function eligible()
                return db.profile == profile and db.global.log == lines and #lines == count
                    and lines[count] == last and failures == ns.Log.failures and #failures == failureCount,
                    ns.L["Diagnostics or settings changed. Cancel and try again."]
            end
            local ok, opened, reason = pcall(dialog.Open,{
                title=ns.L["Clear debug log?"], summary=ns.L["Clear %d recorded lines and all diagnostic failures?"]:format(count),
                label=ns.L["Warning"], reason=ns.L["This cannot be undone. Your settings and items stay unchanged."],
                confirmTitle=ns.L["Clear log"], cancelTitle=ns.L["Cancel"], canConfirm=eligible,
                confirm=function() if eligible() then accept() end end,
            })
            if ok and (opened or reason == "busy") then return true end
            if dialog.Close then pcall(dialog.Close) end
        end
    end
    local dialogs = A.Resolve("StaticPopupDialogs")
    if type(dialogs) ~= "table" then return false end
    dialogs.KEEPTHAT_CLEAR_LOG = {
        text = ns.L["Clear recorded diagnostics? Gameplay data and settings are retained."],
        button1 = ns.L["Clear"], button2 = ns.L["Cancel"],
        OnAccept = function() accept() end, timeout = 0, whileDead = true, hideOnEscape = true,
        preferredIndex = 3,
    }
    return A.Call("StaticPopup_Show", "KEEPTHAT_CLEAR_LOG") ~= nil
end

-- A private tint sample. Never attaches to an inventory button or changes its classification.
local tintSample, tintLayers
local function paintSample(tint, p)
    local alpha = p.maskOpacity or 0.15
    if alpha == 0 then tint:Hide(); return end
    local c = p.colors.endgame
    tint:SetColorTexture(c.r, c.g, c.b, alpha)
    tint:Show()
end
function A.ShowTintSample(p, onEnd)
    local ok = pcall(function()
        if not tintSample then
            local parent = A.Resolve("UIParent")
            if ns.Libraries then tintSample, tintLayers = ns.Libraries.Call("NewPanel", parent, { 0, 0, 0 }) end
            tintSample = tintSample or A.Call("CreateFrame", "Frame", nil, parent)
            if not tintSample then return end
            tintSample:SetFrameStrata("FULLSCREEN_DIALOG")
            tintSample:SetSize(180, 64); tintSample:SetPoint("CENTER")
            local icon = tintSample:CreateTexture(nil, "ARTWORK")
            icon:SetSize(28, 28); icon:SetPoint("LEFT", 8, 0); icon:SetTexture(134400)
            tintSample.tint = tintSample:CreateTexture(nil, "OVERLAY")
            tintSample.tint:SetAllPoints(icon); tintSample.tint:SetBlendMode("ADD")
            local text = tintSample:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            text:SetPoint("LEFT", 44, 0); text:SetWidth(128); text:SetTextColor(0.667, 0.667, 0.667); text:SetText(ns.L["Sample — Endgame tint"])
            tintSample:SetScript("OnUpdate", function(self, dt)
                self.age = self.age + dt
                if self.age >= 4 then
                    self:Hide()
                    local done = self.onEnd
                    self.onEnd = nil
                    if done then pcall(done) end
                else
                    local current = ns.Presentation and ns.Presentation.Profile() or p
                    paintSample(self.tint, current)
                end
            end)
        end
        if tintSample and type(tintLayers) == "table" then
            ns.Libraries.Call("ApplySurface", tintLayers, p.toastBackgroundOpacity or 0.8, 1, 1)
        end
        paintSample(tintSample.tint, p)
        tintSample.age = 0; tintSample.onEnd = onEnd; tintSample:Show()
    end)
    if not (ok and tintSample) then return false end
    local okShown, shown = pcall(tintSample.IsShown, tintSample)
    return okShown and shown == true
end

-- Font objects are client-owned. Prefer the requested role, then the game's normal font.
function A.FontName(preferred)
    for _, name in ipairs({ preferred, "GameFontHighlightSmall", "GameFontNormal" }) do
        if A.Resolve(name) then return name end
    end
    return nil
end

-- AceGUI pools standalone windows. Restore the old backdrop before another addon borrows it.
function A.StyleSettings(widget)
    if not widget or widget.keepThatStyle or not widget.OnRelease then return end
    local f, release = widget.frame, widget.OnRelease
    if not f or not (f.GetBackdrop and f.SetBackdrop and f.GetBackdropColor and f.GetBackdropBorderColor) then return end
    local backdrop, fill, border = f:GetBackdrop(), { f:GetBackdropColor() }, { f:GetBackdropBorderColor() }
    widget.keepThatStyle = true
    function widget:OnRelease()
        self.keepThatStyle, self.OnRelease = nil, release
        f:SetBackdrop(backdrop)
        f:SetBackdropColor(unpack(fill))
        f:SetBackdropBorderColor(unpack(border))
        release(self)
    end
    local pixel = "Interface\\Buttons\\WHITE8X8"
    f:SetBackdrop({ bgFile = pixel, edgeFile = pixel, edgeSize = 1 })
    f:SetBackdropColor(0, 0, 0, 0.8)
    f:SetBackdropBorderColor(0.32, 0.32, 0.34, 1)
end

-- LibThatThat 1.0.5 puts a text label in a 30px action. Replace only that
-- window's close control until the library supplies its native button (#7).
function A.SettingsCloseButton(view)
    if view.close then return end
    pcall(function()
        for _, child in ipairs({ view.frame:GetChildren() }) do
            if child:GetWidth() == 30 and child.title and child.title.GetText and child.title:GetText() == "X" then
                local close = A.Call("CreateFrame", "Button", nil, view.frame, "UIPanelCloseButton")
                if not close then return end
                close:SetPoint("TOPRIGHT", view.frame, "TOPRIGHT", -11, -11)
                close:SetScript("OnClick", function() view.Close() end)
                child:Hide()
                view.close = close
                return
            end
        end
    end)
end

-- Let the same Ace widget handle both generations of Blizzard's color picker.
local picker
function A.PickColor(rgb, apply)
    local ok = pcall(function()
        local gui = LibStub("AceGUI-3.0")
        picker = picker or gui:Create("ColorPicker")
        picker.frame:Hide()
        picker:SetColor(rgb[1],rgb[2],rgb[3],1)
        local function update(_,_,r,g,b) apply({r,g,b}) end
        picker:SetCallback("OnValueChanged",update)
        picker:SetCallback("OnValueConfirmed",update)
        picker.frame:Click()
    end)
    return ok
end

-- Use the amount slot already allocated by the shared range row. Preserve
-- the slider, keyboard access and the host's validation in a single field.
function A.EditPercent(row, field)
    local box = A.Call("CreateFrame","EditBox",nil,row.frame,"InputBoxTemplate")
    if not box then return end
    box:SetAutoFocus(false)
    box:SetSize(34,24)
    box:SetMaxLetters(5)
    box:SetPoint("LEFT",row.amount,"LEFT",4,0)
    local suffix = row.frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    suffix:SetPoint("LEFT",box,"RIGHT",1,0)
    suffix:SetText("%")
    local owner, problem
    local function report(text)
        if problem == text then return end
        problem = text
        row.error:SetText(text or "")
        ns.Options.NotifyChange()
    end
    local function restore()
        owner = nil
        box:ClearFocus()
        report(nil)
        box:SetText(tostring(field.get()))
    end
    box:SetScript("OnEditFocusGained",function() owner=field.scope(); box:HighlightText() end)
    box:SetScript("OnEscapePressed",restore)
    box:SetScript("OnHide",restore)
    box:SetScript("OnEnterPressed",function()
        if owner ~= field.scope() or field.disabled() then restore(); return end
        local n = tonumber(box:GetText():match("^%d+$") or "")
        if not n or n < field.min or n > field.max or n % field.step ~= 0 then
            report(ns.L["Enter a value from %d to %d in steps of %d."]:format(field.min,field.max,field.step))
            return
        end
        if field.get() ~= n then field.set(n) end
        restore()
    end)
    local refresh = row.Refresh
    row.Refresh = function(discard)
        refresh(discard)
        row.amount:Hide()
        local disabled = field.disabled()
        box:EnableMouse(not disabled)
        box:SetAlpha(disabled and 0.48 or 1)
        if discard or disabled or owner ~= field.scope() or not box:HasFocus() then restore()
        elseif problem then row.error:SetText(problem) end
    end
    row.input = box
end
