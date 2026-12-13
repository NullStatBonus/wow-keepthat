-- covers: UI/MerchantCompanion.lua, Core/Adapter_Merchant.lua
local ct = ...

-- The CI toolkit predates numeric geometry and scroll positions. Use the client's
-- own methods when available. The library still performs all placement and clamping.
local function geometry()
    if type(UIParent:GetRight()) == "number" then return end
    UIParent.GetRight = function() return 1440 end
    UIParent.GetTop = function() return 900 end
    UIParent.GetEffectiveScale = function() return 1 end
    local create = CreateFrame
    CreateFrame = function(...)
        local f, h, offset = create(...), 0, 0
        f.GetEffectiveScale = UIParent.GetEffectiveScale
        f.SetHeight = function(_, v) h = v end
        f.SetSize = function(_, _, v) h = v end
        f.GetHeight = function() return h end
        f.GetVerticalScroll = function() return offset end
        f.SetVerticalScroll = function(_, v) offset = v end
        return f
    end
end

for _, first in ipairs({ true, false }) do
    ct.test(first and "merchant companion docks first" or "merchant companion docks second", function(ctx)
        geometry()
        local ns, host = ctx.ns, CreateFrame("Frame", nil, UIParent)
        local screen = UIParent:GetRight()
        local function space(left, right, height)
            host.GetLeft = function() return left end
            host.GetRight = function() return screen-right end
            host.GetTop = function() return 850 end
            host:ClearAllPoints()
            host:SetSize(screen-left-right, height)
            host:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, -10)
        end
        space(550, 550, 360)
        local A, C = ns.Adapter, ns.MerchantCompanion
        A.MerchantHost = function() return host end
        local stacks = 20
        A.BagIDs = function() return { 0 } end
        A.ReadContainer = function(_, _, visit)
            for i = 1, stacks do visit(12360, i) end
            visit(7073, 1)
            return {}
        end
        A.BuybackStacks = function(visit) visit(12360, 3); return true end
        A.ItemName = function(id) return id == 12360 and "Arcanite Bar" or "Grey" end
        local function peer()
            return LibStub("LibThatThat-1.0").NewCompanionWindow(host, {
                title = "SellThat", width = 526, height = 350, scroll = true })
        end
        C.Refresh()
        ctx.eq(C.panel, nil, "opt in")
        local other = not first and peer()
        ns.Options.Home(1).args.merchantCompanion.set(nil, true)
        local panel = C.panel
        ctx.ok(panel, "attached")
        other = other or peer()
        ctx.eq(panel.side, first and "RIGHT" or "LEFT")
        ctx.eq(panel.frame:GetHeight(), 360)
        ctx.eq(panel.content:GetHeight(), 20*32, "one row per protected stack")
        panel.scroll:SetVerticalScroll(64)
        C.Refresh()
        ctx.eq(panel.scroll:GetVerticalScroll(), 64, "refresh retains offset")
        stacks = 1
        C.Refresh()
        ctx.eq(panel.scroll:GetVerticalScroll(), 0, "clamped after shrink")
        stacks = 20
        C.Refresh()
        panel.scroll:SetVerticalScroll(80)
        panel.tabs.buyback:Click()
        ctx.eq(panel.scroll:GetVerticalScroll(), 0)
        ctx.eq(panel.content:GetHeight(), 32)
        ctx.ok(panel.status:GetText():find("Buyback"))
        space(0, 550, 450)
        panel.Refresh()
        panel.Open()
        ctx.eq(panel.frame:GetHeight(), 410, "requested maximum")
        panel.cycle:Click()
        ctx.ok(other.frame:IsShown() and not panel.frame:IsShown(), "cycle to peer")
        other.cycle:Click()
        panel.close:Click()
        C.Refresh()
        ctx.ok(host:IsShown() and not panel.frame:IsShown(), "refresh respects close")
        C.Refresh(true)
        ctx.ok(panel.frame:IsShown(), "reopen")
        space(0, 0, 350)
        panel.Refresh()
        ctx.ok(not panel.frame:IsShown() and host:IsShown(), "no room")
        space(550, 550, 350)
        panel.Refresh()
        ctx.ok(panel.frame:IsShown() and other.frame:IsShown(), "room restored")
        ns.addon.db.profile.merchantCompanion = false
        C.Refresh()
        ctx.eq(panel.frame:IsShown(), false, "opt out")
    end)
end

ct.test("an early minor 4 companion stays closed without scroll support", function(ctx)
    local ns = ctx.ns
    local host = CreateFrame("Frame", nil, UIParent)
    ns.Adapter.MerchantHost = function() return host end
    ns.addon.db.profile.merchantCompanion = true
    local lib = LibStub("LibThatThat-1.0")
    local closed = 0
    lib.NewCompanionWindow = function()
        return { scroll = {}, Close = function() closed = closed + 1 end }
    end
    ns.MerchantCompanion.Refresh(true)
    ctx.eq(closed, 1, "dismiss unusable panel")
    host:Hide()
    host:Show()
    ctx.ok(closed > 1, "still dismissed after host reopens")
    ctx.ok(host:IsShown())
end)
