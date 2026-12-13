-- Optional, read-only inventory and buyback views on the Blizzard merchant host.
local _, ns = ...
local A, L = ns.Adapter, ns.L
local C = {}
ns.MerchantCompanion = C
local panel, legacy, failed, blocked
local rows, waiting = {}, {}

local function stacks(buyback)
    local items, decisions, incomplete = {}, {}
    waiting = {}
    local function visit(id, count)
        if decisions[id] == nil then decisions[id] = KeepThat_ShouldKeep(id) end
        if decisions[id] == nil then incomplete = true; waiting[id] = true
        elseif decisions[id] then
            local name = A.ItemName(id)
            if name then items[#items + 1] = L["%s × %d"]:format(name, count)
            else incomplete = true end
        end
    end
    if buyback then
        if not A.BuybackStacks(visit) then incomplete = true end
    else
        for _, bag in ipairs(A.BagIDs()) do
            if not A.ReadContainer(bag, {}, visit) then incomplete = true end
        end
    end
    return items, incomplete
end

local function draw()
    local buyback = panel.tab == "buyback"
    local items, incomplete = stacks(buyback)
    if #items == 0 then
        items[1] = incomplete and L["Some items are unavailable."]
            or buyback and L["No marked items to buy back."] or L["No marked stacks in your bags."]
    end
    for i, text in ipairs(items) do
        local row = rows[i]
        if not row then
            row = panel.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            row:SetPoint("TOPLEFT", 0, -(i-1)*32)
            row:SetSize(282, 32)
            row:SetJustifyH("LEFT")
            rows[i] = row
        end
        row:SetText(text)
        row:Show()
    end
    for i = #items + 1, #rows do rows[i]:Hide() end
    panel.SetContentHeight(#items * 32)
    panel.status:SetText(incomplete and L["Some stacks could not be checked."]
        or buyback and L["Use the merchant’s Buyback tab to recover items."]
        or L["Keep these stacks in your bags."])
end

local function attach(host)
    panel = ns.Libraries.Call("NewCompanionWindow", host, {
        title = L["KeepThat"], width = 340, height = 410, scroll = true, scrollStep = 32,
        background = 0.8, status = true, onTab = function() C.Refresh() end,
        tabs = { { id = "bags", title = L["Protected stacks"] }, { id = "buyback", title = L["Buyback"] } },
    })
    -- A prior minor 4 provider can create a window without scroll support.
    if not panel then error("merchant helper unavailable") end
    host:HookScript("OnShow", function() C.Refresh() end)
    if not (panel.frame and panel.content and panel.scroll and panel.status
        and type(panel.Open) == "function" and type(panel.Close) == "function"
        and type(panel.SetContentHeight) == "function") then
        error("merchant scrolling unavailable")
    end
    C.panel = panel
end

local function refresh(open)
    local host = A.MerchantHost()
    if not host or not ns.Presentation.Profile().merchantCompanion then
        if panel and not panel.closed then panel.Close() end
        return
    end
    local other = A.LegacyMerchantPanel()
    if other then
        if not panel or not panel.closed then blocked = true end
        if panel and not panel.closed then panel.Close() end
        if legacy ~= other then
            legacy = other
            other:HookScript("OnHide", function() C.Refresh() end)
        end
        return
    end
    if not panel then attach(host) end
    if open or blocked then panel.Open() end
    blocked = false
    if not panel.closed then draw() end
end

function C.Refresh(open)
    if failed then
        if panel and panel.Close then pcall(panel.Close) end
        return
    end
    local ok, err = pcall(refresh, open)
    if not ok then
        failed = true
        if panel and panel.Close then pcall(panel.Close) end
        ns.Log.Failure("merchant companion", err)
    end
end

ns.Start(function(addon)
    ns.Listen(addon, "MERCHANT_SHOW", function() C.Refresh(true) end)
    ns.Listen(addon, "GET_ITEM_INFO_RECEIVED", function(_, id, success)
        if success and waiting[id] then C.Refresh() end
    end)
    for _, event in ipairs({ "MERCHANT_UPDATE", "BAG_UPDATE_DELAYED" }) do
        ns.Listen(addon, event, function()
            if ns.Presentation.Profile().merchantCompanion and A.MerchantHost() then C.Refresh() end
        end)
    end
    ns.Context.OnChange(function() C.Refresh() end)
end)
