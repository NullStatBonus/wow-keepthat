-- Loot toast (spec loot-toast, design D6): a short pop-up when the player loots a marked material.
-- LibThatThat's shared notices draw it, in one stack with other addons (Toast.Join). The plain-Lua core
-- (Parse, Handle, Tick) and its own frames remain for a library copy without shared notices.
local _, ns = ...
local L = ns.L

local Toast = {
    MAX = 3,          -- toasts visible at once
    SHOW = 4,         -- seconds a toast lasts
    FADE = 1.5,       -- the last 1.5 seconds fade out
    GLIDE = 0.2,      -- seconds to glide one place when the stack moves
    seen = {},        -- itemID -> true, one toast per item per session
    active = {},      -- visible entries { itemID, count, age, frame }
    queue = {},       -- waiting entries { itemID, count }
    samples = {},
    sampleFree = {},
    free = {},        -- idle frames
    SOUND_COOLDOWN = 2, -- seconds after a real-loot sound during which new toasts stay silent
    seq = 0, -- toasts admitted to the display this session
    skipLogged = {}, -- itemID -> true once its skip line is written
    lastSound = nil,  -- time of the last real-loot sound
    notices = nil,    -- the shared notices handle; nil means KeepThat draws its own toasts
    live = {},        -- itemID -> { itemID, count, name, sound } for each loot notice that waits or shows
    noticeSeq = 0,
    sampleSeq = 0,    -- a new key for each sample notice
}
ns.Toast = Toast

function Toast.Style(p)
    local c = p.colors and p.colors.background or {}
    return {color={c.r or 0,c.g or 0,c.b or 0},scale=p.toastScale or 1,
        background=p.toastBackgroundOpacity or p.toastOpacity or 0.8,
        text=p.toastTextOpacity or p.toastOpacity or 1,icon=p.toastIconOpacity or p.toastTextOpacity or p.toastOpacity or 1}
end

-- itemID, count, name from a chat message; nil when it is not the player's own loot.
function Toast.Parse(message, patterns)
    if type(message) ~= "string" then return nil end
    for _, p in ipairs(patterns or {}) do
        local link, n = message:match(p.pattern)
        if link then
            local id = tonumber(link:match("|Hitem:(%d+)"))
            if id then
                return id, p.multiple and tonumber(n) or 1, link:match("%[(.-)%]")
            end
        end
    end
end

local function record(message)
    if ns.Log and ns.Log.Record then ns.Log.Record("toast", message) end
end

local function profile()
    return ns.addon and ns.addon.db and ns.addon.db.profile or ns.defaults.profile
end

-- Fallback when a frame has no measured height.
Toast.SPACING = 48
Toast.DEFAULT_POSITION = { point = "TOP", x = 0, y = -140 }

function Toast.Position(index, entries)
    local pos = profile().toastPosition or Toast.DEFAULT_POSITION
    local list = entries or Toast.active
    local point = pos.point or "TOP"
    -- The gap between two neighbours depends on which edge the anchor holds: a TOP anchor needs the
    -- upper panel's height, a BOTTOM anchor the lower one's, anything else half of each.
    local function height(e)
        local h = e and e.frame and e.frame.Height and e.frame:Height()
        return type(h) == "number" and h or Toast.SPACING - 8
    end
    local offset = 0
    for i = (index or 1), #list - 1 do
        local upper, lower = height(list[i]), height(list[i + 1])
        local h = point:find("TOP") and upper or point:find("BOTTOM") and lower or (upper + lower) / 2
        offset = offset + h + 8
    end
    return point, pos.x or 0, (pos.y or 0) + offset
end

-- Places every entry of a list (oldest first). A new entry starts at its place; the others glide toward
-- theirs at one spacing per GLIDE seconds as time passes (dt), so nothing jumps. snap places all at once.
function Toast.Layout(list, dt, snap)
    local speed = Toast.SPACING / Toast.GLIDE
    for i, e in ipairs(list) do
        local point, x, y = Toast.Position(i, list)
        if snap or e.y == nil or e.age == 0 then
            e.y = y
        elseif dt and dt > 0 then
            local d, step = y - e.y, speed * dt
            if math.abs(d) <= step then e.y = y else e.y = e.y + (d > 0 and step or -step) end
        end
        e.frame:Place(point, x, e.y)
    end
end

