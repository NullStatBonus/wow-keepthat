-- Game calls for the item tooltip line (design D5): the tooltip hook chosen by capability, the tooltip
-- methods the line needs, and the item, spell, bag count and modifier reads. Everything is guarded and
-- in pcall; a missing function or an error gives nil.
local _, ns = ...
local A = ns.Adapter

-- Calls tooltip:method(...) in pcall; returns ok and the first result (or the error).
local function method(tooltip, name, ...)
    if type(tooltip) ~= "table" then return false, "no tooltip" end
    local ok, f = pcall(function() return tooltip[name] end)
    if not ok or type(f) ~= "function" then return false, "no method " .. name end
    return pcall(f, tooltip, ...)
end

local function itemIDFromLink(link)
    local id = type(link) == "string" and link:match("item:(%d+)")
    return id and tonumber(id) or nil
end

-- The item a tooltip shows, from its GetItem() link; nil when unknown.
function A.TooltipItemID(tooltip)
    local ok, _, link = method(tooltip, "GetItem")
    if not ok then return nil end
    return itemIDFromLink(link)
end

-- The tooltips the Classic Era path hooks (those that exist).
A.ITEM_TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" }

-- Runs fn(tooltip, itemID) for every item tooltip the game fills, also one another addon made. True when
-- hooked; Classic Era has no such event.
function A.OnItemTooltip(fn)
    local itemType = A.Resolve("Enum.TooltipDataType.Item")
    local add = A.Resolve("TooltipDataProcessor.AddTooltipPostCall")
    if type(add) ~= "function" or itemType == nil then return false end
    return (pcall(add, itemType, function(tooltip, data)
        local ok, forbidden = method(tooltip, "IsForbidden")
        if ok and forbidden then return end
        fn(tooltip, type(data) == "table" and tonumber(data.id) or A.TooltipItemID(tooltip))
    end))
end

-- Fills a tooltip again if it still shows; the data path first, then its owner.
function A.RedrawTooltip(tooltip, itemID)
    local okShown, shown = method(tooltip, "IsShown")
    if not okShown or not shown then return false end
    local hasInfo, info = method(tooltip, "GetPrimaryTooltipInfo")
    if (not hasInfo or info) and method(tooltip, "RefreshData") then return true end
    return A.RefreshTooltip(tooltip, itemID)
end

-- Adds one line (wrapped) and resizes the tooltip. Returns ok, err so the caller can turn itself off.
function A.TooltipAddLine(tooltip, text, r, g, b)
    local ok, err = method(tooltip, "AddLine", text, r, g, b, true)
    if not ok then return false, err end
    return true
end

-- LTT handles native RefreshData and UpdateTooltip. A legacy owner can
-- re-enter its own slot to preserve context if it still shows this item.
function A.RefreshTooltip(tooltip,item)
    if A.TooltipItemID(tooltip)~=item then return false end
    local okOwner, owner = method(tooltip, "GetOwner")
    if okOwner and type(owner) == "table" then
        local okScript, onEnter = method(owner, "GetScript", "OnEnter")
        if okScript and type(onEnter) == "function" and pcall(onEnter, owner) then return true end
    end
    local okItem, _, link = method(tooltip, "GetItem")
    if okItem and type(link) == "string" and method(tooltip, "SetHyperlink", link) then return true end
    return false
end

-- Bag count of an item (bags only, not the bank); nil when unknown.
-- How many the player carries; includeBank adds what the client knows of the bank (Classic Era learns
-- the bank once it has been opened this session).
function A.ItemCount(itemID, includeBank)
    local n = A.Call(A.Has("C_Item.GetItemCount") and "C_Item.GetItemCount" or "GetItemCount", itemID, includeBank and true or nil)
    return type(n) == "number" and n or nil
end

function A.IsShiftDown()
    if not A.Has("IsShiftKeyDown") then return nil end
    return A.Call("IsShiftKeyDown") and true or false
end

-- The client's (localized) item name; nil when the client does not know it yet.
function A.ItemName(itemID)
    local name = A.Call(A.Has("C_Item.GetItemInfo") and "C_Item.GetItemInfo" or "GetItemInfo", itemID)
    return type(name) == "string" and name ~= "" and name or nil
end

