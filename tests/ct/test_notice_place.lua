-- Where loot toasts show: the shared stack or KeepThat's own place.
local ct = ...

local function loot(ctx, id, count)
    local link = ("|cffffffff|Hitem:%d::::::::60:::::|h[Item %d]|h|r"):format(id, id)
    ctx.ns.Toast.OnLoot(count and LOOT_ITEM_SELF_MULTIPLE:format(link, count) or LOOT_ITEM_SELF:format(link))
end

local function bus() return LibStub("LibThatThat-1.0").notices end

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

-- The player turns on "Show in its own group", which brings back the old place and look.
local function apart(ctx)
    local settings = LibStub("LibThatThat-1.0").NoticeSettings("apart", { saved = {} })
    ctx.eq(settings.SetAddon("KeepThat", { detached = true }), true)
    settings.Release()
end

local function save(profile, more)
    local profiles = more or {}
    profiles.Default = profile
    return { savedVariables = { KeepThatDB = { profiles = profiles } } }
end

ct.test("a player who never moved the toast joins the shared stack", save({ toast = true }), function(ctx)
    ctx.eq(scope(ctx).migrated, true)
    ctx.eq(scope(ctx).detached, nil)
    ctx.reload()
    ctx.eq(scope(ctx).detached, nil, "after a reload")
end)

-- AceDB saves only what differs from the default, so an old save can hold part of a place.
ct.test("a moved toast joins the shared stack and keeps its place for its own group", save({ toastPosition = { x = 50 } }), function(ctx)
    ctx.eq(scope(ctx).detached, nil)
    ctx.eq(scope(ctx).own.point, "TOP")
    ctx.eq(math.floor(scope(ctx).own.x + 0.5), 50)
    ctx.eq(math.floor(scope(ctx).own.y + 0.5), -140)
    ctx.eq(scope(ctx).locked, nil)
    apart(ctx)
    ctx.eq(math.floor(scope(ctx).own.x + 0.5), 50)
    LibStub("LibThatThat-1.0").NoticeSettings("test", { saved = {} }).SetAddon("KeepThat", { detached = false })
    ctx.reload()
    ctx.ok(not scope(ctx).detached, "a later choice in Shared notices wins")
end)

ct.test("a scaled toast near the bottom keeps its screen place", save({ toastPosition = { point = "BOTTOM", x = 0, y = 100 }, toastScale = 2 }), function(ctx)
    -- 40 high at scale 2, 100 scaled units above the bottom: the top edge is 280 above it.
    ctx.eq(math.floor(UIParent:GetHeight() + scope(ctx).own.y + 0.5), 280)
    apart(ctx)
    watch(ctx)
    loot(ctx, 12360)
    ctx.advance(0.1)
    local row = bus().shown["own:KeepThat"] and bus().root.places["own:KeepThat"]
    ctx.eq(row:GetScale(), 2)
    ctx.eq(math.floor(row:GetTop() * row:GetScale() + 0.5), 280, "drawn with its top edge at the old place")
end)

ct.test("a locked toast stays locked at the default place", save({ toastLocked = true }), function(ctx)
    ctx.eq(scope(ctx).detached, nil)
    ctx.eq(scope(ctx).locked, true)
    ctx.eq(math.floor(scope(ctx).own.y + 0.5), -140)
end)

ct.test("each profile keeps its own place", save({}, { Craft = { toastPosition = { point = "CENTER", x = 0, y = 15 } } }), function(ctx)
    local seen = watch(ctx)
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.ns.addon.db:SetProfile("Craft")
    ctx.advance(0.1)
    ctx.eq(seen.count("cancelled"), 1, "the old profile's toast ends")
    ctx.eq(ctx.ns.Toast.scope, "Craft")
    ctx.ok(scope(ctx, "Craft").own)
    ctx.eq(scope(ctx).own, nil)
end)

ct.test("without shared notices KeepThat draws its own toast at the saved place", save({ toast = true, toastPosition = { x = 50 } }), function(ctx)
    local lib, Toast = LibStub("LibThatThat-1.0"), ctx.ns.Toast
    Toast.notices.Release()
    Toast.notices = nil
    local register = lib.RegisterNotices
    lib.RegisterNotices = nil
    ctx.eq(Toast.Join(), false)
    lib.RegisterNotices = register
    loot(ctx, 12360)
    ctx.eq(#Toast.active, 1)
    ctx.eq((Toast.Position(1)), "TOP")
    ctx.eq(select(2, Toast.Position(1)), 50)
    ctx.advance(4.1)
    ctx.eq(#Toast.active, 0)
end)

-- The player sets one place for all notices in another addon, such as MissedThat.
local function toastTop(ctx, place)
    watch(ctx)
    loot(ctx, 12360)
    ctx.advance(0.1)
    local p = bus().root.places[place]
    ctx.ok(p and #(bus().shown[place] or {}) == 1, "the toast shows in " .. place)
    return math.floor(UIParent:GetHeight() - p.rows[1]:GetTop() * p:GetScale() + 0.5)
end

ct.test("a toast follows the place that the player set in another addon", save({ toast = true, toastPosition = { point = "CENTER", x = -414, y = -44 } }), function(ctx)
    local other = LibStub("LibThatThat-1.0").NoticeSettings("Other", { saved = {} })
    ctx.eq(other.SetLook({ point = "TOP", x = 0, y = -420 }), true)
    ctx.eq(toastTop(ctx, "shared"), 420)
    ctx.ok(ctx.ns.Log.SupportReport():find("Toast place: shared", 1, true))
    other.Release()
    ctx.reload()
    ctx.eq(toastTop(ctx, "shared"), 420, "after a reload")
end)

ct.test("the report tells where toasts show", save({ toast = true }), function(ctx)
    local settings = LibStub("LibThatThat-1.0").NoticeSettings("Other", { saved = {} })
    settings.SetDisplay("loot", {})
    settings.SetCategory("loot", { display = "loot" })
    ctx.ok(ctx.ns.Log.SupportReport():find("Toast place: category group", 1, true))
    settings.SetAddon("KeepThat", { category = "money" })
    ctx.ok(ctx.ns.Log.SupportReport():find("Toast place: shared", 1, true), "another category follows the main group")
    settings.Release()
    apart(ctx)
    ctx.ok(ctx.ns.Log.SupportReport():find("Toast place: own group", 1, true))
    ctx.ns.Toast.notices.Release()
    ctx.ns.Toast.notices = nil
    ctx.ok(ctx.ns.Log.SupportReport():find("Toast place: KeepThat only", 1, true))
end)
