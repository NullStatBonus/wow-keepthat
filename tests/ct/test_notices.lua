-- Loot toasts through LibThatThat's shared notices (spec loot-toast; docs/contracts.md, "Shared notices").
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

local function sounds()
    local played = {}
    PlaySound = function(id, channel) played[#played + 1] = id .. " " .. tostring(channel); return true end
    return played
end

ct.test("one item is one notice, with its sound once and a growing count", function(ctx)
    local played, seen = sounds(), watch(ctx)
    ctx.ns.addon.db.profile.toastSound, ctx.ns.addon.db.profile.toastSoundChannel = "levelup", "SFX"
    loot(ctx, 12360, 3)
    ctx.advance(0.1)
    loot(ctx, 12360, 2)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.eq(seen[1].r.type, "marked_loot")
    ctx.eq(seen[1].r.category, "loot")
    ctx.eq(seen[1].r.urgency, "normal")
    ctx.eq(seen[1].r.temporary, nil)
    ctx.ok(seen[#seen].r.title:find("x5", 1, true), "the count grows")
    ctx.same(played, { "888 SFX" })
    ctx.advance(5)
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1, "once per session")
end)

ct.test("a toast shows in combat", function(ctx)
    local played, seen = sounds(), watch(ctx)
    ctx.combat(true)
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.eq(#played, 1)
end)

ct.test("a muted toast stays silent and KeepThat draws none of its own", function(ctx)
    local played, seen = sounds(), watch(ctx)
    local handle = LibStub("LibThatThat-1.0").NoticeSettings("test", { saved = {} })
    handle.SetAddon("KeepThat", { muted = true })
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("muted"), 1)
    ctx.eq(seen.count("shown"), 0)
    ctx.eq(#ctx.ns.Toast.active + #ctx.ns.Toast.queue, 0)
    ctx.eq(#played, 0)
    ctx.eq(ctx.ns.Slash.Run("test toast", ctx.ns.Slash.deps)[1], ctx.ns.Slash.REASONS.muted)
    handle.SetAddon("KeepThat", { muted = false })
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1, "a muted item can still show later")
    ctx.eq(#played, 1)
end)

ct.test("turning loot toasts off removes them", function(ctx)
    local seen = watch(ctx)
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.slash("/kt set toast off")
    ctx.advance(0.1)
    ctx.eq(seen.count("cancelled"), 1)
    ctx.eq(next(ctx.ns.Toast.live), nil)
end)

ct.test("samples are temporary, play one sound and give way to loot", function(ctx)
    local played, seen = sounds(), watch(ctx)
    ctx.slash("/kt demo")
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 3)
    for _, e in ipairs(seen) do ctx.eq(e.r.temporary, true) end
    ctx.eq(#played, 1)
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("cancelled"), 3)
    ctx.eq(seen.count("shown", "item-12360"), 1)
    ctx.eq(#ctx.ns.Toast.samples, 0)
    ctx.eq(ctx.ns.Slash.Run("test toast", ctx.ns.Slash.deps)[1], ctx.ns.Slash.REASONS.busy)
end)

ct.test("a sample that another addon asks for shows KeepThat's icon, and loot keeps the item's picture", function(ctx)
    local seen = watch(ctx)
    ctx.eq(LibStub("LibThatThat-1.0").NoticeSettings("test", { saved = {} }).SampleAddon("KeepThat"), true)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown"), 1)
    ctx.eq(seen[1].r.image, "Interface\\AddOns\\KeepThat\\Media\\icon.tga")
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(seen.count("shown", "item-12360"), 1)
    ctx.eq(seen[#seen].r.image, ctx.ns.Adapter.ItemIcon(12360) or 134400)
end)

ct.test("loot right after a profile switch is a new toast with its own count", function(ctx)
    local seen, db = watch(ctx), ctx.ns.addon.db
    loot(ctx, 12360, 5)
    ctx.advance(0.1)
    db:SetProfile("Craft")
    db.profile.toast = true
    loot(ctx, 12360) -- before the end of the old notice is reported
    ctx.advance(0.1)
    ctx.eq(ctx.ns.Toast.live[12360], nil, "one toast per item per session")
    ctx.ns.Toast.seen = {}
    loot(ctx, 12360)
    db:SetProfile("Default")
    db.profile.toast = true
    ctx.ns.Toast.seen = {}
    loot(ctx, 12360)
    ctx.advance(0.1)
    ctx.eq(ctx.ns.Toast.live[12360].count, 1)
end)

ct.test("KeepThat shares one stack with an addon that joins before or after it", function(ctx)
    local lib, Toast, seen = LibStub("LibThatThat-1.0"), ctx.ns.Toast, watch(ctx)
    local function empty(when)
        ctx.eq(#(bus().shown.shared or {}), 0, "nothing shows " .. when)
        ctx.eq(#bus().waiting, 0, "nothing waits " .. when)
        ctx.eq(next(Toast.live), nil, "KeepThat holds no toast " .. when)
    end
    for pass, first in ipairs({ true, false }) do
        Toast.notices.Release()
        Toast.notices, Toast.seen = nil, {}
        empty("before pass " .. pass)
        local other
        local function join() other = lib.RegisterNotices("Other", { title = "Other", saved = {} }) end
        if first then join() end
        ctx.eq(Toast.Join(), true)
        if not first then join() end
        other.Send({ type = "test", title = "Other" })
        loot(ctx, 12360)
        ctx.advance(0.1)
        ctx.eq(#bus().shown.shared, 2)
        other.Release()
        ctx.advance(5) -- KeepThat's toast stays its full time without the other addon, then ends
        ctx.eq(seen.count("expired", "item-12360-"), pass, "the toast expires by itself")
        empty("after pass " .. pass)
    end
end)
