-- Local shared presentation contract, version 1. No sibling addon dependency.
local _, ns = ...
local L = ns.L
local P = { version = 1, spacing = 8, padding = 8, contentPadding = 12, sectionGap = 16,
    width = 280, height = 40, icon = 28, keys = {}, pages = { home = true, materials = true,
        integrations = true, appearance = true, profiles = true, advanced = true, about = true } }
ns.Presentation = P
function P.Profile()
    return ns.addon and ns.addon.db and ns.addon.db.profile or ns.defaults.profile
end
function P.Migrate(p)
    -- Leave the legacy key intact; both effective layers inherit its exact alpha once per profile.
    local old = type(p.toastOpacity) == "number" and p.toastOpacity or nil
    if p.toastBackgroundOpacity == nil then p.toastBackgroundOpacity = old or 0.8 end
    if p.toastTextOpacity == nil then p.toastTextOpacity = old or 1 end
end
-- Every window was black before 1.1.0, so nothing was saved for it. Write that into each saved profile once,
-- before AceDB fills in the new default. sv is the raw saved table; nil for a new player.
function P.KeepBlack(sv)
    if type(sv) ~= "table" or type(sv.global) == "table" and sv.global.classicStart then return end
    if type(sv.profiles) ~= "table" then sv.profiles = {} end
    if type(sv.profiles.Default) ~= "table" then sv.profiles.Default = {} end
    for _, p in pairs(sv.profiles) do
        if type(p) == "table" and p.theme == nil then p.theme = "black" end
    end
end
function P.Scope()
    local db = ns.addon and ns.addon.db
    if ns.TestSettings and ns.TestSettings.State() == "on" then return L["Test settings"] end
    local current = db and db.GetCurrentProfile and db:GetCurrentProfile()
    if not current or current == "Default" then return L["Shared settings"] end
    if not db.keys or current == db.keys.char then return L["This character"] end
    return L["Named profile"]
end
function P.Refresh()
    if ns.Context then ns.Context.Invalidate() end
    if ns.Toast and ns.Toast.Refresh then ns.Toast.Refresh() end
    if ns.Adapter and ns.Adapter.RefreshSamples then ns.Adapter.RefreshSamples() end
    if ns.Options and ns.Options.NotifyChange then ns.Options.NotifyChange() end
end
-- An on/off switch of the active profile.
local function entry(key, storage, default)
    local e = { storage = storage, type = "boolean", default = default, scope = "active profile", refresh = P.Refresh }
    function e.get()
        local v = P.Profile()[storage]
        if v == nil then return default end
        return v
    end
    function e.set(v) P.Profile()[storage] = v; return true end
    P.keys[key] = e
end
entry("toast", "toast", false)
entry("tooltip", "tooltip", true)
entry("stock.reminder", "stockReminder", true)
-- The look of loot toasts, in percent. Shared notices owns it; the old saved values stay for KeepThat's own toast.
local function look(key, field, storage, min, max, default)
    local e = { type = "integer", min = min, max = max, scope = "active profile", refresh = P.Refresh }
    function e.get()
        local v
        if ns.Toast and ns.Toast.notices then v = ns.Toast.notices.Look()[field]
        else
            local p = P.Profile()
            v = p[storage]
            if v == nil and field == "iconOpacity" then v = p.toastTextOpacity end
            if v == nil and field ~= "scale" then v = p.toastOpacity end
        end
        return math.floor((v or default) * 100 + 0.5)
    end
    function e.set(v)
        -- Icons follow the text until edited. A new text opacity must not change them.
        local icon = field == "textOpacity" and P.keys["appearance.toast.icon-opacity"].get() / 100 or nil
        local notices = ns.Toast and ns.Toast.notices
        if notices then
            local ok = notices.SetLook({ [field] = v / 100, iconOpacity = field == "iconOpacity" and v / 100 or icon })
            -- In the shared stack this changes every compatible addon, so /kt set says it.
            return ok, notices.Look().shared
        end
        local p = P.Profile()
        if icon and p.toastIconOpacity == nil then p.toastIconOpacity = icon end
        p[storage] = v / 100
        return true
    end
    P.keys[key] = e
