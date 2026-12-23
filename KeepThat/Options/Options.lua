-- The settings pages (spec settings). Registered pages return AceConfig groups, so
-- tests can build and drive them without the game. Every setter ends in ns.Context.Invalidate(), so a
-- change shows on the next tooltip, toast or bag refresh without a reload.
local _, ns = ...
local L = ns.L

local Options = {}
ns.Options = Options

local APP = "KeepThat"

local function profile()
    return ns.addon and ns.addon.db and ns.addon.db.profile or ns.defaults.profile
end

local function changed()
    if ns.Presentation then ns.Presentation.Refresh()
    elseif ns.Context then ns.Context.Invalidate() end
end

-- Shared page shape: a group with items ordered as added.
local function page(name, order)
    return { type = "group", name = name, order = order, args = {} }
end

-- Widget counters per group, kept outside the groups: AceConfig rejects any field it does not know.
local counts = setmetatable({}, { __mode = "k" })

local function add(group, key, widget)
    counts[group] = (counts[group] or 0) + 1
    widget.order = counts[group]
    group.args[key] = widget
    return widget
end

-- Body text is explicit neutral #DDDDDD (Codex style review), unless it already carries a color.
local function neutral(value)
    if type(value) == "function" then
        return function(...) local v = value(...); return neutral(v) end
    end
    if type(value) ~= "string" or value == " " or value:find("^|c") then return value end
    return "|cffdddddd" .. value .. "|r"
end
Options.Neutral = neutral

local function text(group, key, body, hidden)
    return add(group, key, { type = "description", fontSize = "medium", width = "full", name = neutral(body), hidden = hidden })
end

-- Shared style (Codex style review): grey secondary text, small spacers between sections.
local GREY = "|cffaaaaaa%s|r"
local function grey(textValue) return GREY:format(textValue) end
local function note(group, key, body, hidden)
    return add(group, key, { type = "description", fontSize = "small", width = "full", name = body, hidden = hidden })
end
local function gap(group, key)
    return add(group, key, { type = "description", fontSize = "small", width = "full", name = " " })
end

local function sharedOpen()
    return Options.window and Options.window.frame:IsShown() or false
end

local function scope(group)
    note(group, "scope", function() return grey(ns.Presentation.Scope()) end, sharedOpen)
end

local function introduction(group, heading, purpose)
    add(group, "pageTitle", { type = "description", width = "full", fontSize = "large", name = neutral(heading), hidden = sharedOpen })
    scope(group)
    text(group, "intro", purpose)
    gap(group, "introGap")
end

local function profileToggle(group, key, name, desc, publicKey)
    publicKey = publicKey or key
    return add(group, key, {
        type = "toggle", width = "full", name = name, desc = desc,
        get = function() return profile()[key] end,
        set = function(_, value) if ns.Presentation and ns.Presentation.keys[publicKey] then ns.Presentation.Set(publicKey, value and "on" or "off")
            else profile()[key] = value and true or false; changed() end end,
    })
end

local function colorPicker(group, key, name, desc)
    return add(group, "color_" .. key, {
        type = "color", name = name, desc = desc, hasAlpha = false,
        get = function()
            local c = profile().colors[key] or { r=0, g=0, b=0 }
            return c.r, c.g, c.b
        end,
        set = function(_, r, g, b)
            profile().colors[key] = {r=r,g=g,b=b}
            changed()
        end,
    })
end

-- Where the icon tint can show; the keys are the saved "locations" keys.
local LOCATION_NAMES = { bags = L["Bags"], bank = L["Bank"], merchant = L["Merchant"] }

function Options.Home(order)
    local g = page(L["Home"], order)
    introduction(g, L["Choose what to keep"], L["Choose materials to keep and where to show marks. KeepThat does not sell or move items."])
    note(g, "noCategories", grey(L["No materials are marked. Turn on a category below."]),
        function() return profile().endgame or profile().leveling end)
    note(g, "noSurfaces", grey(L["All displays are off. Select a display below or review items in Materials."]),
        function() local p = profile()
            return p.tooltip or p.toast or (p.mask and (p.locations.bags or p.locations.bank or p.locations.merchant))
        end)

    add(g, "h_cat", { type = "header", name = L["What to mark"] })
    note(g, "categoryHelp", grey(L["Select either or both. Leveling counts follow your profession skill."]))
    profileToggle(g, "endgame", L["Endgame materials"], L["Mark materials used for endgame crafting."])
    profileToggle(g, "leveling", L["Leveling materials"], L["Mark materials you need to level your professions."])
    for _, key in ipairs({ "endgame", "leveling" }) do
        local choice = g.args[key]
        choice.descStyle = "inline"
        choice.desc = grey(choice.desc)
    end
    gap(g, "g1")

    add(g, "h_show", { type = "header", name = L["Item tooltips"] })
    note(g, "displayHelp", grey(L["Hold Shift on a tooltip for details."]))
    profileToggle(g, "tooltip", L["Tooltip line"], L["Add a short line to the tooltip of a material worth keeping."])
    -- Recipe order (spec settings "Recipe order setting"; design D8): under the line it orders, disabled with it.
    add(g, "recipeOrder", { type = "select", width = 1.5, name = L["Recipe order"],
        hidden = function()
            local can = ns.Adapter.RecipeRecordable
            return can and not (can("tailoring") or can("enchanting")) or false
        end,
        desc = L["Choose which recipes appear first when you hold Shift over an endgame material."],
        disabled = function() return not profile().tooltip end,
        values = { learned = L["Learned first"], unlearned = L["Not learned first"], skill = L["Highest skill first"] },
        sorting = { "learned", "unlearned", "skill" },
        get = function()
            local v = profile().recipeOrder
            return (v == "unlearned" or v == "skill") and v or "learned"
        end,
        set = function(_, v) profile().recipeOrder = v; changed() end })
    profileToggle(g, "toast", L["Loot toast"], L["Show a small message when you loot a material worth keeping."])
    profileToggle(g, "stockReminder", L["Login reminder"], L["Remind you at login when a character's bank or mailbox is not counted."], "stock.reminder")
    profileToggle(g, "mask", L["Icon tint"], L["Tint the icon of a material worth keeping."])
    add(g, "locations", {
        type = "multiselect", width = "half", name = L["Show marks in"], desc = L["Where the icon tint is shown."],
        values = LOCATION_NAMES,
        disabled = function() return not profile().mask end,
        get = function(_, key) return profile().locations[key] and true or false end,
        set = function(_, key, value) profile().locations[key] = value and true or false; changed() end,
    })
    note(g, "locationsHelp", grey(L["Choose where to tint item icons. Merchant includes the Buyback tab."]),
        function() return not profile().mask end)
    note(g, "locationHelp", grey(L["Turn on Icon tint to change locations. Saved choices stay the same."]), function() return profile().mask end)
    gap(g, "nextGap")
    text(g, "next", L["Review items in Materials. Set colors, size and position in Appearance."])
    return g
end

