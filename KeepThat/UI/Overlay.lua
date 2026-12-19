-- The icon mask (spec icon-mask; design D7): one ADD-blend texture per item button, in the endgame or
-- leveling color, shown only while the mask is on, the location is enabled in "Show marks in", the
-- owning integration is working and turned on, and the item is marked.
--
-- Overlay.Apply(button, itemID, location, host, owner)
--   button    the item button being drawn (never written to; it may be a secure button)
--   itemID    the item now in that slot, or nil for an empty slot
--   location  a profile.locations key: "bags", "bank", "merchant", ...
--   host      optional frame to draw on instead of the button (EllesmereUI's btn._textOverlay)
--   owner     optional ns.Integrations key; its toggle and failure state hide the texture
-- Every button that has shown an item is remembered (weakly), so Overlay.Refresh() can re-color,
-- re-classify and hide on any setting change without a rescan of the bags.
local _, ns = ...

local Overlay = {
    ALPHA = 0.15,    -- moderate, so the icon, its count and its quality border stay readable
    SUBLEVEL = 1,
}
ns.Overlay = Overlay

local records = setmetatable({}, { __mode = "k" })   -- [button] = { itemID, location, host, owner, tex }

local function profile()
    return ns.addon and ns.addon.db and ns.addon.db.profile or ns.defaults and ns.defaults.profile or {}
end

local function ownerActive(owner)
    if not owner then return true end
    local I = ns.Integrations
    if not (I and I.Active) then return true end
    return I.Active(owner)
end

-- The color for an item, or nil when it shows nothing. An item in both categories uses endgame.
local function colorFor(rec)
    local p = profile()
    if not rec.itemID or not p.mask then return nil end
    if not (p.locations and rec.location and p.locations[rec.location]) then return nil end
    if not ownerActive(rec.owner) then return nil end
    local ok, result = pcall(ns.Context.Classify, rec.itemID)
    if not ok or not result then return nil end
    local colors = p.colors or {}
    if result.endgame then return colors.endgame end
    if result.leveling then return colors.leveling end
    return nil
end

-- Our texture, made the first time it has to show. Over the icon, below the count and the border:
-- on a host frame (which already sits above the icon) in its BACKGROUND layer, under the host's text;
-- on the button itself in ARTWORK, above the icon (BORDER) and under the count and IconBorder.
local function create(button, host)
    local parent = host or button
    local tex = parent:CreateTexture(nil, host and "BACKGROUND" or "ARTWORK", nil, Overlay.SUBLEVEL)
    local anchor = host or button.icon or button.Icon or button
    tex:SetAllPoints(anchor)
    tex:Hide()
    return tex
end

local function release(rec)
    if rec.mark then rec.mark.Release(); rec.mark=nil end
    if rec.tex then rec.tex:Hide() end
    rec.pending,rec.visible = nil,nil
end

local function paint(button, rec)
    local c = colorFor(rec)
    local opacity = profile().maskOpacity
    local alpha = type(opacity)=="number" and math.max(0,math.min(1,opacity)) or Overlay.ALPHA
    if not c or alpha==0 then release(rec); return end
    local lib = ns.LTTProvider and ns.LTTProvider(11,"NewIconOverlay")
    if lib then
        local anchor = rec.host or button.icon or button.Icon or button
        if rec.anchor ~= anchor or rec.provider ~= lib then
            release(rec)
            rec.anchor,rec.provider = anchor,lib
        end
        local why
        if not rec.mark then
            rec.mark,why = lib.NewIconOverlay(anchor,{parent=rec.host or button,
                tintLayer=rec.host and "BACKGROUND" or "ARTWORK",tintSublevel=Overlay.SUBLEVEL})
        end
        if rec.mark then
            rec.visible,why = rec.mark.Update({color={c.r,c.g,c.b},opacity=alpha,blend="ADD"})
        end
        rec.pending = why=="combat"
        if why and not rec.pending then error(why) end
        return
    end
    -- Older providers cannot draw above the icon and below the slot count.
    if rec.mark then release(rec) end
    rec.tex = rec.tex or create(button,rec.host)
    rec.tex:SetColorTexture(c.r or 1,c.g or 1,c.b or 1,alpha)
    rec.tex:SetBlendMode("ADD")
    rec.tex:Show()
end

function Overlay.Apply(button, itemID, location, host, owner, bag, slot)
    if type(button) ~= "table" then return end
    local rec = records[button]
    if not rec then
        if type(itemID) ~= "number" then return end    -- an empty slot we never drew on needs nothing
        rec = {}
        records[button] = rec
    end
    rec.itemID = type(itemID) == "number" and itemID or nil
    rec.location = location or rec.location
    if itemID and rec.host ~= host then
        release(rec)
        rec.host,rec.tex = host,nil
    end
    rec.bag,rec.slot = bag,slot
    rec.owner = owner
    paint(button, rec)
end

-- Hide whatever this button shows (a placeholder or emptied slot).
function Overlay.Hide(button)
    Overlay.Apply(button, nil)
end

-- Re-color, re-classify and hide every known texture (a setting, color or skill changed).
function Overlay.Refresh()
    for button, rec in pairs(records) do
        local ok, err = true
        if not rec.pending then ok, err = pcall(paint, button, rec) end
        if not ok then
            if ns.Log then ns.Log.Failure("overlay", err) end
            return
        end
    end
end

-- The texture KeepThat drew on a button, or nil (tests and the debug report).
function Overlay.TextureFor(button)
    local rec = records[button]
    return rec and rec.tex or nil
end

if ns.Context and ns.Context.OnChange then ns.Context.OnChange(Overlay.Refresh) end

function Overlay.Visible(button)
    local rec = records[button]
    if rec and rec.mark then return rec.visible and ns.Adapter.TextureShown(rec.anchor) end
    return ns.Adapter.TextureShown(Overlay.TextureFor(button))
end

-- Retry through the owner. The slot can change while the button is protected.
function Overlay.AfterCombat()
    local eui, merchant
    for button,rec in pairs(records) do
        if rec.pending then
            rec.pending = nil
            local ok,err = pcall(function()
                if rec.owner=="blizzard" then
                    local A = ns.Adapter
                    local bag = A.CallMethod(button,"GetBankTabID") or rawget(button,"bankTabID")
                    local slot = A.CallMethod(button,"GetContainerSlotID") or rawget(button,"containerSlotID")
                    -- A classic bank button can report zero for its parent (the backpack).
                    if not bag and rec.location=="bags" then bag=A.CallMethod(button,"GetBagID") end
                    bag,slot = bag or rec.bag,slot or rec.slot
                    Overlay.Apply(button,A.ContainerItemID(bag,slot),A.BagLocation(bag),nil,rec.owner,bag,slot)
                elseif rec.owner=="bagnon" then ns.Bagnon.Paint(button)
                elseif rec.owner=="baganator" then ns.Baganator.Paint(button)
                elseif rec.owner=="ellesmereui" then eui=true
                elseif rec.owner=="merchant" then merchant=true end
            end)
            if not ok and ns.Log then ns.Log.Failure("overlay",err) end
        end
    end
    local function repaint(fn)
        local ok,err=pcall(fn)
        if not ok and ns.Log then ns.Log.Failure("overlay",err) end
    end
    if eui then repaint(ns.EllesmereUI.Repaint) end
    if merchant then repaint(ns.Merchant.Paint) end
end

if ns.Start then ns.Start(function(addon)
    if ns.Listen then ns.Listen(addon,"PLAYER_REGEN_ENABLED",Overlay.AfterCombat) end
end) end