-- Toast look (Codex style review): 280x40, pure black (OLED-safe), 28px icon, neutral title, grey
-- subtitle with only the category word colored, and a thin accent bar in the category color. The whole
-- lifetime fade multiplies independent background and ink layers.
Toast.WIDTH, Toast.HEIGHT = (ns.Presentation or {}).width or 280, (ns.Presentation or {}).height or 40
Toast.FADE_IN = 0.3

local function buildFrame(create, parent, strata)
    -- Each entry moves and fades independently. LTT owns the entire visible row.
    local f = create("Frame", nil, parent)
    f:SetFrameStrata(strata)
    local stack = assert(ns.Libraries.Call("NewToastStack", f, Toast.WIDTH, 1))
    local items = {}
    local function style()
        local options = Toast.Style(profile())
        f:SetScale(options.scale)
        options.scale = 1
        assert(stack.Render(items, options.background, options.text, options.icon, options))
        f:SetSize(Toast.WIDTH, stack.height)
    end
    local function set(ic, title, subtitle, c)
        items[1] = {icon=ic or 134400, text=title, subtitle=subtitle ~= "" and subtitle or nil,
            accent={c.r,c.g,c.b}}
        style()
    end
    return f, set
end

-- The toast's alpha at a given age: a short fade in, hold, then fade out over the last FADE seconds,
-- independent of background and text/icon opacity.
function Toast.Alpha(age)
    local a = 1
    if age < Toast.FADE_IN then a = age / Toast.FADE_IN
    elseif age > Toast.SHOW - Toast.FADE then a = (Toast.SHOW - age) / Toast.FADE end
    a = math.max(0, math.min(1, a))
    return a
end

-- Real frame, replaceable in tests: Toast.factory() returns an object with
-- Set(icon, title, line, color), Place(point, x, y), SetAlpha(a), Show(), Hide().
function Toast.factory(sample)
    local create = ns.Adapter.Resolve("CreateFrame")
    local parent = ns.Adapter.Resolve("UIParent")
    if type(create) ~= "function" then return nil end
    local f, set = buildFrame(create, parent, sample and "FULLSCREEN_DIALOG" or "HIGH")
    f:EnableMouse(false)
    f:Hide()
    return {
        Set = function(_, ic, title, lineText, c) set(ic, title, lineText, c) end,
        Place = function(self, point, x, y)
            if self.placed == point .. ":" .. x .. ":" .. y then return end
            self.placed = point .. ":" .. x .. ":" .. y
            f:ClearAllPoints()
            f:SetPoint(point, parent, point, x, y)
        end,
        SetAlpha = function(_, a)
            f:SetAlpha(a)
        end,
        Height = function() return f:GetHeight() end,
        Show = function() f:Show() end,
        Hide = function() f:Hide() end,
        IsShown = function() return f:IsShown() end,
    }
end

local function content(entry)
    local result = ns.Context.Classify(entry.itemID)
    local _, kind = ns.Wording.Line(result)
    local colors = profile().colors or {}
    local c = colors[kind == "both" and "endgame" or kind] or { r = 1, g = 1, b = 1 }
    local A = ns.Adapter
    local name = (A.ItemName and A.ItemName(entry.itemID)) or entry.name or ("#" .. entry.itemID)
    local sub = ns.Wording.ColoredLine(result, colors, { prefix = false }) or ""
    return A.ItemIcon and A.ItemIcon(entry.itemID), L["%s x%d"]:format(name, entry.count), sub, c
end

-- /kt demo: three sample toasts (endgame, leveling, both), shown whatever the settings say, so the look
-- and position can be checked any time. They fade like real toasts.
Toast.DEMO = {
    { itemID = 12360, count = 1, result = { endgame = { { profession = "blacksmithing" } } } },
    { itemID = 14047, count = 20, result = { leveling = { { profession = "tailoring" } } } },
    { itemID = 12359, count = 5, result = { endgame = { { profession = "blacksmithing" } }, leveling = { { profession = "blacksmithing" } } } },
}

local function recordSound()
    local p = profile()
    local packs = ns.Adapter.SoundPacks and ns.Adapter.SoundPacks()
    local effective = ns.Sounds.Effective and ns.Sounds.Effective(p.toastSound, packs)
    if effective and effective ~= p.toastSound then
        record(("sound %s unavailable; played the default"):format(tostring(p.toastSound)))
    else
        record(("sound %s on %s"):format(tostring(p.toastSound), tostring(p.toastSoundChannel)))
    end
