-- covers: Keep decision over the message bus
local ct = ...

ct.test("the message bus and KeepThat_ShouldKeep always give the same decision", function(ctx)
    local ns = ctx.ns
    local p = ns.addon.db.profile
    local bus = assert(LibStub("LibThatThat-1.0").RegisterMessages("Asker"))
    ns.Adapter.ItemName = function(id) return id ~= 999999 and "Item" or nil end
    local seen = {}
    local function same(id, what)
        local keep = KeepThat_ShouldKeep(id)
        local ok, answer = bus.Ask("KeepThat", "keep-item", { itemID = id })
        seen[tostring(keep)] = true
        if keep == nil then
            ctx.eq(ok, nil, what)
            ctx.eq(answer, "none", what)
        else
            ctx.eq(ok, true, what)
            ctx.eq(answer.keep, keep, what)
            ctx.eq(type(answer.reason), keep and "string" or "nil", what)
        end
    end
    local function all(what)
        -- Marked for endgame, a leveling material, unmarked, unknown and not a valid item.
        for _, id in ipairs({ 12360, 2589, 6948, 999999, 0, -1, 1.5, "12360" }) do same(id, what .. " " .. tostring(id)) end
    end
    for _, endgame in ipairs({ true, false }) do
        for _, leveling in ipairs({ true, false }) do
            p.endgame, p.leveling = endgame, leveling
            ns.Context.Invalidate()
            all(("endgame %s, leveling %s"):format(tostring(endgame), tostring(leveling)))
        end
    end
    p.endgame = true
    p.disabled.endgame[12360] = true
    ns.Context.Invalidate()
    all("turned off")
    p.disabled.endgame[12360] = nil
    ns.Context.ready = nil
    all("not ready")
    ns.Context.ready = true
    ns.Classify.Item = function() error("broken") end
    all("an error")
    ctx.ok(seen["true"] and seen["false"] and seen["nil"], "all three outcomes were compared")
end)

ct.test("an older library without messages leaves the direct call working", function(ctx)
    LibStub("LibThatThat-1.0").RegisterMessages = nil
    ctx.ns.Context.AnswerMessages()
    ctx.ns.Adapter.ItemName = function() return "Item" end
    ctx.eq(KeepThat_ShouldKeep(12360), true)
end)
