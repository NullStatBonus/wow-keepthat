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


function A.ShowCopyBox(title, text)
    return ns.Export.Show(title,text,"quick")
end

-- Whether the client has an event: true or false from C_EventUtils.IsEventValid, nil when unknown.
function A.EventKnown(event)
    if not A.Has("C_EventUtils.IsEventValid") then return nil end
    local valid = A.Call("C_EventUtils.IsEventValid", event)
    if valid == nil then return nil end
    return valid and true or false
end

function A.LocalMessage(text)
    local frame = A.Resolve("DEFAULT_CHAT_FRAME")
    if frame then A.Call("DEFAULT_CHAT_FRAME.AddMessage", frame, text) end
end

function A.ConfirmClearLog(accept, cancel)
    local lib = ns.Libraries
    if lib and lib.Has and lib.Has("NewConfirmation","NewStatus") then
        A.clearDialog = A.clearDialog or lib.Call("NewConfirmation", A.Resolve("UIParent"), { rgb = { 0, 0, 0 } })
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
                confirm=function() if eligible() then accept() end end, cancel=cancel,
            })
            if ok and opened then return true end
            -- Another confirmation is on screen. Ours never opened, and closing it is not ours to do.
            if ok and reason == "busy" then return false end
            if dialog.Close then pcall(dialog.Close) end
        end
    end
    return false
end

-- Never bind the preview to a real bag button. One cue follows the current
-- appearance, then retires after four seconds without modifying inventory.
local panel, layers, cue, owner, done
local function finishSample()
    panel:Hide()
    local callback=done
    done,owner=nil,nil
    if callback then pcall(callback) end
end

local function paintSample(p)
    local color=p.colors.endgame
    local alpha=p.maskOpacity or ns.defaults.profile.maskOpacity
    local h=assert(cue.Bind({id="sample",title=ns.L["Sample — Endgame tint"],
        badge=("%d%%"):format(math.floor(alpha*100+0.5)),icon=A.ItemIcon(12360) or 134400,
        overlay={color={color.r,color.g,color.b},opacity=alpha,blend="ADD"}},230))
    panel:SetSize(246,h+16)
    ns.Libraries.Call("ApplySurface",layers,p.toastBackgroundOpacity or 0.8,1,1)
end

function A.RefreshTintSample()
    if not owner then return end
    local p=ns.Presentation.Profile()
    if p~=owner or not pcall(paintSample,p) then finishSample() end
end

function A.ShowTintSample(p, onEnd)
    if not (ns.LTTProvider and ns.LTTProvider(17,"NewItemCue","NewPanel","NewIconOverlay")) then return false end
    local ok=pcall(function()
        if not panel then
            panel,layers=ns.Libraries.Call("NewPanel",A.Resolve("UIParent"),{0,0,0})
            panel:Hide()
            panel:SetFrameStrata("FULLSCREEN_DIALOG")
            panel:SetPoint("CENTER")
            panel:SetScript("OnUpdate",function(self,dt)
                self.age=self.age+dt
                if self.age>=4 then finishSample() end
            end)
        end
        if not cue then
            cue=assert(ns.Libraries.Call("NewItemCue",panel,{}))
            cue.frame:SetPoint("TOPLEFT",8,-8)
        end
        if owner then finishSample() end
        paintSample(p)
        panel.age,owner,done=0,p,onEnd
        panel:Show()
    end)
    return ok and panel and panel:IsShown() or false
end
