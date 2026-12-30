-- The size, opacity and color of loot toasts from before the shared notices.
local ct = ...

local function loot(ctx, id, count)
    local link = ("|cffffffff|Hitem:%d::::::::60:::::|h[Item %d]|h|r"):format(id, id)
    ctx.ns.Toast.OnLoot(count and LOOT_ITEM_SELF_MULTIPLE:format(link, count) or LOOT_ITEM_SELF:format(link))
end

-- Listen as another addon does.
local function watch(ctx)
    local seen = {}
    LibStub("LibThatThat-1.0").ObserveNotices("test", function(event, r)
        if r.source == "KeepThat" then seen[#seen + 1] = { event = event, r = r } end
    end)
    ctx.ns.addon.db.profile.toast = true
    function seen.count(event, key)
        local n = 0
        for _, e in ipairs(seen) do if e.event == event and (not key or tostring(e.r.key):find(key, 1, true)) then n = n + 1 end end
        return n
    end
    return seen
end

local function scope(ctx, name) return (ctx.ns.addon.db.global.notices.scopes or {})[name or "Default"] end

local function save(profile, more)
    local profiles = more or {}
    profiles.Default = profile
    return { savedVariables = { KeepThatDB = { profiles = profiles } } }
end

local OLD = { theme = "frostguard", toastScale = 1.5, toastBackgroundOpacity = 0.3, toastTextOpacity = 0.6,
    toastIconOpacity = 0.4, colors = { background = { r = 0.1, g = 0.2, b = 0.3 } } }

-- The player turns on "Show in its own group", which brings back the old place and look.
local function apart(ctx)
    local settings = LibStub("LibThatThat-1.0").NoticeSettings("apart", { saved = {} })
    ctx.eq(settings.SetAddon("KeepThat", { detached = true }), true)
    settings.Release()
end

local function look(ctx)
    local l = ctx.ns.Toast.notices.Look()
    return { l.scale, l.opacity, l.textOpacity, l.iconOpacity, l.color[1], l.color[2], l.color[3] }
end

local EXPECT = { 1.5, 0.3, 0.6, 0.4, 0.1, 0.2, 0.3 }

-- An older version still reads these.
ct.test("the old size, opacity and color stay saved", save({ toastScale = 1.5, toastBackgroundOpacity = 0.3,
    toastTextOpacity = 0.6, toastIconOpacity = 0.4, colors = { background = { r = 0.1, g = 0.2, b = 0.3 } } }), function(ctx)
    for pass = 1, 2 do
        local p = ctx.ns.addon.db.profile
        ctx.eq(p.toastScale, 1.5)
        ctx.eq(p.toastBackgroundOpacity, 0.3)
        ctx.eq(p.toastTextOpacity, 0.6)
        ctx.eq(p.toastIconOpacity, 0.4)
        for part, value in pairs({ r = 0.1, g = 0.2, b = 0.3 }) do
            ctx.eq(p.colors.background[part], value, ("saved color %s on pass %d"):format(part, pass))
        end
        if pass == 1 then ctx.reload() end
    end
end)

ct.test("an existing profile keeps its theme, size, opacity and color", save(OLD, { Craft = { theme = "classic" } }), function(ctx)
    local db = ctx.ns.addon.db
    ctx.eq(scope(ctx).detached, nil, "in the shared stack")
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1, "with the shared look")
    apart(ctx)
    for pass = 1, 2 do
        ctx.same(look(ctx), EXPECT)
        ctx.eq(scope(ctx).own.point, "TOP", "at the old place")
        ctx.eq(ctx.ns.Libraries.Themes().Selected(), "frostguard")
        ctx.eq(ctx.ns.Libraries.Themes().Joined(), false, "the shared theme stays off")
        db:SetProfile("Craft")
        ctx.eq(ctx.ns.Toast.notices.Look().scale, 1, "the other profile has the standard look")
        ctx.eq(ctx.ns.Libraries.Themes().Selected(), "classic")
        db:SetProfile("Default")
        ctx.same(look(ctx), EXPECT)
        ctx.eq(ctx.ns.Libraries.Themes().Selected(), "frostguard")
        if pass == 1 then ctx.reload(); db = ctx.ns.addon.db end
    end
end)

ct.test("a changed look still shows three toasts at once", save({ toastScale = 1.25 }), function(ctx)
    local seen = watch(ctx)
    ctx.ns.Context.Classify = function() return { endgame = { { profession = "alchemy" } } } end
    for _, id in ipairs({ 12360, 12359, 14047, 12800 }) do loot(ctx, id) end
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 3)
end)

ct.test("one changed value keeps the whole old look, whatever other addons use", save({ toastScale = 1.25 }), function(ctx)
    ctx.ns.Toast.notices.SetLook({ opacity = 0.1, textOpacity = 0.2, iconOpacity = 0.3, color = { 1, 0, 0 } }, true)
    apart(ctx)
    ctx.same(look(ctx), { 1.25, 0.8, 1, 1, 0, 0, 0 })
end)

ct.test("a reset look stays after a reload", save(OLD), function(ctx)
    ctx.ns.Toast.notices.SetLook({ scale = false, opacity = false, textOpacity = false, iconOpacity = false, color = false }, false)
    ctx.reload()
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1)
    ctx.eq(ctx.ns.Toast.notices.Look().textOpacity, 1)
    ctx.eq(ctx.ns.addon.db.profile.toastScale, 1.5, "the old value stays saved")
end)

ct.test("the oldest opacity setting still counts", save({ toastOpacity = 0.35 }), function(ctx)
    apart(ctx)
    local l = ctx.ns.Toast.notices.Look()
    ctx.same({ l.opacity, l.textOpacity, l.iconOpacity }, { 0.35, 0.35, 0.35 })
end)

ct.test("the look of KeepThat alone changes no other addon", save(OLD), function(ctx)
    apart(ctx)
    local other = LibStub("LibThatThat-1.0").RegisterNotices("Other", { title = "Other", saved = {} })
    ctx.ns.Toast.notices.SetLook({ scale = 0.7 }, false)
    ctx.eq(other.Look().scale, 1)
    ctx.ns.Toast.notices.SetLook({ scale = 1.1 }, true)
    ctx.eq(other.Look().scale, 1.1)
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 0.7)
end)
