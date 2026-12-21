-- The item tooltip line through each client's own hook: OnTooltipSetItem on Classic Era, TooltipDataProcessor
-- on WoW Forever. Wording and Shift details are unit tests in tests/test_tooltip.lua.
local ct = ...

local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- CheckThat 1.5 supplies the native item title. Compare only KeepThat's appended lines.
local function show(itemID)
    GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    GameTooltip:SetHyperlink("item:" .. itemID)
    local lines = {}
    for i = 1, GameTooltip:NumLines() do
        local line = plain(_G["GameTooltipTextLeft" .. i]:GetText() or "")
        if #lines > 0 or line:match("^KeepThat:") then lines[#lines+1] = line end
    end
    return lines
end

ct.test("each client uses its own tooltip hook", function(ctx)
    ctx.eq(ctx.ns.Tooltip.path, ct.client == "forever" and "postcall" or "settitem", "hook path")
end)

ct.test("a marked item gets one line and an unmarked item none", function(ctx)
    ctx.same(show(12360), { "KeepThat: Endgame: Blacksmithing, Engineering (Shift)" }, "Arcanite Bar")
    ctx.same(show(6948), {}, "Hearthstone")
    ctx.same(show(12360), { "KeepThat: Endgame: Blacksmithing, Engineering (Shift)" }, "Arcanite Bar again")
end)

ct.test("the tooltip setting turns the line off and on without a reload", function(ctx)
    local profile = ctx.ns.addon.db.profile
    profile.tooltip = false
    ctx.same(show(12360), {}, "off")
    profile.tooltip = true
    ctx.eq(#show(12360), 1, "on again")
end)

ct.test("Shift shows the details", function(ctx)
    ctx.modifier("shift", true)
    local lines = show(12360)
    ctx.eq(lines[1], "KeepThat: Endgame: Blacksmithing, Engineering", "no Shift hint")
    ctx.ok(lines[2]:match("^  Stock:"), "stock comes first")
    ctx.eq(lines[3], "  Endgame - Blacksmithing", "first recipe block")
    ctx.modifier("shift", false)
    ctx.eq(#show(12360), 1, "one line without Shift")
end)

-- Forever redraws with GameTooltip:RefreshData, which the fake client does not model
-- (NullStatBonus/wow-checkthat#362); tests/test_tooltip.lua does.
ct.test("pressing Shift redraws a tooltip that is on screen", { clients = { "era" } }, function(ctx)
    -- This simulated owner offers a native redraw path.
    GameTooltip.UpdateTooltip = function() show(12360) end
    show(12360)
    local function appended()
        local n = GameTooltip:NumLines()
        for i = 1,n do
            local line = plain(_G["GameTooltipTextLeft"..i]:GetText() or "")
            if line:match("^KeepThat:") then return n-i+1 end
        end
        return 0
    end
    ctx.modifier("shift", true)
    ctx.ok(appended() > 1, "details appear")
    ctx.modifier("shift", false)
    ctx.eq(appended(), 1, "details go away")
end)

ct.test("detaching the shared tooltip removes only KeepThat and reattaches once",function(ctx)
    local tips=LibStub("LibThatThat-1.0").ItemTooltips
    local remove=tips.Register("Other","value",20,function()
        return {rows={{label="Other owner"}}}
    end)
    ctx.eq(#show(12360),2)
    ctx.ns.Tooltip.Detach()
    ctx.eq(#show(12360),0)
    ctx.ns.Tooltip.Attach()
    ctx.ns.Tooltip.Attach()
    ctx.eq(#show(12360),2)
    remove()
    ctx.eq(#show(12360),1)
end)

ct.test("keeping precedes price and a late price cannot leak across items in either registration order",function(ctx)
    local tips=LibStub("LibThatThat-1.0").ItemTooltips
    for _,first in ipairs({false,true}) do
        if first then ctx.ns.Tooltip.Detach() end
        local late
        local remove=tips.Register("ReviewPrice","price",20,function(id,_,reply)
            if id==12360 then return {rows={{label="Price 42g"}}} end
            late=reply
        end)
        if first then ctx.ok(ctx.ns.Tooltip.Attach()) end
        show(6948)
        local lines=show(12360)
        ctx.eq(lines[1],"KeepThat: Endgame: Blacksmithing, Engineering (Shift)")
        ctx.eq(lines[2],"Price 42g")
        local before=GameTooltip:NumLines()
        late({rows={{label="Stale price"}}})
        ctx.eq(GameTooltip:NumLines(),before)
        remove()
    end
end)