end

-- The chosen toast sound, once (spec loot-toast, "Toast sound"; design D4). Model/Sounds.lua falls back
-- to the default and contains any error.
local function playSound()
    if not (ns.Sounds and ns.Sounds.Play) then return false end
    local p = profile()
    local played = ns.Sounds.Play(p.toastSound, p.toastSoundChannel, ns.Adapter)
    if played and p.toastSound ~= "none" then recordSound() end
    return played
end

-- The chosen sound as a notice plays it; nil for None.
local function noticeSound()
    local S, p = ns.Sounds, profile()
    if not S then return nil end
    local packs = ns.Adapter.SoundPacks and ns.Adapter.SoundPacks()
    local kind, id = S.Resolve(S.Effective(p.toastSound or S.default, packs), packs)
    if not kind then return nil end
    return { [kind == "file" and "file" or "id"] = id, channel = p.toastSoundChannel == "SFX" and "SFX" or "Master" }
end

local function marked(itemID) return ns.Wording.Line(ns.Context.Classify(itemID)) ~= nil end

-- Real loot: one sound per burst. A toast accepted within SOUND_COOLDOWN seconds of the last sound is
-- silent, including toasts that wait in the queue and show later. Unknown time: play, record nothing.
local function chimeReady()
    local now = ns.Adapter.Now and ns.Adapter.Now()
    if type(now) ~= "number" then return true end
    return not (Toast.lastSound and now - Toast.lastSound < Toast.SOUND_COOLDOWN), now
end

function Toast.Chime()
    local ready, now = chimeReady()
    if not ready then return false end
    Toast.lastSound = now or Toast.lastSound
    return playSound()
end