function Options.Appearance(order)
    local g = page(L["Appearance"], order)
    introduction(g, L["Make recommendations easy to read"], L["Set colors, size and position here. Turn features on or off in Home."])
    add(g, "h_colors", { type = "header", name = L["Category colors"] })
    note(g, "colorHelp", grey(L["Category colors apply to tooltips, toasts and icon tints. Tooltips and toasts also show category names."]))
    colorPicker(g, "endgame", L["Endgame color"], L["The color used for endgame materials."])
    colorPicker(g, "leveling", L["Leveling color"], L["The color used for leveling materials."])
    gap(g, "tintGap")
    add(g, "h_tint", { type = "header", name = L["Icon tint"] })
    note(g, "tintContext", grey(L["Lower values show more of the item icon. Set 0 to hide the tint."]))
    add(g, "maskOpacity", { type = "range", width = 1.5, name = L["Icon tint strength"],
        min = 0, max = 1, step = 0.05, isPercent = true,
        disabled = function() return not profile().mask end,
        get = function() return profile().maskOpacity or ns.defaults.profile.maskOpacity end,
        set = function(_, v) profile().maskOpacity = v; changed() end })
    note(g, "maskHelp", grey(L["Icon tint is off. Turn it on in Home to change strength."]), function() return profile().mask end)
    gap(g, "toastGap")
    add(g, "h_toast", { type = "header", name = L["Loot toast"] })
    note(g, "toastContext", grey(L["Background opacity controls the panel and accent. Text and icon opacity controls the content. Set Scale to 100 for normal size."]))
    note(g, "toastHelp", grey(L["Loot toast is off. Turn it on in Home to change opacity, scale and sound. You can still preview the toast."]), function() return profile().toast end)
    colorPicker(g, "background", L["Background color"], L["Choose the background color of loot toasts."])
    local function control(id, key, label)
        local e = ns.Presentation.keys[key]
        add(g, id, { type = "range", width = 1.5, name = label,
            min = e.min, max = e.max, step = 1,
            disabled = function() return not profile().toast end,
            get = e.get, set = function(_, v) ns.Presentation.Set(key, v) end })
    end
    control("backgroundOpacity", "appearance.toast.background-opacity", L["Background opacity"])
    control("textOpacity", "appearance.toast.text-opacity", L["Text opacity"])
    control("iconOpacity", "appearance.toast.icon-opacity", L["Icon opacity"])
    control("scale", "appearance.toast.scale", L["Scale"])
    -- Toast sound (spec settings, "Toast sound picker"; design D5). The list is built when the page is built or
    -- refreshed, since sound packs register with LibSharedMedia after login; a pack registered while the page
    -- is open appears on the next refresh. A saved pack that is gone shows the default.
    local S = ns.Sounds
    local function packs() return ns.Adapter and ns.Adapter.SoundPacks and ns.Adapter.SoundPacks() or nil end
    local function channel() return profile().toastSoundChannel end
    add(g, "toastSound", { type = "select", width = 1.5, name = L["Sound"],
        desc = L["Plays when a new loot toast appears. Select Play to hear the chosen sound."],
        disabled = function() return not profile().toast end,
        values = function()
            local v = {}
            for _, e in ipairs(S.Entries(packs())) do v[e.key] = e.label end
            return v
        end,
        sorting = function()
            local keys = {}
            for _, e in ipairs(S.Entries(packs())) do keys[#keys + 1] = e.key end
            return keys
        end,
        get = function() return S.Effective(profile().toastSound or S.default, packs()) end,
        set = function(_, key)
            profile().toastSound = key
            changed()
        end })
    add(g, "playSound", { type="execute", name=L["Play"],
        disabled=function() return not profile().toast or g.args.toastSound.get() == S.none end,
        func=function()
            local key = g.args.toastSound.get()
            if ns.Adapter.SoundMuted and ns.Adapter.SoundMuted(channel()) then return false end
            if not profile().toast or key == S.none then return false end
            return S.Play(key, channel(), ns.Adapter)
        end })
    add(g, "toastSoundChannel", { type = "select", name = L["Sound channel"],
        desc = L["Master plays even when game sound effects are off."],
        disabled = function() return not profile().toast end,
        values = { Master = L["Master"], SFX = L["Sound effects"] },
        sorting = { "Master", "SFX" },
        get = function() return channel() == "SFX" and "SFX" or "Master" end,
        set = function(_, v) profile().toastSoundChannel = v; changed() end })
    local previews = add(g, "previews", { type = "group", inline = true, name = L["Preview"], args = {} })
    add(previews, "toast", { type = "execute", name = L["Loot toast"], width = 0.8, func = function() ns.Toast.Demo(1, 1) end })
    add(previews, "tooltip", { type = "execute", name = L["Item tooltip"], width = 0.8,
        desc = L["Hold Shift for sample skills and counts."], func = function() return ns.Tooltip.Preview() end })
    add(previews, "tint", { type = "execute", name = L["Icon tint"], width = 0.8, func = function() return ns.Adapter.ShowTintSample(profile()) end })

    local position = add(g, "position", { type = "group", inline = true, name = L["Toast position"], args = {} })
    local function moving() return ns.Toast and ns.Toast.move ~= nil end
    local function idle() return not moving() end
    local function locked() return profile().toastLocked end
    add(position, "locked", { type = "toggle", name = L["Lock position"], hidden = moving,
        get = locked, set = function(_, value) ns.Presentation.Set("appearance.toast.locked", value and "on" or "off") end })
    add(position, "move", { type = "execute", name = L["Move"], width = 0.6,
        hidden = moving, disabled = locked, func = function() ns.Toast.ShowMover() end })
    add(position, "reset", { type = "execute", name = L["Reset position"], width = 0.9,
        desc = L["Move the newest toast back to the top center. Keep colors and scale."],
        hidden = moving, disabled = locked, func = function() ns.Toast.ResetPosition() end })
    add(position, "done", { type = "execute", name = L["Done"], width = 0.6, hidden = idle, func = function() ns.Toast.DoneMove() end })
    add(position, "cancel", { type = "execute", name = L["Cancel"], width = 0.6, hidden = idle, func = function() ns.Toast.CancelMove() end })
    note(position, "help", function()
        if locked() then return grey(L["Clear Lock position to move or reset the toast."]) end
        return grey(L["Drag the sample. Select Done to save or Cancel to discard the change."])
    end, function() return not locked() and idle() end)
    return g
end

---- Materials ------------------------------------------------------------------------------------

-- The client's own (localized) name when it has the item cached, else the English name from the data.
local function itemName(catalog, id)
    local name = ns.Adapter and ns.Adapter.ItemName and ns.Adapter.ItemName(id)
    name = name or (catalog and catalog.itemNames and catalog.itemNames[id])
    return name or L["Item %d"]:format(id)
end

-- Session-only filters; keep metadata outside AceConfig option tables.
local searches = {}

function Options.NotifyChange()
    if Options.registry then Options.registry.Notify(APP) end
    local w=Options.window
    -- NewFormPage subscribes itself. Coalesce changes for the custom pages.
    if sharedOpen() and not w.status and not Options.bound[w.id] and not Options.pending then
        Options.pending=true
        C_Timer.After(0,function()
            Options.pending=nil
            if sharedOpen() and not w.status and not Options.bound[w.id] then w.Refresh() end
        end)
    end
end

local function clearSearch() searches.all = ""; Options.NotifyChange() end
local function searching() return searches.all ~= nil and searches.all ~= "" end
Options.ClearSearch = clearSearch


local function matches(catalog, id, query)
    query = (query or ""):lower()
    if query == "" then return true end
    local english = catalog and catalog.itemNames and catalog.itemNames[id]
    return itemName(catalog, id):lower():find(query, 1, true) ~= nil
        or (english ~= nil and english:lower():find(query, 1, true) ~= nil)
end

function Options.WowheadLink(id)
    return ("https://www.wowhead.com/classic/item=%d"):format(id)
end

function Options.WowheadSpellLink(id)
    return ("https://www.wowhead.com/classic/spell=%d"):format(id)
end

-- The recipes of a profession that use a material, highest skill first (at most three).
-- The recipes of a profession that use a material, highest skill first: spell IDs, the total, the
-- quantity per craft and the skill each is learned at. limit: at most that many (nil: all).
function Options.RecipesUsing(catalog, profession, id, limit)
    local found = {}
    for spell, rec in pairs(catalog and catalog.recipes or {}) do
        if rec.p == profession then
            for i = 1, #rec.r, 2 do
                if rec.r[i] == id then found[#found + 1] = { spell = spell, learn = rec.learn, qty = rec.r[i + 1] } end
            end
        end
    end
    table.sort(found, function(a, b)
        if a.learn ~= b.learn then return a.learn > b.learn end
        return a.spell < b.spell
    end)
    local out, qty, learn = {}, {}, {}
    for i = 1, math.min(#found, limit or #found) do
        out[i], qty[i], learn[i] = found[i].spell, found[i].qty, found[i].learn
    end
    return out, #found, qty, learn
end

local function skillFor(profession)
    local ctx = ns.Context and ns.Context.Get()
    return ctx and ctx.skills and ctx.skills[profession] or nil
end

-- The description of one material: the same wording as the Shift tooltip, one line per row.
function Options.MaterialText(category, profession, id)
    local ctx = ns.Context.Get()
    local catalog, routes = ctx.catalog, ctx.routes
    local result
    if category == "endgame" then
        local e = catalog and catalog.endgame and catalog.endgame[id] and catalog.endgame[id][profession]
        if not e then return " " end
        result = { endgame = { { profession = profession, reason = e[1], source = e[2], via = e[3] ~= 0 and e[3] or nil } } }
    else
        local skill = skillFor(profession)
        local extra = ctx.extra and ctx.extra(profession, id) or nil
        local need = ns.Leveling.Need(routes, profession, id, skill, extra)
        if not need then return L["Your skill is already past every step that uses this material."] end
        result = { leveling = { { profession = profession, need = need } } }
    end
    local lines = {}
    for _, row in ipairs(ns.Wording.Details(result, { catalog = catalog, routes = routes, itemID = id })) do
        lines[#lines + 1] = row.text
    end
    return table.concat(lines, "\n")
end

-- Material page layout (Codex proposal 1): headed sections that each answer one question, grey
-- secondary text, a blank line between sections, and one full-width button per link.
local MUTED = "|cffaaaaaa%s|r"

local function muted(textValue) return MUTED:format(textValue) end
-- Recipes, guides and intermediate notes: #999999, one step quieter than help text.
local function noted(textValue) return ("|cff999999%s|r"):format(textValue) end

local function spacer(group, key)
    add(group, key, { type = "description", width = "full", fontSize = "small", name = " " })
end

local function line(group, key, name, size, hidden)
    add(group, key, { type = "description", width = "full", fontSize = size or "medium", name = neutral(name), hidden = hidden })
end

local function hiddenSpacer(group, key, hidden)
    add(group, key, { type = "description", width = "full", fontSize = "small", name = " ", hidden = hidden })
end

local function copyButton(group, key, name, url)
    add(group, key, { type = "execute", width = 1.5, name = name,
        desc = L["Opens a box with the link selected. Press Ctrl+C to copy it."],
        func = function() ns.Adapter.ShowCopyBox(L["KeepThat - Wowhead link"], url) end })
end

-- What the material is for, in one line ("Alchemy: Flasks for raids", "Blacksmithing: used to make ...").
local function purposeOnly(profession, id)
    local catalog = ns.Context.Get().catalog
    local e = catalog and catalog.endgame and catalog.endgame[id] and catalog.endgame[id][profession]
    if not e then return "" end
    local entry = { profession = profession, reason = e[1], via = e[3] ~= 0 and e[3] or nil }
    return ns.Wording.Purpose(entry, catalog, function(i) return itemName(catalog, i) end)
end

local function purposeLine(profession, id)
    local catalog = ns.Context.Get().catalog
    local e = catalog and catalog.endgame and catalog.endgame[id] and catalog.endgame[id][profession]
    if not e then return " " end
    local entry = { profession = profession, reason = e[1], via = e[3] ~= 0 and e[3] or nil }
    local purpose = ns.Wording.Purpose(entry, catalog, function(i) return itemName(catalog, i) end)
    return L["%s: %s"]:format(ns.Wording.Display(profession), purpose)
end

-- The leveling need for this profession, or nil when every step is behind the player.
local function needFor(profession, id)
    local ctx = ns.Context.Get()
    local extra = ctx.extra and ctx.extra(profession, id) or nil
    return ns.Leveling.Need(ctx.routes, profession, id, skillFor(profession), extra)
end

-- Every character's stock of the item (realm and faction), from the recorder. nil when unknown.
local function stockTotals(id)
    local R = ns.StockRecorder
    if not (R and R.Total) then return nil end
    local total, complete, rows = R.Total(id)
    if total == nil then return nil end
    return total, complete, rows or {}
end

local function ageText(seconds)
    if not (seconds and ns.Stock and ns.Stock.Age) then return nil end
    local unit, n = ns.Stock.Age(seconds)
    if unit == "minute" then return n == 1 and L["(1 minute ago)"] or L["(%d minutes ago)"]:format(n) end
    if unit == "hour" then return n == 1 and L["(1 hour ago)"] or L["(%d hours ago)"]:format(n) end
    if unit == "day" then return n == 1 and L["(1 day ago)"] or L["(%d days ago)"]:format(n) end
    return nil
end

local function holderParts(row)
    local parts = {}
    if (row.bags or 0) > 0 then parts[#parts + 1] = L["%d in bags"]:format(row.bags) end
    if (row.bank or 0) > 0 then parts[#parts + 1] = L["%d in the bank"]:format(row.bank) end
    if (row.mail or 0) > 0 then parts[#parts + 1] = L["%d in the mailbox"]:format(row.mail) end
    return table.concat(parts, L[", "])
end

local function stockLine(id)
    local total, complete, rows = stockTotals(id)
    if not total then
        local count = ns.Adapter.ItemCount and ns.Adapter.ItemCount(id)
        if count then return L["%d in bags"]:format(count) end
        return L["Your stock is not known yet."]
    end
    if total == 0 then return complete and L["None on any of your characters."] or L["None counted yet."] end
    if not complete then return L["At least %d owned. Stock is incomplete."]:format(total) end
    local here = 0
    for _, row in ipairs(rows) do if row.self then here = here + (row.count or 0) end end
    if here == total then return L["%d owned, all on this character"]:format(total) end
    if here == 0 then return L["%d owned, all on your other characters"]:format(total) end
    return L["%d owned - %d on this character, %d on your other characters"]:format(total, here, total - here)
end

-- One line per holding character; the whole block is a function so the row count is never frozen.
local function stockRows(id)
    local _, _, rows = stockTotals(id)
    local out = {}
    for _, row in ipairs(rows or {}) do
        local label = row.self and L["This character"] or row.name
        local text = "  " .. L["%s: %s"]:format(label, holderParts(row))
        local age = not row.self and ageText(row.age) or nil
        if age then text = text .. " " .. noted(age) end
        out[#out + 1] = text
    end
    return table.concat(out, "\n")
end

-- "Still to get" from the count range and the realm-and-faction total; nil until the total is complete.
local function toGetLine(need, id)
    if not need or not need.low then return nil end
    local total, complete = stockTotals(id)
    if not total or not complete then return nil end
    local low, high = math.max(0, need.low - total), math.max(0, need.high - total)
    if high == 0 then return L["You have enough."] end
    if low == high then return L["Still to get: %d"]:format(high) end
    return L["Still to get: %d-%d"]:format(low, high)
end

local function levelingLines(profession, id)
    local need = needFor(profession, id)
    if not need then return L["Your skill is already past every step that uses this material."], nil, nil, nil end
    local usedFor = L["%s, skill %d-%d"]:format(ns.Wording.Display(profession), need.from, need.to)
    local count = ns.Wording.Count(need)
    local howMany = count and L["Needed for remaining %s steps: %s"]:format(ns.Wording.Display(profession), count)
        or L["No count in the guides for these steps."]
    -- The share that goes into an intermediate the route also needs (Runecloth into Bolt of Runecloth).
    local catalog, routes = ns.Context.Get().catalog, ns.Context.Get().routes
    local mats = routes and routes.materials and routes.materials[profession] or {}
    local best
    for via, n in pairs(need.via or {}) do
        if mats[via] and n > 0 and (not best or n > best.n) then best = { via = via, n = n } end
    end
    local also = best and L["Includes %d for %s"]:format(best.n, itemName(catalog, best.via)) or nil
    local guides = need.sources and #need.sources > 0 and L["Guides: %s"]:format(table.concat(need.sources, L[", "])) or nil
    return usedFor, howMany, also, guides
end

-- For an endgame page: what each leveling route still needs of this item, one line per profession.
local function levelingAlso(id, except)
    local ctx = ns.Context.Get()
    local out = {}
    for _, p in ipairs(ns.Leveling.Professions(ctx.routes, id)) do
      if p ~= except then
        local extra = ctx.extra and ctx.extra(p, id) or nil
        local need = ns.Leveling.Need(ctx.routes, p, id, skillFor(p), extra)
        local count = need and ns.Wording.Count(need)
        if count then out[#out + 1] = L["%s: %s still needed"]:format(ns.Wording.Display(p), count) end
      end
    end
    return out
end

-- A small square in a category's color (the same as the icon tint), drawn as an inline texture.
local function swatch(category)
    local c = (profile().colors or {})[category] or { r = 1, g = 1, b = 1 }
    local function b255(v) return math.floor((v or 1) * 255 + 0.5) end
    return ("|TInterface\\Buttons\\WHITE8X8:8:8:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(b255(c.r), b255(c.g), b255(c.b))
end
Options.Swatch = swatch

local function legend()
    return grey(L["%s Endgame   %s Leveling"]:format(swatch("endgame"), swatch("leveling")))
end

-- "Endgame" / "Leveling" with only the word in its category color.
local function categoryWord(category)
    local c = (profile().colors or {})[category]
    local word = category == "endgame" and L["Endgame"] or L["Leveling"]
    return ns.Wording.Paint(ns.Wording.Hex(c), word)
end

-- The item's name in its quality color, as the game shows item names; neutral when not known yet.
local function qualityName(id, name)
    local hex = ns.Adapter.ItemQualityHex and ns.Adapter.ItemQualityHex(id)
    if hex then return ("|c%s%s|r"):format(hex, name) end
    return neutral(name)
end

-- One page per material and profession, whether it is endgame, leveling or both (flags).
local function materialNode(profession, id, flags, name, order)
    local g = { type = "group", name = name, order = order, args = {} }
    local catalog = ns.Context.Get().catalog

    add(g, "title", { type = "description", fontSize = "large", width = "full",
        name = function() return qualityName(id, itemName(catalog, id)) end,
        image = function() return ns.Adapter.ItemIcon and ns.Adapter.ItemIcon(id) or 134400 end,
        imageWidth = 32, imageHeight = 32 })
    scope(g)
    line(g, "context", muted(L["Materials / %s — uses, required amounts and your stock."]:format(ns.Wording.Display(profession))), "small")
    note(g, "legend", legend)
    spacer(g, "s1")
    line(g, "keepHelp", muted(L["These choices apply to every profession. Turn on the category in Home to show marks."]), "small")
    for _, category in ipairs({ "endgame", "leveling" }) do
        if flags[category] then
            add(g, "keep_" .. category, {
                type = "toggle", width = "full",
                name = category == "endgame" and L["Keep for endgame"] or L["Keep for leveling"],
                get = function() return not profile().disabled[category][id] end,
                set = function(_, value) profile().disabled[category][id] = (not value) or nil; changed() end,
            })
            line(g, "keepOff_" .. category, muted(category == "endgame"
                and L["Endgame marks are turned off on the Home page."]
                or L["Leveling marks are turned off on the Home page."]), "small",
                function() return profile()[category] end)
        end
    end

    spacer(g, "s2")

    local recipes, _, qty, learn = Options.RecipesUsing(catalog, profession, id)
    local function recipeName(spell) return catalog.spellNames and catalog.spellNames[spell] or tostring(spell) end

    -- Used for: one line per category, only the category word in its color.
    add(g, "h_used", { type = "header", name = L["Used for"] })
    if flags.endgame then
        line(g, "usedEndgame", function()
            return categoryWord("endgame") .. neutral(L[": %s — %s"]:format(ns.Wording.Display(profession), purposeOnly(profession, id)))
        end)
    end
    if flags.leveling then
        line(g, "usedLeveling", function()
            if not needFor(profession, id) then
                return categoryWord("leveling") .. neutral(L[": %s — your skill is past every step that uses this material."]:format(ns.Wording.Display(profession)))
            end
            return categoryWord("leveling") .. neutral(L[": %s"]:format((levelingLines(profession, id))))
        end)
        local function passed() return needFor(profession, id) == nil end
        hiddenSpacer(g, "s3", passed)
        -- Nothing left to count once the player is past every step: the Used for line says so.
        add(g, "h_many", { type = "header", name = L["How many"], hidden = passed })
        line(g, "many", function() return select(2, levelingLines(profession, id)) or " " end, "medium", passed)
        line(g, "toGet", function() return toGetLine(needFor(profession, id), id) or " " end, "medium",
            function() return passed() or toGetLine(needFor(profession, id), id) == nil end)
        line(g, "also", function() return noted(select(3, levelingLines(profession, id)) or "") end, "small",
            function() return select(3, levelingLines(profession, id)) == nil end)
        line(g, "guides", function() return noted(select(4, levelingLines(profession, id)) or "") end, "small",
            function() return select(4, levelingLines(profession, id)) == nil end)
    end

    -- Every recipe of this profession that uses the item: the name neutral, the details grey.
    spacer(g, "s3r")
    add(g, "h_recipes", { type = "header", name = L["Recipes that use it"] })
    if #recipes == 0 then
        line(g, "norecipe", muted(L["No recipes for this profession are listed in KeepThat's data."]))
    else
        local rows = {}
        for i, spell in ipairs(recipes) do
            rows[i] = L["%s %s"]:format(Options.Neutral(recipeName(spell)),
                noted(L["— %d per craft, skill %d"]:format(qty[i], learn[i])))
        end
        add(g, "recipes", { type = "description", width = "full", fontSize = "medium", name = table.concat(rows, "\n") })
    end

    -- Leveling in other professions (this profession's need is under How many).
    local function others()
        local out = {}
        for _, row in ipairs(levelingAlso(id, profession)) do out[#out + 1] = row end
        return out
    end
    local function none() return #others() == 0 end
    hiddenSpacer(g, "s5", none)
    add(g, "h_alsoLeveling", { type = "header", name = L["For leveling in other professions"], hidden = none })
    line(g, "alsoLeveling", function() return table.concat(others(), "\n") end, "medium", none)

    spacer(g, "s6")
    add(g, "h_stock", { type = "header", name = L["Your stock"] })
    line(g, "stock", function() return stockLine(id) end)
    line(g, "stockRows", function() return stockRows(id) end, "medium", function() return stockRows(id) == "" end)
    spacer(g, "s4")

    add(g, "h_links", { type = "header", name = L["Wowhead link"] })
    line(g, "linkHelp", muted(L["Opens a box with the item link selected. Press Ctrl+C to copy it."]), "small")
    copyButton(g, "link", L["Copy Wowhead link"], Options.WowheadLink(id))
    return g
end

local function sortedMaterials(entries, catalog)
    -- Read localized names once per sort. The item cache can change between calls.
    local names = {}
    for _, id in ipairs(entries) do names[id] = itemName(catalog, id):lower() end
    table.sort(entries, function(a, b)
        local na, nb = names[a], names[b]
        if na ~= nb then return na < nb end
        return a < b
    end)
    return entries
end

-- Which categories the list shows: the ones checked on Home, or both when neither is (so materials
-- can still be looked up). Second value: true when nothing is being marked.
local function shownCategories()
    local p = profile()
    if not p.endgame and not p.leveling then return { endgame = true, leveling = true }, true end
    return { endgame = p.endgame and true or false, leveling = p.leveling and true or false }, false
end

local function visible(flags)
    local shown = shownCategories()
    return (flags.endgame and shown.endgame) or (flags.leveling and shown.leveling) or false
end

local function shoppingAvailable()
    local api = ns.AuctionatorExport
    return api and api.Available and api.Available()
end

local function estimateLines(profession)
    local A = ns.AuctionatorExport
    local lines = A and A.EstimateLines and A.EstimateLines(profession)
    if lines then return lines end
    if A and A.Materials and A.Available() then
        for _, row in ipairs(A.Materials(profession, "leveling")) do
            if row.uncertain then return { L["Stock is incomplete. Searches with uncertain stock have no quantity or cost."] } end
        end
    end
end

local function professionNode(profession, items, catalog, order)
    local g = { type = "group", name = ns.Wording.Display(profession), order = order, childGroups = "tree", args = {} }
    local ids, count = {}, { endgame = 0, leveling = 0 }
    for id, flags in pairs(items) do
        ids[#ids + 1] = id
        if flags.endgame then count.endgame = count.endgame + 1 end
        if flags.leveling then count.leveling = count.leveling + 1 end
    end
    local function shown(id) return visible(items[id]) and matches(catalog, id, searches.all) end
    g.hidden = function()
        for _, id in ipairs(ids) do if shown(id) then return false end end
        return true
    end
    g.args.title = { type = "description", fontSize = "large", width = "full", order = 0.1,
        name = neutral(ns.Wording.Display(profession)) }
    g.args.scope = { type = "description", fontSize = "small", width = "full", order = 0.11,
        name = function() return grey(ns.Presentation.Scope()) end, hidden = sharedOpen }
    g.args.legend = { type = "description", fontSize = "small", width = "full", order = 0.14,
        name = legend }
    g.args.context = { type = "description", fontSize = "medium", width = "full", order = 0.12,
        name = neutral(L["Review %s materials. Select an item for uses, counts and stock. Export a shopping list below."]:format(ns.Wording.Display(profession))) }
    -- A blank line between the introduction and the material count.
    g.args.countGap = { type = "description", fontSize = "small", width = "full", order = 0.15, name = " " }
    g.args.count = { type = "description", fontSize = "small", width = "full", order = 0.2,
        name = function()
            local total, hits = 0, 0
            for _, id in ipairs(ids) do
                if visible(items[id]) then
                    total = total + 1
                    if matches(catalog, id, searches.all) then hits = hits + 1 end
                end
            end
            if searching() then return grey(L["%d of %d materials match your search."]:format(hits, total)) end
            return grey(L["%d materials"]:format(total))
        end }
    -- The search follows you into the profession pages: say so, and let it be cleared from here.
    g.args.searchBanner = { type = "description", fontSize = "small", width = "full", order = 0.25,
        name = function() return neutral(L['Showing materials matching "%s".']:format(searches.all or "")) end,
        hidden = function() return not searching() end }
    g.args.clearSearch = { type = "execute", width = 1.5, order = 0.26, name = L["Clear search"],
        hidden = function() return not searching() end, func = clearSearch }
    g.args.gap = { type = "description", fontSize = "small", width = "full", order = 0.4, name = " " }
    local function noEstimate() return count.leveling == 0 or estimateLines(profession) == nil end
    g.args.exportEstimate = { type = "description", fontSize = "small", width = "full", order = 0.42,
        hidden = noEstimate,
        name = function() return neutral(table.concat(estimateLines(profession) or {}, " ")) end }
    g.args.exportEstimateGap = { type = "description", fontSize = "small", width = "full", order = 0.45,
        name = " ", hidden = noEstimate }
    -- Auctionator shopping lists for this profession, one per category (spec auctionator-export).
    local function exportState()
        local A = ns.AuctionatorExport
        if not A then return false, L["Auctionator is needed."] end
        return A.Available()
    end
    g.args.h_shop = { type = "header", order = 0.5, name = L["Shopping list"] }
    local function exportButton(category, order2)
        return { type = "execute", order = order2, width = 1.5,
            name = category == "endgame" and L["Export endgame list"] or L["Export leveling list"],
            hidden = function() return count[category] == 0 end,
            disabled = function()
                if not shoppingAvailable() then return true end
                local disabled = profile().disabled[category]
                for id, flags in pairs(items) do
                    if flags[category] and not disabled[id] then return false end
                end
                return true
            end,
            func = function()
                local ok, detail = ns.AuctionatorExport.Export(profession, category)
                if ns.addon and ns.addon.Print then
                    if ok then ns.addon:Print(L["Shopping list created with %d searches."]:format(tonumber(detail) or 0))
                    else ns.addon:Print(tostring(detail)) end
                end
            end }
    end
    g.args.exportEndgame = exportButton("endgame", 0.6)
    g.args.exportLeveling = exportButton("leveling", 0.61)
    g.args.exportHelp = { type = "description", fontSize = "small", width = "full", order = 0.7,
        name = function()
            local ok, why = exportState()
            return grey(ok and L["Creates or replaces the category's KeepThat shopping list in Auctionator."] or tostring(why))
        end }
    for i, id in ipairs(sortedMaterials(ids, catalog)) do
        local flags = items[id]
        local base = itemName(catalog, id)
        local node = materialNode(profession, id, flags, base, i)
        -- In the tree: a swatch per category (the tint colors), then the neutral name.
        node.name = function()
            local marks = (flags.endgame and swatch("endgame") or "") .. (flags.leveling and swatch("leveling") or "")
            return L["%s %s"]:format(marks, neutral(itemName(catalog, id)))
        end
        node.hidden = function() return not shown(id) end
        g.args["i" .. id] = node
    end
    return g
end

-- profession -> { endgame = { itemID... }, leveling = { itemID... } } (lists per category)
local function materialsByProfession(catalog, routes)
    local out = {}
    local function bucket(p, cat)
        out[p] = out[p] or { endgame = {}, leveling = {} }
        return out[p][cat]
    end
    for id, byProfession in pairs(catalog and catalog.endgame or {}) do
        for p in pairs(byProfession) do local b = bucket(p, "endgame"); b[#b + 1] = id end
    end
    local seen = {}
    local function addLeveling(p, id)
        local key = p .. ":" .. id
        if seen[key] then return end
        seen[key] = true
        local b = bucket(p, "leveling"); b[#b + 1] = id
    end
    for p, mats in pairs(routes and routes.materials or {}) do
        for id in pairs(mats) do addLeveling(p, id) end
    end
    -- Materials only an extra source (DFL Profession Journal) uses, so they can be reviewed and turned off.
    local PJ = ns.ProfessionJournal
    if ns.Context.extra and PJ and PJ.Items and PJ.PROFESSIONS then
        for _, p in ipairs(PJ.PROFESSIONS) do
            local ok, items = pcall(PJ.Items, p)
            for _, id in ipairs(ok and items or {}) do addLeveling(p, id) end
        end
    end
    return out
end

-- profession -> { [itemID] = { endgame = bool, leveling = bool } }: one entry per material.
function Options.MaterialsByProfession(catalog, routes)
    local out = {}
    for p, cats in pairs(materialsByProfession(catalog, routes)) do
        out[p] = {}
        for _, category in ipairs({ "endgame", "leveling" }) do
            for _, id in ipairs(cats[category]) do
                out[p][id] = out[p][id] or { endgame = false, leveling = false }
                out[p][id][category] = true
            end
        end
    end
    return out
end

-- A record holds a path, never a second copy of the player's marks. Resolve
-- the registered nodes again after a journal, profile or inventory refresh.
function Options.CollectionSource()
    local controls, source = {}, {tabStyle="underline"}
    source.categories = {
        { id = "endgame", label = L["Keep for endgame"], rgb = {0.64,0.21,0.93} },
        { id = "leveling", label = L["Keep for leveling"], rgb = {0.12,1,0} },
    }
    source.strings = {
        tree=L["Tree"], ledger=L["Ledger"], gallery=L["Gallery"], search=L["Search materials"],
        clear=L["Clear search"], all=L["All"], none=L["Unmarked"], choose=L["Select an item to inspect"],
        back=L["Back"], inspect=L["Inspect"], details=L["Recipes & stock"], columns=L["Required / Owned / Need"],
        empty=L["No matches"], required=L["Required"], owned=L["Owned"], remaining=L["Remaining"],
    }
    function source.getMode() return profile().materialView end
    function source.setMode(mode)
        if mode == "tree" or mode == "ledger" or mode == "gallery" then profile().materialView = mode end
    end
    local function toggle(id, category, profession)
        local group = controls[profession]
        local node = group and group["i" .. id]
        return node and node.args["keep_" .. category]
    end
    function source.getMark(id, category, profession)
        local control = toggle(id, category, profession)
        if control then return control.get() end
    end
    function source.setMark(id, category, on, profession)
        local control = toggle(id, category, profession)
        if control and control.get() ~= on then control.set(nil, on) end
    end
    function source.run(action, profession, id)
        local args = controls[profession]
        if not args then return end
        if action == "link" then
            local node = args["i" .. id]
            if node then node.args.link.func() end
        elseif action == "exportEndgame" or action == "exportLeveling" then
            local button = args[action]
            if not button.hidden() and not button.disabled() then button.func() end
        end
    end
    function source.shoppingLists(preferred)
        local lists = {}
        if not shoppingAvailable() then return lists end
        for profession,args in pairs(controls) do
            local list = {id=profession, title=ns.Wording.Display(profession),
                exportEndgame=not args.exportEndgame.disabled(), exportLeveling=not args.exportLeveling.disabled()}
            if list.exportLeveling then
                local lines = estimateLines(profession)
                if lines then list.summary = table.concat(lines, " ") end
            end
            lists[#lists+1] = list
        end
        table.sort(lists,function(a,b)
            if a.id == preferred or b.id == preferred then return a.id ~= b.id and a.id == preferred end
            return a.title < b.title
        end)
        return lists
    end
    function source.groups()
        if source.clear then source.clear() end
        local ctx = ns.Context.Get()
        local nodes = Options.Tree().args.materials.args
        local groups = {}
        controls = {}
        for _, cat in ipairs(source.categories) do
            local c = profile().colors[cat.id]
            cat.rgb = { c.r, c.g, c.b }
        end
        for profession, items in pairs(Options.MaterialsByProfession(ctx.catalog, ctx.routes)) do
            local node = nodes[profession]
            local any = false
            for _, flags in pairs(items) do if visible(flags) then any = true; break end end
            if node then controls[profession] = node.args end
            if node and any then
                local group = { id = profession, title = ns.Wording.Display(profession), skill = skillFor(profession),
                    itemsByID = items }
                groups[#groups+1] = group
            end
        end
        table.sort(groups, function(a,b) return a.title < b.title end)
        local first = groups[1]
        for _, group in ipairs(groups) do
            if group.skill and group.skill > 0 then first = group; break end
        end
        for _, group in ipairs(groups) do group.expanded = group == first end
        return groups
    end
    function source.children(group)
        local catalog, ids, rows = ns.Context.Get().catalog, {}, {}
        for id, flags in pairs(group.itemsByID) do
            if visible(flags) then ids[#ids+1] = id end
        end
        for _, id in ipairs(sortedMaterials(ids, catalog)) do
            local need = group.itemsByID[id].leveling and needFor(group.id, id)
            local total, complete = stockTotals(id)
            local item = { id="i"..id, itemID=id, title=itemName(catalog,id), icon=ns.Adapter.ItemIcon and ns.Adapter.ItemIcon(id) or 134400,
                required=need and (ns.Wording.Count(need) or "?") or "–", remaining=need and "?" or "–", complete=complete and total ~= nil,
                owned=total and (complete and tostring(total) or L["%d+"]:format(total)) or "?" }
            if need and need.low then
                if item.complete then
                    local lo, hi = math.max(0,need.low-total), math.max(0,need.high-total)
                    item.shortage = hi
                    item.remaining = lo == hi and tostring(hi) or L["%d–%d"]:format(lo,hi)
                else item.remaining = "?" end
            end
            rows[#rows+1] = item
        end
        return rows
    end
    function source.matches(_, item, query)
        return tostring(item.itemID) == query or matches(ns.Context.Get().catalog, item.itemID, query)
    end
    function source.detail(group,item)
        local args = controls[group.id][item.id].args
        local sections = {}
        local function section(title, keys)
            local rows = {}
            for _, key in ipairs(keys) do
                local field = args[key]
                if field and not (field.hidden and field.hidden()) then
                    local text = type(field.name) == "function" and field.name() or field.name
                    for line in text:gmatch("[^\n]+") do rows[#rows+1] = line end
                end
            end
            if #rows > 0 then sections[#sections+1] = { title=title, rows=rows } end
        end
        section(L["Used for"], {"usedEndgame","usedLeveling","many","also","guides","alsoLeveling"})
        section(L["Your stock"], {"stock","stockRows"})
        section(L["Recipes that use it"], {"recipes","norecipe"})
        local detail = { sections=sections, actions={{ id="link", label=args.link.name }},
            description=not item.complete and L["Stock is incomplete. The remaining quantity is unknown."] or nil }
        local _, off = shownCategories()
        if off then
            table.insert(sections,1,{rows={L["Both categories are turned off on Home. All materials are shown, but none are marked."]}})
        end
        if source.display then source.display(group,item,detail) end
        return detail
    end
    return source
end

-- The drawer owns its own scroll position. The collection stays mounted underneath.
local function shoppingDrawer(body, view, source, selectedProfession)
    local lib = ns.Libraries
    local shop = { forms = {} }
    local owner, intro, footer, viewportHeight, preferred
    local function professionForm(parent, group)
        local form
        local function export(key, title)
            return { title=title,
                disabled=function()
                    if not form.list[key] then return L["No materials are marked for this category."] end
                end,
                run=function()
                    if owner == profile() and shop.drawer.frame:IsVisible() then
                        source.run(key, group.id)
                    end
                end }
        end
        form = assert(lib.Call("NewForm",parent,{
            {heading=group.title},
            {visible=function() return form.list.summary end, create=function(f)
                local status = assert(lib.Call("NewStatus",f))
                return {frame=status.frame, Refresh=function(w)
                    return status.Render(w,"info",L["Leveling"],form.list.summary)
                end}
            end},
            {actions={export("exportEndgame",L["Export endgame list"]),
                export("exportLeveling",L["Export leveling list"])}},
        }))
        return form
    end
    local function render(parent, width)
        intro = intro or assert(lib.Call("NewStatus",parent))
        footer = footer or assert(lib.Call("NewStatus",parent))
        intro.frame:SetPoint("TOPLEFT")
        local y = intro.Render(width,"info",L["Auctionator"],
            L["Export marked materials for a whole profession. Search and filters do not change these lists."])
        for _,form in pairs(shop.forms) do form.frame:Hide() end
        for _,group in ipairs(source.shoppingLists(preferred)) do
            local form = shop.forms[group.id] or professionForm(parent,group)
            shop.forms[group.id], form.list = form, group
            form.frame:SetPoint("TOPLEFT",0,-y-12)
            form.frame:Show()
            y = y+12+form.Refresh(width)
        end
        footer.frame:SetPoint("TOPLEFT",0,-y-12)
        return y+12+footer.Render(width,"warning",L["Export"],
            L["Each export replaces the matching KeepThat list in Auctionator."])
    end
    shop.drawer = assert(lib.Call("NewDrawer",body,{back=L["Back"],render=render}))
    shop.button = assert(lib.Call("NewControl",body,{kind="button",title=L["Shopping lists"],run=function()
        if not shoppingAvailable() or not body:IsVisible() then return end
        preferred = selectedProfession()
        local resume = view.collection.Suspend()
        if not resume then return end
        local back = view.Guard(function() if view.Refresh() then resume() end end)
        owner = profile()
        -- NewDrawer measures its parent synchronously. Limit the outer scroll
        -- to the visible page until Back restores the full collection.
        body:SetHeight(viewportHeight)
        if not shop.drawer.Open("lists",L["Shopping lists"],back) then back() end
    end}))
    shop.button.frame:SetPoint("TOPRIGHT")
    function shop.layout(width,height)
        viewportHeight = height
        view.OnLeave(shop.drawer.Close,"shopping")
        local shown = shoppingAvailable()
        shop.button.frame:SetShown(not not shown)
        if not shown or owner ~= profile() then shop.drawer.Close() end
        if not shown then return 0 end
        return shop.button.Refresh(math.min(width,180))+8
    end
    return shop
end

local function collectionPage()
    local lib = ns.Libraries
    if not lib.Has or not lib.Has("NewCollectionPage","NewCollectionBrowser") then return end
    local source = Options.CollectionSource()
    local render = lib.Call("NewCollectionPage",source)
    if type(render) ~= "function" then return end
    local cue, status, current, width, top
    return function(body,w,view,h)
        width = w
        if not view.shopping and shoppingAvailable() and lib.Has("NewDrawer","NewControl","NewForm","NewStatus") then
            view.shopping = shoppingDrawer(body,view,source,function() return current and current.group end)
        end
        top = view.shopping and view.shopping.layout(w,h) or 0
        if not source.clear and lib.Has("NewItemCue","NewActionMenu","NewStatus") then
            cue = lib.Call("NewItemCue",body,{
                select=function() view.collection.Inspect() end,
                run=function(_,action)
                    if current then source.run(action,current.group,current.id) end
                end,
            })
            status = lib.Call("NewStatus",body)
            source.clear = function()
                current = nil
                if cue then cue.frame:Hide() end
                if status then
                    local _, off = shownCategories()
                    status.frame:ClearAllPoints()
                    status.frame:SetPoint("TOPLEFT",0,-top-(view.collection and view.collection.frame:GetHeight() or 0))
                    status.Render(width,off and "warning" or "info",L["Marks"],
                        off and L["Both categories are turned off on Home. All materials are shown, but none are marked."] or legend())
                    status.frame:Show()
                end
            end
            source.display = function(group,item,detail)
                current = {group=group.id,id=item.itemID}
                local actions = {{id="link",title=L["Copy Wowhead link"]}}
                if not view.shopping and shoppingAvailable() then
                    local args = Options.Tree().args.materials.args[group.id].args
                    for _, key in ipairs({"exportEndgame","exportLeveling"}) do
                        if not args[key].disabled() then actions[#actions+1]={id=key,title=args[key].name} end
                    end
                end
                local lines = {}
                for _, k in ipairs({"required","owned","remaining"}) do
                    lines[#lines+1]={label=source.strings[k],value=item[k]}
                end
                for _, section in ipairs(detail.sections) do
                    if section.rows[1] then lines[#lines+1]={label=section.title,value=section.rows[1],shift=true} end
                end
                local warning = status and not item.complete and (not cue or width >= 460)
                local cueWidth = warning and cue and math.floor(width * 0.55) or width
                if cue then
                    local badge = (item.complete or warning) and group.title or L["%s · Stock incomplete"]:format(group.title)
                    cue.Bind({id=item.id,title=qualityName(item.itemID,item.title),icon=item.icon,badge=badge,actions=actions,
                        lines=lines,hint=L["Hold Shift for details. Right-click for actions."]},cueWidth)
                    cue.frame:Show()
                end
                if status then
                    status.frame:SetShown(not not warning)
                    if warning then
                        local x = cue and cueWidth+6 or 0
                        status.frame:ClearAllPoints()
                        status.frame:SetPoint("TOPLEFT",x,-top-view.collection.frame:GetHeight())
                        status.Render(width-x,"warning",L["Stock"],L["Remaining quantity unknown."])
                    end
                end
            end
        end
        local y = top+render(body,w,view,math.max(1,h-top-((cue or status) and 50 or 0)))
        view.collection.frame:SetPoint("TOPLEFT",0,-top)
        if cue then cue.frame:SetPoint("TOPLEFT",0,-y) end
        if cue or status then y = y + math.max(50, status and status.frame:GetHeight() or 0) end
        -- A short page must scroll inside the drawer, never the covered browser.
        if view.shopping and view.shopping.drawer.frame:IsShown() then
            body:SetHeight(h)
            view.shopping.drawer.Refresh()
            return h
        end
        return y
    end
end

local function navigateCollection(query, result, found)
    local w = Options.window
    if not w then return Options.Open("materials") end
    local ok, opened = pcall(function()
        -- Opening the page that is already open keeps its drawer over the browser.
        local shop = w.shopping
        if shop and shop.drawer.frame:IsShown() then shop.drawer.Close() end
        Options.Open("materials")
        local browser = w.collection
        if w.status then return true end
        if not sharedOpen() or not browser then return false end
        if browser.filter ~= 0 then browser.Filter(0) end
        browser.SetQuery(query or "")
        if not result then
            if browser.mode == "ledger" then
                local first
                for _, hit in ipairs(found or {}) do
                    if hit.visible ~= false then
                        if hit.profession == browser.group then return true end
                        first = first or hit.profession
                    end
                end
                if first then browser.SetGroup(first) end
            end
            return true
        end
        if not browser.Select(result.profession, "i"..result.itemID) then return false end
        if browser.mode == "ledger" then browser.Inspect() end
        return true
    end)
    if not ok then ns.Log.Failure("options",opened) end
    return ok and opened
end

-- One result per tree path (profession and material).
function Options.Find(query)
    local ctx = ns.Context.Get()
    local found = {}
    for profession, items in pairs(Options.MaterialsByProfession(ctx.catalog, ctx.routes)) do
        for id in pairs(items) do
            if matches(ctx.catalog, id, query) then
                found[#found + 1] = { name = itemName(ctx.catalog, id), itemID = id, profession = profession,
                    categoryName = L["Materials"], professionName = ns.Wording.Display(profession),
                    visible = visible(items[id]), flags = items[id] }
            end
        end
    end
    table.sort(found, function(a, b)
        if a.name:lower() ~= b.name:lower() then return a.name:lower() < b.name:lower() end
        if a.profession ~= b.profession then return a.profession < b.profession end
        return a.itemID < b.itemID
    end)
    return found
end

function Options.OpenSearch(query, found)
    return navigateCollection(query,nil,found)
end

function Options.OpenMaterial(result)
    return navigateCollection("",result)
end

-- One Materials page: profession, then material, following the Home checkboxes.
function Options.Materials(order)
    local g = page(L["Materials"], order)
    g.childGroups = "tree"
    add(g, "title", { type = "description", fontSize = "large", width = "full", name = L["Materials"], hidden = sharedOpen })
    scope(g)
    text(g, "about", L["Select a profession, then an item. Review its uses, recipes, required amounts and your stock."])
    note(g, "help", grey(L["Choose a profession, then a material. The list follows your selections on Home."]))
    note(g, "legend", legend)
    note(g, "none", grey(L["Both categories are turned off on Home. All materials are shown, but none are marked."]),
        function() return not select(2, shownCategories()) end)
    gap(g, "gSearch")
    add(g, "search", { type = "input", width = "full", name = L["Search materials"],
        get = function() return searches.all or "" end,
        set = function(_, value) searches.all = value; Options.NotifyChange() end })
    note(g, "searchHelp", grey(L["Enter part of an item name and press Enter."]))
    add(g, "clearSearch", { type = "execute", width = 1.5, name = L["Clear search"],
        hidden = function() return not searching() end, func = clearSearch })
    text(g, "noMatches", function() return L['No materials match "%s".']:format(searches.all or "") end,
        function()
            if not searches.all or searches.all == "" then return true end
            local ctx = ns.Context.Get()
            for _, items in pairs(Options.MaterialsByProfession(ctx.catalog, ctx.routes)) do
                for id, flags in pairs(items) do
                    if visible(flags) and matches(ctx.catalog, id, searches.all) then return true end
                end
            end
            return false
        end)
    local ctx = ns.Context.Get()
    local byProfession = Options.MaterialsByProfession(ctx.catalog, ctx.routes)
    local names = {}
    for p in pairs(byProfession) do names[#names + 1] = p end
    table.sort(names, function(a, b) return ns.Wording.Display(a) < ns.Wording.Display(b) end)
    for i, p in ipairs(names) do
        g.args[p] = professionNode(p, byProfession[p], ctx.catalog, i + 10)
    end
    return g
end

---- Integrations ---------------------------------------------------------------------------------

Options.INTEGRATIONS = {
    { key = "baganator", name = "Baganator" },
    { key = "bagnon", name = "Bagnon" },
    { key = "ellesmereui", name = "EllesmereUI Bags" },
    { key = "auctionator", name = "Auctionator" },
    { key = "professionjournal", name = "DFL Profession Journal" },
}

-- ns.Integrations.Status(key) is written by the integrations; it may be missing, and its answer is
-- read defensively: { detected = bool, working = bool, reason = string }.
local function integrationStatus(key)
    local fn = ns.Integrations and ns.Integrations.Status
    if type(fn) ~= "function" then return end
    local ok, status = pcall(fn, key)
    if ok and type(status) == "table" then return status end
end

function Options.StatusText(key, status)
    if ns.client == "era" then return L["Not available on Classic Era."] end
    local s = status or integrationStatus(key)
    if not s then return L["Status not known yet."] end
    if not s.detected then return L["Not detected."] end
    if s.working then return L["Detected and working."] end
    local reason = type(s.reason) == "string" and s.reason or ""
    if reason == "off" then return L["Detected, turned off here."] end
    if reason == "not started" then return L["Detected, starts when its setting is on."] end
    if reason == "not on Classic Era" then return L["Not available on Classic Era."] end
    local why = reason:match("^failed: (.+)$")
    if why then return L["Stopped after an error: %s"]:format(why) end
    return L["Detected but not working."]
end

-- Status line under each addon: grey, short, amber only for a failure (the reason is in /kt log).
function Options.StatusLine(key)
    local st = integrationStatus(key)
    local status = Options.StatusText(key, st)
    if st and type(st.reason) == "string" and st.reason:find("^failed: ") then
        return ("|cffd9a066%s|r"):format(L["Stopped after an error. See /kt log."])
    end
    return grey(status)
end

local integrationPurpose = {
    baganator = L["Tints bag and bank icons. Turn on Icon tint and select locations in Home."],
    bagnon = L["Tints bag and bank icons. Turn on Icon tint and select locations in Home."],
    ellesmereui = L["Tints item icons. Turn on Icon tint and select locations in Home."],
    auctionator = L["Exports shopping lists from Materials. Export replaces the category's KeepThat list."],
    professionjournal = L["Adds profession routes to leveling counts. Counts use your current skill."],
}

function Options.Integrations(order)
    local g = page(L["Integrations"], order)
    if ns.client == "era" then
        text(g, "era", L["Integrations are not yet available on Classic Era."])
        return g
    end
    introduction(g, L["Connect your other addons"], L["Select optional addon support. Each row shows its function and status."])
    for i, row in ipairs(Options.INTEGRATIONS) do
        local key = row.key
        if i == 1 then add(g, "bags", { type = "header", name = L["Bags and bank"] })
        elseif key == "auctionator" then add(g, "crafting", { type = "header", name = L["Shopping and professions"] }) end
        add(g, "use_" .. key, {
            type = "toggle", width = "full", name = row.name, descStyle = "inline",
            desc = function()
                local purpose = grey(integrationPurpose[key])
                return L["%s  ·  %s"]:format(purpose, Options.StatusLine(key))
            end,
            disabled = function() return ns.client == "era" end,
            get = function() return profile().integrations[key] end,
            set = function(_, value) profile().integrations[key] = value and true or false; changed() end,
        })
        if key == "auctionator" then
            -- Spec settings, "Estimate leveling cost setting": off by default; one setting for the page and the tooltip.
            -- It sits in an inline box under the Auctionator row so it reads as part of that integration.
            local function reason()
                local A = ns.AuctionatorExport
                if not (A and A.EstimateReason) then return L["Auctionator is needed."] end
                return A.EstimateReason()
            end
            local box = { type = "group", inline = true, name = L["Auctionator options"], args = {} }
            add(g, "options_auctionator", box)
            add(box, "estimateLevelingCost", {
                type = "toggle", width = "full", name = L["Estimate leveling cost"],
                disabled = function() return reason() ~= nil end,
                get = function() return profile().estimateLevelingCost == true end,
                set = function(_, value)
                    profile().estimateLevelingCost = value and true or false
                    if ns.Log then ns.Log.Record("auctionator", profile().estimateLevelingCost and "estimate on" or "estimate off") end
                    if ns.AuctionatorExport and ns.AuctionatorExport.ResetEstimate then ns.AuctionatorExport.ResetEstimate() end
                    changed()
                end,
            })
            add(box, "help_estimate", { type = "description", fontSize = "small", width = "full",
                hidden = function() return reason() ~= nil end,
                name = function()
                    return grey(L["The profession page shows the estimated cost of the leveling list."] .. " "
                        .. L["Hold Shift over a material to see the estimated cost of the amount you still need."])
                end })
            add(box, "why_estimate", { type = "description", fontSize = "small", width = "full",
                hidden = function() return reason() == nil end,
                name = function() return grey(reason() or "") end })
        end
    end
    return g
end

---- Profiles and diagnostics -------------------------------------------------------------------------------------

local function db() return ns.addon and ns.addon.db end

local function testing()
    return ns.TestSettings and ns.TestSettings.State() == "on" or false
end

-- Keep the raw AceDB keys. Each profile callback invalidates pending decisions,
-- including a switch away and back to the same name.
local profilesPage, profileOwner = nil, {}
local function reserved(key)
    return key:lower() == "keepthat test"
end

local function readProfiles()
    local d = db()
    if not d or not d.sv or not d.keys or not d.keys.char or not d.sv.profileKeys
        or (ns.Libraries and not ns.Libraries.Has("NewProfilesPage")) then
        return nil, L["Profile management is unavailable. Check the installed libraries and reload."]
    end
    local active, char, sv = d:GetCurrentProfile(), d.keys.char, d.sv
    if testing() or reserved(active) then
        return nil, L["Profile changes are unavailable while test settings are on. Type /kt testsettings off to restore your settings."]
    end
    local names, deletable = {}, {}
    for key, value in pairs(sv.profiles or {}) do
        if type(key) == "string" and type(value) == "table" and not reserved(key) then
            names[#names + 1] = key
            if key ~= active and key ~= "Default" and key ~= char then deletable[key] = true end
        end
    end
    for character, assigned in pairs(sv.profileKeys) do
        deletable[character], deletable[assigned] = nil, nil
    end
    -- Another character in a test run still needs its original profile for Restore.
    for character, data in pairs(sv.char or {}) do
        deletable[character] = nil
        local marker = type(data) == "table" and data.testSettings
        if type(marker) == "table" and marker.profile then deletable[marker.profile] = nil end
    end
    if profileOwner.db ~= d then profileOwner = { db=d } end
    return {owner=profileOwner, active=active, character=char, default="Default",
        names=names, deletable=deletable}
end

local function applyProfile(op, key, from)
    local state, reason = readProfiles()
    if not state then return false, reason end
    local changedReason = L["Profile changed. Cancel and try again."]
    if state.active ~= from or type(key) ~= "string" then return false, changedReason end
    if reserved(key) then return false, L["KeepThat Test is reserved for test settings."] end
    local d = db()
    local saved = d.sv.profiles and type(d.sv.profiles[key]) == "table"
    if op == "create" then
        local name = key:lower()
        if key == "" or key:find("^%s") or key:find("%s$") or key:find("[|%c]")
            or select(2,key:gsub("[^\128-\191]","")) > 50 then
            return false, L["Enter a name of 1 to 50 characters without vertical bars."]
        end
        if name == "default" or name == from:lower() or name == state.character:lower() then
            return false, L["Choose a unique profile name."]
        end
        for _, other in ipairs(state.names) do
            if other:lower() == name then return false, L["Choose a unique profile name."] end
        end
        for character, assigned in pairs(d.sv.profileKeys) do
            if key == character or key == assigned then return false, L["Choose a unique profile name."] end
        end
        d:SetProfile(key)
    elseif op == "switch" and key ~= from and (saved or key == state.character or key == state.default) then
        d:SetProfile(key)
    elseif op == "reset" and key == from then
        d:ResetProfile()
    elseif op == "copy" and saved and key ~= from then
        d:CopyProfile(key)
    elseif op == "delete" and state.deletable[key] then
        d:DeleteProfile(key)
    else
        return false, changedReason
    end
    return true
end

Options.ProfileActions = {read=readProfiles, apply=applyProfile}

function Options.Advanced(order)
    local g = page(L["Advanced"], order)
    introduction(g, L["Troubleshooting"], L["Record and copy a report to diagnose problems."])
    add(g, "debug", {
        type = "toggle", width = "full", name = L["Enable debug recording"],
        get = function() return profile().debug end,
        set = function(_, value) ns.Log.SetDebug(value == true); changed() end,
    })
    note(g, "debugHelp", grey(L["Turn recording on. Repeat the problem. Open the report. Press Ctrl+A, then Ctrl+C to copy it. Turn recording off."]))
    add(g,"clear",{type="execute",name=L["Clear recording"],
        disabled=function() return #db().global.log==0 and #ns.Log.failures==0 end,
        func=function()
            ns.Log.ConfirmClear(Options.NotifyChange)
        end})
    note(g, "clearHelp", grey(L["Use /kt log clear to clear diagnostics after confirmation. Settings and material choices stay the same."]))
    add(g, "report", {
        type = "execute", width = 1.5, name = L["Show debug report"],
        func = function() ns.Export.Show(L["KeepThat debug report"], ns.Log.SupportReport(), "diagnostics") end,
    })
    return g
end

---- About ----------------------------------------------------------------------------------------

-- About: the name large, the version small and grey, one sentence, then the commands (neutral) with grey
-- explanations, each on its own line.
local function commandList()
    return {
        { "kt", "/kt", L["Open these settings."] },
        { "find", "/kt find <name>", L["Find a material and open its settings when there is one match."] },
        { "demo", "/kt demo", L["Show sample toasts, a random item tooltip and an isolated tint."] },
        { "debug", "/kt debug on", L["Record diagnostics while you repeat a problem."] },
        { "log", "/kt log", L["Copy the debug report to share it."] },
    }
end

function Options.About(order)
    local g = page(L["About"], order)
    add(g, "title", { type = "description", fontSize = "large", width = "full", name = L["KeepThat"], hidden = sharedOpen })
    scope(g)
    note(g, "version", grey(L["Version %s"]:format(tostring(ns.version))))
    gap(g, "g0")
    text(g, "what", L["Marks the materials worth keeping, so you do not sell what you will need later."])
    gap(g, "g1")
    add(g, "h_cmds", { type = "header", name = L["Commands"] })
    local commands = commandList()
    for _, c in ipairs(commands) do
        text(g, "cmd_" .. c[1], L["|cffdddddd%s|r  %s"]:format(c[2], grey(c[3])))
    end
    gap(g, "helpGap")
    add(g, "h_help", { type = "header", name = L["Find the right command"] })
    text(g, "helpAppearance", L["/kt help appearance — visual settings, valid values and focused previews."])
    text(g, "helpDomain", L["/kt help domain — finding materials and opening feature pages."])
    text(g, "helpDiagnostics", L["/kt help diagnostics — recording, copying and clearing diagnostic reports."])
    note(g, "commandHelp", grey(L["Use /kt status to check settings. Use /kt get <key> to read a value. Use /kt set <key> <value> to change it."]))
    return g
end

local function cliPage()
    local form
    return function(body,width)
        if not form then
            local entries={}
            for _,cmd in ipairs(commandList()) do entries[#entries+1]={cmd[2],cmd[3]} end
            local function rows(list)
                return function(parent) return assert(ns.Libraries.Call("NewCommandList",parent,list)) end
            end
            form=assert(ns.Libraries.Call("NewForm",body,{
                {heading=L["Commands"]},
                {description=L["Enter commands in chat. Replace text in angle brackets with your own value."]},
                {create=rows(entries)},
                {heading=L["Find the right command"]},
                {description=L["Use topic help for more options and examples."]},
                {create=rows({
                    {"/kt help appearance",L["Visual settings, valid values and focused previews."]},
                    {"/kt help domain",L["Finding materials and opening feature pages."]},
                    {"/kt help diagnostics",L["Recording, copying and clearing diagnostic reports."]},
                })},
                {description=Options.Tree().args.about.args.commandHelp.name},
            }))
            form.frame:SetPoint("TOPLEFT")
        end
        return form.Refresh(width)
    end
end

local function aboutPage()
    local about
    return function(body, width)
        if not about then
            about = assert(ns.Libraries.Call("NewAbout", body, math.max(width, 180), ns.LibThatThatPins, {
                heading = L["KeepThat · Version %s"]:format(tostring(ns.version or "unknown")),
                purpose = L["Mark materials worth saving for your professions."],
                gettingStarted = L["Getting started"],
                guide = L["Choose what to mark on Home. Use Materials to review recipes and stock across characters."],
                libraries = L["Libraries"],
                libraryHelp = L["Compare the included versions with the ones loaded for this session."],
                library = L["Library"], embedded = L["Embedded"], active = L["Active"], status = L["Status"],
                missing = L["Missing"], older = L["Older"], newer = L["Newer"], matching = L["Matching"],
            }))
        end
        assert(about.Refresh(width))
        return about.height
    end
end

---- Registration ---------------------------------------------------------------------------------

function Options.Build()
    return {
        type = "group", name = neutral(APP), childGroups = "tree",
        args = {
            home = Options.Home(1), materials = Options.Materials(2),
            integrations = Options.Integrations(3), appearance = Options.Appearance(4),
            advanced = Options.Advanced(5), about = Options.About(7),
        },
    }
end

-- The Materials entry in the game's Settings window: a launcher, not the tree. Leaving the full
-- tree there froze the game for over a minute on WoW Forever; the KeepThat window does not.
Options.LAUNCHER = APP .. " Materials"

Options.IsOpen = sharedOpen

function Options.Close()
    if Options.window then Options.window.Close() end
end

function Options.Open(pageName)
    local id = pageName or "home"
    if id:match("^integrations/") and not ns.Presentation.pages[id] then id = "integrations" end
    if id == "integrations" and ns.client ~= "era" then
        local first = Options.INTEGRATIONS[1].key
        for _, row in ipairs(Options.INTEGRATIONS) do
            local status = integrationStatus(row.key)
            if status and status.detected then first = row.key; break end
        end
        id = "integrations/" .. first
    end
    if not Options.window then
        ns.addon:Print(L["KeepThat settings are unavailable. Check the installed libraries and reload."])
        return false
    end
    if id == "profiles" and (not profilesPage or not ns.Libraries.Has("NewProfilesPage")) then
        ns.addon:Print(L["Profile management is unavailable. Check the installed libraries and reload."])
        return false
    end
    local opened, reason = Options.window.Open(id)
    if ns.Log then ns.Log.Record("options", "opened " .. id) end
    return opened, reason
end

-- Only bind published fields. Neither registry refresh nor a launcher builds
-- an Ace widget or walks the material tree.
Options.bound={}
local function register()
    local registry=ns.Libraries and ns.Libraries.Call("NewSettingsRegistry")
    if registry and type(registry.Register)=="function" then
        local ok,registered=pcall(registry.Register,APP,Options.Tree)
        if ok and registered then Options.registry=registry end
    end
end

local function formPage(id,title,items)
    Options.bound[id]=true
    local page
    return function(body,width,view)
        if not page then
            if not Options.registry then register() end
            page=assert(ns.Libraries.Call("NewFormPage",{
                id=id,title=title,scope=profile,app=APP,registry=Options.registry,items=items,
                strings={disabled=L["Unavailable"],failed=L["Check the display settings and try again."]},
            }))
        end
        local height=page.render(body,width,view)
        if id=="advanced" and ns.Export and ns.Export.Recovery then
            return ns.Export.Recovery(body,width,view,height)
        end
        return height
    end
end

local function homeCards(parent)
    local cards,bindings={},{}
    local owner
    for i,id in ipairs({"endgame","leveling"}) do
        local option=Options.Tree().args.home.args[id]
        cards[i]={id=id,title=option.name,description=option.desc}
    end
    local function read(id)
        local binding=assert(Options.registry.Resolve(APP,{"home",id}))
        bindings[id]=binding
        local ok,value=binding.Read("get")
        if not ok then error(value) end
        local available,blocked=binding.Read("disabled")
        return value, not available or blocked
    end
    local function change(id,value)
        local function current()
            return owner==profile() and sharedOpen() and Options.window.id=="home" and parent:IsVisible()
        end
        if current() then bindings[id].CommitIf(current,"set",value) end
    end
    local deck=assert(ns.Libraries.Call("NewChoiceCards",parent,cards,read,change,true))
    return {frame=deck.frame,Refresh=function(width)
        owner=profile()
        return deck.Refresh(width)
    end}
end

local function providerPages(pages)
    if ns.client == "era" then
        pages[3].render=formPage("integrations",pages[3].title,{{bind={"integrations","era"}}})
        return
    end
    local lib = ns.Libraries

    local list = {}
    for i, row in ipairs(Options.INTEGRATIONS) do
        local key = row.key
        local function option() return Options.Tree().args.integrations.args["use_"..key] end
        local items={
            {create=function(parent)
                local status=assert(lib.Call("NewStatus",parent))
                return {frame=status.frame,Refresh=function(width)
                    return status.Render(width,"info",L["Status"],Options.StatusLine(key))
                end}
            end},
            {kind="check",title=L["Enable %s"]:format(row.name),scope=profile,
                get=function() return option().get() end,
                set=function(v) option().set(nil,v) end},
        }
        if key=="auctionator" then
            items[#items+1]={bind={"integrations","options_auctionator"}}
            for _,name in ipairs({"estimateLevelingCost","help_estimate","why_estimate"}) do
                items[#items+1]={bind={"integrations","options_auctionator",name}}
            end
        end
        list[i] = { id = key, title = row.name, description = integrationPurpose[key], help=integrationPurpose[key],
            render=formPage("integrations/"..key,row.name,items),
            status = function() return Options.StatusText(key) end }
    end
    local providers = lib.Call("IntegrationPages", L["Integrations"], list, {direct=true})
    if not providers or #providers~=#list then
        -- A different embedded copy may already own minor 17 at login.
        providers={}
        for _,row in ipairs(list) do
            providers[#providers+1]={id="integrations/"..row.id,title=row.title,help=row.help,
                group=L["Integrations"],render=row.render}
        end
    end
    table.remove(pages,3)
    for i, entry in ipairs(providers) do
        table.insert(pages,i+2,entry)
        ns.Presentation.pages[entry.id] = true
    end
end

local function sharedWindow(pages)
    if not ns.LTTProvider then return end
    local provider,why=ns.LTTProvider(17,"NewSettingsWindow","NewTabbedPage","NewCommandList","NewSoundPicker")
    if not provider then
        ns.Log.Failure("options","LibThatThat-1.0: "..tostring(why))
        return
    end
    pages[1].render=formPage("home",pages[1].title,{
        {bind={"home","noCategories"}},{bind={"home","noSurfaces"}},
        {bind={"home","h_cat"}},{bind={"home","categoryHelp"}},{create=homeCards},
        {bind={"home","h_show"}},{bind={"home","displayHelp"}},{bind={"home","tooltip"}},
        {bind={"home","recipeOrder"},reason=L["Turn on Tooltip line to change recipe order."]},
        {heading=L["Notifications"]},{description=L["Choose when to receive material reminders."]},
        {bind={"home","toast"}},{bind={"home","stockReminder"}},
        {heading=L["Bags, bank and merchant"]},
        {description=L["Choose where to tint item icons. Merchant includes the Buyback tab."]},
        {bind={"home","mask"}},
        {bind={"home","locations"},order={"bags","bank","merchant"},
            reason=L["Turn on Icon tint to change locations. Saved choices stay the same."]},
        {bind={"home","next"}},
    })
    pages[5].render=formPage("advanced",pages[5].title,{
        {heading=L["Recording"]},{bind={"advanced","debugHelp"}},{bind={"advanced","debug"}},
        {heading=L["Debug report"]},{description=L["Review the recorded events before sharing them."]},
        {bind={"advanced","report"}},{heading=L["Clear"]},
        {bind={"advanced","clearHelp"}},
        {bind={"advanced","clear"},reason=L["No log entries."]},
    })
    Options.collectionPage = collectionPage()
    pages[2].render = function(...)
        if not Options.collectionPage then Options.collectionPage = assert(collectionPage(),"collection unavailable") end
        return Options.collectionPage(...)
    end
    if Options.AppearancePage then pages[4] = Options.AppearancePage() end
    pages[#pages]=assert(provider.NewTabbedPage({id="about",title=L["About"],scope=profile,
        help=L["Check the addon version, library providers and available commands."],tabs={
            {id="summary",title=L["About"],render=aboutPage()},
            {id="cli",title=L["CLI"],render=cliPage()},
        }}))
    providerPages(pages)
    local window, reason = ns.Libraries.Call("NewSettingsWindow", ns.Libraries.Colored({
        formLayout={headings="rule",actions="flow",maxWidth=600},
        personalProfiles=true,
        native = true, app = APP, title = L["KeepThat"], addonTitle = L["Addon"], icon = "Interface\\AddOns\\KeepThat\\Media\\icon.tga",
        pages = pages,
        scope = function()
            if testing() then return ns.Presentation.Scope() end
            local d = db()
            local name = d:GetCurrentProfile()
            local shown = ns.Libraries.Call("ProfileDisplayName", name, d.keys and d.keys.char, d.sv and d.sv.profiles)
            return L["Profile: %s"]:format(shown or (name:gsub("|", "||")))
        end,
        recovery = {
            message=function(_,title) return L["Could not load %s. Try again or select another page."]:format(title) end,
            retry=L["Retry"],
            report=function(id,phase,reason)
                Options.fallbackReason = id.." "..phase.." "..tostring(reason)
                ns.Log.Failure("options",Options.fallbackReason)
            end,
        },
    }))
    if type(window) == "table" and type(window.frame) == "table" and type(window.frame.IsShown) == "function"
        and type(window.Open) == "function" and type(window.Close) == "function" then return window end
    ns.Log.Failure("options",reason or "settings unavailable")
end

-- Registry factories read the current journal only when requested.
local built, builtWith
function Options.Tree()
    local PJ = ns.ProfessionJournal
    -- A refreshed journal can return a new route through the same function.
    local with = ns.Context.extra and PJ and PJ.On and PJ.On() and ns.Context.Get() or false
    if not built or with ~= builtWith then
        built, builtWith = Options.Build(), with
    end
    return built
end

ns.Start(function(addon)
    register()
    local pages = {
        { id = "home", title = L["Home"], group = L["Setup"], help = L["Choose materials to keep and where to show marks. KeepThat does not sell or move items."] },
        { id = "materials", title = L["Materials"], help = L["Choose a profession, then a material."] },
        { id = "integrations", title = L["Integrations"], group = L["Integrations"], help = L["Connect your other addons."] },
        { id = "appearance", title = L["Appearance"], group = L["Display"], help = L["Make recommendations easy to read"] },
        { id = "advanced", title = L["Advanced"], group = L["Addon"], help = L["Record and copy a report to diagnose problems."] },
        { id = "about", title = L["About"] },
    }
    local launchers = {unpack(pages)}
    profilesPage = ns.Libraries and ns.Libraries.Call("NewProfilesPage", Options.ProfileActions)
    if profilesPage then
        table.insert(pages, #pages, profilesPage)
        table.insert(launchers, #launchers, {id="profiles", title=L["Profiles"]})
    end
    local function updateMaterials()
        if sharedOpen() and Options.window.id == "materials" then Options.NotifyChange() end
    end
    if ns.Context.OnChange then ns.Context.OnChange(updateMaterials) end
    if ns.Listen then
        ns.Listen(addon,"CVAR_UPDATE",function(_,key)
            if sharedOpen() and Options.window.id=="appearance" and type(key)=="string"
                and key:lower():find("^sound_enable") then Options.NotifyChange() end
        end)
        ns.Listen(addon,"GET_ITEM_INFO_RECEIVED",function(_,_,success)
            if success then updateMaterials() end
        end)
    end
    Options.window = sharedWindow(pages)
    -- A profile switch (or reset) changes every setting at once.
    local function refresh()
        profileOwner = {}
        if ns.Export and ns.Export.Close then ns.Export.Close() end
        ns.Log.CancelClear()
        if ns.Toast then ns.Toast.CancelMove() end
        ns.Presentation.Migrate(addon.db.profile)
        ns.Presentation.Refresh()
        local themes = ns.Libraries and ns.Libraries.Themes()
        if themes then themes.Refresh() end
    end
    for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        addon.db.RegisterCallback(Options, event, refresh)
    end
    function Options.RegisterLaunchers()
        if not Options.window then return end
        -- LTT validates a concrete page at registration. Choose the active provider on click.
        local providerPage=ns.client~="era" and "integrations/"..Options.INTEGRATIONS[1].key
        local categories={}
        for i,entry in ipairs(launchers) do
            local key=entry.id=="materials" and Options.LAUNCHER or APP.." "..entry.id
            local page=entry.id=="integrations" and providerPage or entry.id
            categories[i]={id=page,key=key,title=entry.title}
        end
        Options.launcher=ns.Libraries.Call("NewSettingsLauncher",Options.window,{
            app=APP,title=L["KeepThat"],action=L["Open KeepThat"],categories=categories,
            open=function(id)
                if id==providerPage then id="integrations" end
                local opened,reason=Options.Open(id)
                if opened and ns.Log then
                    ns.Log.Record("options","launcher closed the game's Options and opened "..id)
                end
                return opened,reason
            end,
        })
        return Options.launcher
    end
    Options.RegisterLaunchers()
end)
