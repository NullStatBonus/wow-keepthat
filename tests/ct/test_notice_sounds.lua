-- The sound of loot toasts in the shared notices.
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

local function sounds()
    local played = {}
    PlaySound = function(id, channel) played[#played + 1] = id .. " " .. tostring(channel); return true end
    return played
end

ct.test("a waiting toast keeps its sound when its count grows", function(ctx)
    local played, seen = sounds(), watch(ctx)
    loot(ctx, 12360)
    loot(ctx, 12360) -- before the first drawing
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.eq(#played, 1)
end)

ct.test("a burst plays one sound and every toast shows", function(ctx)
    local played, seen = sounds(), watch(ctx)
    for _, id in ipairs({ 12360, 12359, 14047, 12800 }) do
        ctx.ns.Context.Classify = function() return { endgame = { { profession = "alchemy" } } } end
        loot(ctx, id)
    end
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 3)
    ctx.advance(4)
    ctx.eq(seen.count("shown"), 4)
    ctx.eq(#played, 1)
end)

ct.test("no sound when the player chose None", function(ctx)
    local played, seen = sounds(), watch(ctx)
    ctx.ns.addon.db.profile.toastSound = "none"
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.eq(#played, 0)
end)

ct.test("a waiting toast follows a lost mark and the None sound", function(ctx)
    local played, seen = sounds(), watch(ctx)
    local T, marks = ctx.ns.Toast, { endgame = { { profession = "alchemy" } } }
    LibStub("LibThatThat-1.0").NoticeSettings("test", { saved = {} }).SetAddon("KeepThat", { detached = true, rows = 1 })
    ctx.ns.Context.Classify = function(id) return id ~= T.lost and marks or {} end
    local function waiting(id)
        for _, e in ipairs(LibStub("LibThatThat-1.0").notices.waiting) do
            if tostring(e.key):find("item-" .. id .. "-", 1, true) then return e end
        end
    end
    loot(ctx, 12360)
    ctx.advance(2.5)
    ctx.eq(seen.count("shown", "item-12360-"), 1)
    ctx.eq(seen.count("expired"), 0, "the first toast still fills the only row")
    loot(ctx, 12359)
    loot(ctx, 14047)
    ctx.ok(waiting(12359) and waiting(12359).sound, "12359 waits with its sound")
    ctx.ok(waiting(14047), "14047 waits before its mark is lost")
    T.lost = 14047
    ctx.ns.addon.db.profile.toastSound = "none"
    ctx.ns.Context.Invalidate()
    ctx.advance(8)
    ctx.eq(seen.count("shown", "item-12359-"), 1)
    ctx.eq(seen.count("shown", "item-14047-"), 0)
    ctx.eq(seen.count("cancelled", "item-14047-"), 1, "the lost mark cancels the waiting toast once")
    ctx.eq(next(T.live), nil, "no toast is left")
    ctx.eq(#played, 1, "only the first toast had a sound")
end)

ct.test("a toast that never showed does not silence the next one", function(ctx)
    local played, seen = sounds(), watch(ctx)
    ctx.ns.Context.Classify = function() return { endgame = { { profession = "alchemy" } } } end
    loot(ctx, 12360)
    ctx.ns.Toast.notices.Cancel()
    ctx.advance(0.1)
    loot(ctx, 12359)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.eq(#played, 1)
end)

ct.test("a sound pack with a file number plays", function(ctx)
    local seen, files = watch(ctx), {}
    PlaySoundFile = function(file) files[#files + 1] = file; return true end
    ctx.ns.Adapter.SoundPacks = function() return { Horn = 567 } end
    ctx.ns.addon.db.profile.toastSound = "lsm:Horn"
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.same(files, { 567 })
end)