end
look("appearance.toast.background-opacity", "opacity", "toastBackgroundOpacity", 0, 100, 0.8)
look("appearance.toast.text-opacity", "textOpacity", "toastTextOpacity", 0, 100, 1)
look("appearance.toast.icon-opacity", "iconOpacity", "toastIconOpacity", 0, 100, 1)
look("appearance.toast.scale", "scale", "toastScale", 25, 250, 1)
entry("appearance.toast.locked", "toastLocked", false)
do
    local e = P.keys["appearance.toast.locked"]
    local get, set = e.get, e.set
    function e.get()
        if ns.Toast and ns.Toast.notices then return ns.Toast.notices.Look().locked end
        return get()
    end
    function e.set(v)
        if ns.Toast and ns.Toast.notices then return ns.Toast.notices.SetLook({ locked = v }) end
        set(v)
        return true
    end
end
function P.Value(key)
    local e = P.keys[key]
    if not e then return end
    if e.type == "boolean" then return e.get() and "on" or "off" end
    return tostring(e.get())
end
function P.Syntax(key)
    local e = P.keys[key]
    if not e then return L["Unknown setting. Type /kt get."] end
    if e.type == "boolean" then return L["Wrong value. Use on or off."] end
    return L["Wrong value. Use a whole number from %d to %d."]:format(e.min, e.max)
end
function P.Set(key, raw)
    local e, v = P.keys[key], nil
    if e and e.type == "boolean" then v = ({ on = true, off = false })[tostring(raw):lower()]
    elseif e then
        v = tonumber(raw)
        if v and (v ~= math.floor(v) or v < e.min or v > e.max) then v = nil end
    end
    if v == nil then return false, P.Syntax(key) end
    local ok, everyone = e.set(v)
    if not ok then return false, L["The setting could not be changed."] end
    e.refresh()
    return true, L["%s = %s"]:format(key, P.Value(key)),
        everyone == true and L["All compatible addons use this value for their notices."] or nil
end
-- Every setting as "key = value".
function P.List()
    local keys, out = {}, {}
    for k in pairs(P.keys) do keys[#keys + 1] = k end
    table.sort(keys)
    for i, k in ipairs(keys) do out[i] = L["%s = %s"]:format(k, P.Value(k)) end
    return out
end
function P.Status(topic)
    local out = { P.Scope() }
    local p = P.Profile()
    if not topic or topic == "" then
        local function flag(on) return on and L["on"] or L["off"] end
        out[1] = L["%s · Endgame %s · Leveling %s"]:format(out[1], flag(p.endgame), flag(p.leveling))
        local ok, st = pcall(function() return ns.StockRecorder.State() end)
        if not ok or type(st) ~= "table" or not st.missing or not st.unavailable or not st.characters then
            out[2] = L["Stock is not known yet."]
        elseif st.unavailable.bank or st.unavailable.mail then
            out[2] = L["Stock is incomplete. A source is unavailable."]
        elseif #st.missing > 0 then
            out[2] = L["Stock is incomplete. Visit the bank or mailbox."]
        elseif st.characters == 1 then
            out[2] = L["Stock counted for 1 character."]
        else
            out[2] = L["Stock counted for %d characters."]:format(st.characters)
        end
        out[3] = L["Use /kt status all for settings or /kt status stock for character details."]
        return out
    end
    if topic == "diagnostics" then
        out[2] = p.debug and L["Debug recording is on."] or L["Debug recording is off."]
        out[3] = L["Recorded lines: %d"]:format(#(ns.addon.db.global.log or {}))
        return out
    elseif topic == "domain" then
        out[2] = p.endgame and L["Endgame materials are on."] or L["Endgame materials are off."]
        out[3] = p.leveling and L["Leveling materials are on."] or L["Leveling materials are off."]
        return out
    end
    for _, line in ipairs(P.List()) do out[#out + 1] = line end
    if topic == "appearance" then return out end
    if ns.Options then for _, row in ipairs(ns.Options.INTEGRATIONS) do
        out[#out + 1] = L["%s: %s"]:format(row.name, ns.Options.StatusText(row.key))
    end end
    return out
end