-- The client's (localized) spell name; nil when unknown.
function A.SpellName(spellID)
    local name
    if A.Has("C_Spell.GetSpellName") then
        name = A.Call("C_Spell.GetSpellName", spellID)
    else
        name = A.Call("GetSpellInfo", spellID)
        if type(name) == "table" then name = name.name end
    end
    return type(name) == "string" and name ~= "" and name or nil
end

-- /kt demo: show an item's tooltip at the mouse, as if the player hovered it.
function A.ShowItemTooltip(itemID)
    local tip = A.Resolve("GameTooltip")
    local parent = A.Resolve("UIParent")
    if type(tip) ~= "table" then return false end
    local ok = pcall(function()
        tip:SetOwner(parent, "ANCHOR_CURSOR")
        if tip.SetItemByID then tip:SetItemByID(itemID) else tip:SetHyperlink("item:" .. itemID) end
        tip:Show()
    end)
    return ok
end


-- The item's quality color as "ffRRGGBB" for |c...|r, or nil while the client does not know the item.
function A.ItemQualityHex(itemID)
    local quality = A.Call("C_Item.GetItemQualityByID", itemID)
    if type(quality) ~= "number" then
        quality = select(3, A.Call(A.Has("C_Item.GetItemInfo") and "C_Item.GetItemInfo" or "GetItemInfo", itemID))
    end
    if type(quality) ~= "number" then return nil end
    local getColor = A.Has("C_Item.GetItemQualityColor") and "C_Item.GetItemQualityColor" or "GetItemQualityColor"
    local r, g, b, hex = A.Call(getColor, quality)
    if type(hex) == "string" and #hex == 8 then return hex end
    if type(r) ~= "number" then
        local colors = A.Resolve("ITEM_QUALITY_COLORS")
        local c = type(colors) == "table" and colors[quality]
        if type(c) ~= "table" then return nil end
        r, g, b = c.r, c.g, c.b
    end
    local function b255(v) return math.floor((v or 1) * 255 + 0.5) end
    return ("ff%02x%02x%02x"):format(b255(r), b255(g), b255(b))
end

local sampleTooltip, redrawSample
function A.RefreshSamples()
    A.RefreshTintSample()
    if sampleTooltip and redrawSample then pcall(function()
        if sampleTooltip:IsShown() then redrawSample(); sampleTooltip:Show() end
    end) end
end
function A.ShowSampleTooltip(itemID, fallbackName, render)
    local ok = pcall(function()
        if not sampleTooltip then
            sampleTooltip = A.Call("CreateFrame", "GameTooltip", "KeepThatSampleTooltip", A.Resolve("UIParent"), "GameTooltipTemplate")
        end
        if not sampleTooltip then return end
        sampleTooltip:SetOwner(A.Resolve("UIParent"), "ANCHOR_CURSOR")
        sampleTooltip:SetFrameStrata("TOOLTIP")
        local function draw()
            sampleTooltip:ClearLines()
            -- Preserve native item name/quality, item description and vendor information when cached.
            local name = A.ItemName(itemID)
            sampleTooltip.cachedName = name
            local populated = false
            if name then
                populated = pcall(function()
                    if sampleTooltip.SetItemByID then sampleTooltip:SetItemByID(itemID)
                    else sampleTooltip:SetHyperlink("item:" .. itemID) end
                end)
            else
                -- Request item data even while showing the catalog fallback.
                A.Call("C_Item.RequestLoadItemDataByID", itemID)
            end
            if not populated then sampleTooltip:AddLine(name or fallbackName, 0.867, 0.867, 0.867, true) end
            local shift = A.IsShiftDown()
            sampleTooltip.shift = shift
            render(sampleTooltip, shift)
            sampleTooltip:AddLine(ns.L["Preview — sample profession skills and bag counts"], 0.6, 0.6, 0.6, true)
        end
        redrawSample = draw
        draw()
        sampleTooltip.age = 0
        sampleTooltip:SetScript("OnUpdate", function(self, dt)
            self.age = self.age + dt
            if self.age >= 15 then self:Hide()
            elseif self.shift ~= A.IsShiftDown() or self.cachedName ~= A.ItemName(itemID) then draw(); self:Show() end
        end)
        sampleTooltip:Show()
    end)
    -- True only when the sample is on screen with its item line and ours (a frame that failed to draw is not).
    if not (ok and sampleTooltip) then return false end
    local okShown, shown = pcall(function() return sampleTooltip:IsShown() and sampleTooltip:NumLines() >= 2 end)
    return okShown and shown == true
end