local function clearSamples()
    for _,e in ipairs(Toast.samples) do
        if e.key then Toast.notices.Cancel(e.key)
        else
            e.frame:Hide()
            Toast.sampleFree[#Toast.sampleFree+1]=e.frame
        end
    end
    Toast.samples={}
end

local function sampleContent(d, sample)
    local A, colors = ns.Adapter, profile().colors or {}
    local catalog = ns.Data and ns.Data.Catalog or {}
    local name = (A.ItemName and A.ItemName(d.itemID)) or (catalog.itemNames or {})[d.itemID] or ("#" .. d.itemID)
    return A.ItemIcon and A.ItemIcon(d.itemID), L["Sample — %s x%d"]:format(name, d.count),
        sample == 2 and L["Stock incomplete"] or ns.Wording.ColoredLine(d.result, colors, { prefix = false }) or "",
        colors[d.result.endgame and "endgame" or "leveling"] or { r = 1, g = 1, b = 1 }
end

-- The same type for every sample, and temporary, so no addon keeps it as real loot.
local function sampleNotice(d, sample, sound)
    local icon, title, detail = sampleContent(d, sample)
    Toast.sampleSeq = Toast.sampleSeq + 1
    local key = "sample-" .. Toast.sampleSeq
    local ok, why = Toast.notices.Send({ type = "sample", key = key, title = title, detail = detail,
        image = icon or 134400, sound = sound, temporary = true })
    if ok and why ~= "muted" then Toast.samples[#Toast.samples + 1] = { key = key }; return true end
    record(("sample not shown: %s"):format(tostring(why)))
    return false, why
end

-- only: optional number, show just that many of the samples (1 = the endgame sample, for /kt test toast).
function Toast.Demo(only, sample)
    if #Toast.active>0 or #Toast.queue>0 or next(Toast.live) then return false,"busy" end
    clearSamples()
    for i, d in ipairs(Toast.DEMO) do
        if only and i > only then break end
        if sample then d = Toast.DEMO[sample] end
        if Toast.notices then
            -- Explicit slash demos keep their sound, on the first sample.
            local sound = i == 1 and not sample and noticeSound() or nil
            local ok, why = sampleNotice(d, sample, sound)
            if not ok then return false, why end
            if sound then recordSound() end
        else
        local frame = table.remove(Toast.sampleFree) or Toast.factory(true)
        if not frame then return false end
        frame:Set(sampleContent(d, sample))
        local entry = { itemID = d.itemID, count = d.count, frame = frame, age = 0, demo = true, sample = sample }
        Toast.samples[#Toast.samples + 1] = entry
        frame:SetAlpha(Toast.Alpha(0))
        frame:Show()
        end
    end
    if Toast.notices then return true end
    Toast.Layout(Toast.samples, nil, true)
    if not sample then playSound() end -- explicit slash demos keep their sound
    return true
end

-- Shows queued toasts while there is room. Settings may have changed while one waited, so each is
-- checked again: toasts turned off drops the whole queue, an item no longer marked is dropped.
local function startNext()
    while #Toast.active < Toast.MAX and #Toast.queue > 0 do
        if not profile().toast then
            Toast.queue = {}
            break
        end
        local entry = table.remove(Toast.queue, 1)
        if ns.Wording.Line(ns.Context.Classify(entry.itemID)) then
            local frame = table.remove(Toast.free) or Toast.factory()
            if not frame then
                table.insert(Toast.queue, 1, entry)
                return
            end
            local itemID = entry.itemID
            Toast.seen[itemID] = true
            Toast.seq = Toast.seq + 1
            record(("shown %d"):format(itemID))
            if ns.CheckThat then ns.CheckThat.Report("toast.seq", Toast.seq) end
            entry.frame, entry.age = frame, 0
            frame:Set(content(entry))
            frame:SetAlpha(Toast.Alpha(0))
            Toast.active[#Toast.active + 1] = entry
            if #Toast.samples>0 then clearSamples() end
            frame:Show()
        end
    end
    Toast.Layout(Toast.active)
end

local function find(list, itemID)
    for _, e in ipairs(list) do if e.itemID == itemID then return e end end
end

local function lootItem(r) return tonumber(tostring(r.key):match("^item%-(%d+)%-%d+$")) end

-- A repeat with the same key replaces the notice, sound included, so each count update sends the sound again.
local function sendLoot(entry)
    local icon, title, detail = content(entry)
    return Toast.notices.Send({ type = "marked_loot", key = entry.key, title = title,
        detail = detail, image = icon or 134400, urgency = "normal", sound = entry.sound })
end

local function noticeLoot(itemID, count, name)
    local entry = Toast.live[itemID]
    if entry then
        entry.count = entry.count + count
        sendLoot(entry)
        return true
    end
    local ready, now = chimeReady()
    -- A new key each time: LibThatThat reports the end of an older notice for this item one update late.
    Toast.noticeSeq = Toast.noticeSeq + 1
    entry = { itemID = itemID, count = count, name = name, sound = ready and noticeSound() or nil,
        key = ("item-%d-%d"):format(itemID, Toast.noticeSeq) }
    local ok, why = sendLoot(entry)
    if not ok then
        record(("FAILED: %d not shown: %s"):format(itemID, tostring(why)))
        return false
    end
    -- Muted is the player's choice: no toast of KeepThat's own, and no cooldown for a sound nobody heard.
    if why == "muted" then record(("muted %d"):format(itemID)); return true end
    if #Toast.samples > 0 then clearSamples() end
    Toast.live[itemID] = entry
    if ready then
        Toast.lastSound = now or Toast.lastSound
        entry.soundAt = entry.sound and Toast.lastSound
        if entry.sound then recordSound() end
    end
    return true
end

-- What happened to a notice of KeepThat's, on the update after it.
local ended = { expired = true, cancelled = true, skipped = true, muted = true }
function Toast.OnNotice(event, r)
    if r.temporary then
        for i, e in ipairs(Toast.samples) do
            if ended[event] and e.key == r.key then table.remove(Toast.samples, i); return end
        end
        return
    end
    local itemID = lootItem(r)
    if not itemID then return end
    local entry = Toast.live[itemID]
    if entry and entry.key ~= r.key then entry = nil end
    if event == "shown" then
        if entry then entry.shown = true end
        Toast.seen[itemID] = true
        Toast.seq = Toast.seq + 1
        record(("shown %d"):format(itemID))
        if ns.CheckThat then ns.CheckThat.Report("toast.seq", Toast.seq) end
    elseif ended[event] and entry then
        -- Never shown, so its sound never played and must not silence the next toast.
        if not entry.shown and entry.soundAt and entry.soundAt == Toast.lastSound then Toast.lastSound = nil end
        Toast.live[itemID] = nil
    end
end

-- A looted item. Returns true when it showed, queued or combined into a toast.
function Toast.Handle(itemID, count, name)
    if not profile().toast or not itemID then return false end
    count = count or 1
    if Toast.live[itemID] then return noticeLoot(itemID, count, name) end
    local entry = find(Toast.active, itemID)
    if entry then
        entry.count = entry.count + count
        entry.frame:Set(content(entry))
        return true
    end
    entry = find(Toast.queue, itemID)
    if entry then entry.count = entry.count + count; return true end
    if Toast.seen[itemID] then
        if not Toast.skipLogged[itemID] then
            Toast.skipLogged[itemID] = true
            record(("skipped %d: shown this session"):format(itemID))
        end
        return false
    end
    if not marked(itemID) then return false end
    if Toast.notices then return noticeLoot(itemID, count, name) end
    Toast.queue[#Toast.queue + 1] = { itemID = itemID, count = count, name = name }
    Toast.Chime()
    startNext()
    return true
end

-- Advance time by dt seconds: fade and retire toasts, then show queued ones.
function Toast.Tick(dt)
    for i = #Toast.samples, 1, -1 do
        local e = Toast.samples[i]; e.age = e.age + dt
        if e.age >= Toast.SHOW then e.frame:Hide(); Toast.sampleFree[#Toast.sampleFree + 1] = e.frame; table.remove(Toast.samples, i)
        else e.frame:SetAlpha(Toast.Alpha(e.age)) end
    end
    for i = #Toast.active, 1, -1 do
        local e = Toast.active[i]
        e.age = e.age + dt
        if e.age >= Toast.SHOW then
            e.frame:Hide()
            Toast.free[#Toast.free + 1] = e.frame
            table.remove(Toast.active, i)
        else
            e.frame:SetAlpha(Toast.Alpha(e.age))
        end
    end
    startNext()
    Toast.Layout(Toast.active, dt)
    Toast.Layout(Toast.samples, dt)
end

-- This profile's toast look as shared notices reads it, or nothing when it equals the old defaults. One
-- changed value sends the whole look: LibThatThat fills a missing value from the look of all addons.
local function oldLook(p)
    local b = (p.colors or {}).background or {}
    local text = p.toastTextOpacity or p.toastOpacity or 1
    local look = { scale = p.toastScale or 1, opacity = p.toastBackgroundOpacity or p.toastOpacity or 0.8,
        textOpacity = text, iconOpacity = p.toastIconOpacity or text, color = { b.r or 0, b.g or 0, b.b or 0 } }
    local c = look.color
    if look.scale == 1 and look.opacity == 0.8 and text == 1 and look.iconOpacity == 1
        and c[1] == 0 and c[2] == 0 and c[3] == 0 then return {} end
    return look
end

-- Hands this profile's old toast place and look to shared notices, once per profile (LibThatThat remembers
-- it). A value equal to the default is one the player never chose: AceDB fills it in now and drops it at
-- logout. Then the toast joins the shared stack.
local ruler
local function migratePlace()
    local p, d = profile(), Toast.DEFAULT_POSITION
    local pos = p.toastPosition or d
    local point, x, y = pos.point or d.point, pos.x or d.x, pos.y or d.y
    local old
    local look = oldLook(p)
    if next(look) or p.toastLocked or point ~= d.point or x ~= d.x or y ~= d.y then
        local create, parent = ns.Adapter.Resolve("CreateFrame"), ns.Adapter.Resolve("UIParent")
        ruler = ruler or create("Frame", nil, parent)
        ruler:SetSize(Toast.WIDTH, Toast.HEIGHT)
        ruler:SetScale(p.toastScale or 1)
        ruler:ClearAllPoints()
        ruler:SetPoint(point, parent, point, x, y)
        local why
        old, why = ns.Libraries.Call("CapturePosition", ruler, parent, "TOP")
        ruler:Hide()
        -- Not marked as done, so the next login tries again.
        if not old then record("FAILED: old place not read: " .. tostring(why)); return end
        for k, v in pairs(look) do old[k] = v end
        old.locked = p.toastLocked or nil
    end
    local ok, why = Toast.notices.Migrate(old)
    if ok then record(old and "old place and look kept in shared notices" or "joined the shared stack")
    elseif why ~= "migrated" then record("FAILED: old place not kept: " .. tostring(why)) end
end

-- A copied or reset profile takes the place and look of its new settings; a deleted one leaves none behind.
function Toast.OnProfile(event, name)
    local N = Toast.notices
    if not N then return end
    if event == "OnProfileDeleted" then N.ForgetScope(name); return end
    if event == "OnProfileCopied" then N.CopyScope(name) else N.ForgetScope() end
    migratePlace()
end

-- Follows a profile switch, and drops notices the current settings no longer want.
local function refreshNotices()
    local scope = ns.addon.db:GetCurrentProfile()
    if scope ~= Toast.scope then
        Toast.scope = scope
        Toast.notices.SetScope(scope) -- cancels what waits or shows
        Toast.live = {}
        migratePlace()
    end
    for itemID, entry in pairs(Toast.live) do
        if not profile().toast or not entry.shown and not marked(itemID) then Toast.notices.Cancel(entry.key)
        elseif not entry.shown and entry.sound and profile().toastSound == "none" then
            entry.sound = nil
            sendLoot(entry)
        end
    end
end

function Toast.Refresh()
    if Toast.notices then return refreshNotices() end
    for _, list in ipairs({ Toast.active, Toast.samples }) do
        for i, e in ipairs(list) do
            if e.demo then e.frame:Set(sampleContent(Toast.DEMO[e.sample or i], e.sample))
            else e.frame:Set(content(e)) end
            e.frame:SetAlpha(Toast.Alpha(e.age))
        end
        Toast.Layout(list)
    end
end

-- Where toasts show, for the support report: the player can have set it in another addon.
function Toast.Place()
    local N = Toast.notices
    if not N then return "KeepThat only" end
    local look = N.Look(false)
    if type(look) ~= "table" then return "unknown" end
    if not look.shared then return "own group" end
    local all = (ns.addon.db.global.notices or {}).shared or {}
    -- The player can also give KeepThat another category than loot.
    local category = ((all.addons or {}).KeepThat or {}).category or "loot"
    local id = ((all.categories or {})[category] or {}).display
    return id and (all.displays or {})[id] and "category group" or "shared"
end

-- New session: toasts may show again.
function Toast.Reset()
    Toast.seen = {}
end

function Toast.OnLoot(message)
    local ok, err = pcall(function()
        local id, count, name = Toast.Parse(message, ns.Adapter.LootPatterns())
        if id then Toast.Handle(id, count, name) end
    end)
    if not ok and ns.Log then ns.Log.Failure("toast", err) end
end

-- Drives Tick from the game's frame updates; does nothing when frames are not available.
local function startDriver()
    local create = ns.Adapter.Resolve("CreateFrame")
    if type(create) ~= "function" then return end
    local f = create("Frame")
    f:SetScript("OnUpdate", function(_, dt)
        if #Toast.active > 0 or #Toast.samples > 0 then
            local ok, err = pcall(Toast.Tick, dt)
            if not ok and ns.Log then ns.Log.Failure("toast", err) end
        end
    end)
end

-- At login (Core/Addon.lua): the old place can be measured once the screen has its final size.
function Toast.Join()
    local db = ns.addon.db
    local scope = db:GetCurrentProfile()
    local handle, why = ns.Libraries.Call("RegisterNotices", "KeepThat", {
        title = L["KeepThat"], icon = "Interface\\AddOns\\KeepThat\\Media\\icon.tga",
        saved = db.global, category = "loot", scope = scope,
        valid = function(r)
            local itemID = lootItem(r)
            return not itemID or profile().toast and marked(itemID)
        end,
        notify = function(event, r)
            local ok, err = pcall(Toast.OnNotice, event, r)
            if not ok and ns.Log then ns.Log.Failure("toast", err) end
        end,
    })
    if not handle then
        record("shared notices unavailable: " .. tostring(why or "library"))
        startDriver()
        return false
    end
    Toast.notices, Toast.scope = handle, scope
    migratePlace()
    for _, event in ipairs({ "OnProfileCopied", "OnProfileReset", "OnProfileDeleted" }) do
        db.RegisterCallback(Toast, event, function(_, _, name)
            local ok, err = pcall(Toast.OnProfile, event, name)
            if not ok and ns.Log then ns.Log.Failure("toast", err) end
        end)
    end
    -- A rank-up or a setting can make a waiting toast obsolete.
    ns.Context.OnChange(function() if Toast.notices then refreshNotices() end end)
    return true
end

ns.Start(function(addon)
    addon:RegisterEvent("CHAT_MSG_LOOT", function(_, message) Toast.OnLoot(message) end)
end)
