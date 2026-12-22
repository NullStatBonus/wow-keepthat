-- The tooltip line (spec material-tooltip, design D5): one colored line on every marked item's tooltip,
-- and the details below it while Shift is held. All game calls go through ns.Adapter. Any error turns
-- the line off for the session and is recorded in the debug report; it never raises.
local _, ns = ...

local Tooltip = {}
ns.Tooltip = Tooltip

local NOTE = { r = 0.6, g = 0.6, b = 0.6 }       -- #999999: recipes, guides
local BODY = { r = 0.867, g = 0.867, b = 0.867 } -- #DDDDDD: purposes and counts
local WHITE = { r = 1, g = 1, b = 1 }

local disabled = false
local logged = {}

-- One debug line per key per session; a tooltip refills often and must not fill the log.
local function logOnce(key, message)
    if logged[key] or not (ns.Log and ns.Log.Record) then return end
    logged[key] = true
    ns.Log.Record("tooltip", message)
end

local function profile()
    return ns.addon and ns.addon.db and ns.addon.db.profile
end

local function color(kind)
    local colors = profile() and profile().colors or {}
    if kind == "both" then kind = "endgame" end
    if kind == "note" then return NOTE end
    if kind == "body" then return BODY end
    if kind == "line" then return BODY end
    return colors[kind] or WHITE
end

-- "hooked" while the item tooltips are hooked and working, "failed" after an error turned the line off,
-- "none" when this client gave no hook (the CheckThat hooks entry reads it).
function Tooltip.State()
    if disabled then return "failed" end
    return Tooltip.path and "hooked" or "none"
end

local function fail(err)
    disabled = true
    if ns.Log then ns.Log.Failure("tooltip", err) end
end

local function add(tooltip, text, kind)
    local c = color(kind)
    local ok, err = ns.Adapter.TooltipAddLine(tooltip, text, c.r, c.g, c.b)
    if not ok then error(err or "AddLine failed", 0) end
end

-- The realm-and-faction stock { total, rows }, or nil when the recorder does not know.
local function liveStock(itemID)
    local R = ns.StockRecorder
    if not (R and R.Total) then return nil end
    local total, complete, rows = R.Total(itemID)
    return { total = total, complete = complete, rows = rows }
end

-- The live recipe status and hint (spec material-tooltip, recipe-knowledge), from Core/Recipes.lua.
local function liveRecipes(skills)
    local R = ns.Recipes
    if not R then return nil end
    return {
        status = function(profession, spell) return R.Status(profession, spell, skills) end,
        hint = function(profession) return R.NeedsHint(profession, skills) end,
    }
end

-- The Auctionator cost of the leveling shortfall (live tooltips only; a preview carries sample counts).
local function liveCost(itemID, profession)
    local A = ns.Auctionator
    if not (A and A.ItemCost) then return nil end
    local ok, cost = pcall(A.ItemCost, itemID, profession)
    return ok and cost or nil
end

local function details(result, itemID, carried, stock, recipes)
    local A = ns.Adapter
    local ctx = ns.Context.Get() or {}
    local catalog = ctx.catalog or {}
    recipes = recipes or liveRecipes(ctx.skills) or {}
    return ns.Wording.Details(result, {
        catalog = catalog,
        routes = ctx.routes,
        itemID = itemID,
        itemName = function(id) return A.ItemName(id) or (catalog.itemNames or {})[id] or ("#" .. id) end,
        spellName = function(id) return A.SpellName(id) or (catalog.spellNames or {})[id] or ("#" .. id) end,
        carried = carried or A.ItemCount,
        colors = profile() and profile().colors or {},
        stock = stock and stock.rows,
        stockKnown = stock and stock.total ~= nil,
        stockTotal = stock and stock.total,
        complete = stock and stock.complete,
        recipeStatus = recipes.status,
        needsHint = recipes.hint,
        recipeOrder = profile() and profile().recipeOrder,
        cost = not carried and liveCost or nil,
    })
end

-- Both live tooltips and previews draw the same rows with the same semantic ink.
-- stock = { total, rows } for a preview; nil reads the recorder. recipes = { status, hint } for a preview;
-- nil reads this character's recipe knowledge.
local function lines(itemID, result, shift, carried, stock, recipes, emit)
    local colors = profile() and profile().colors or {}
    if shift then stock = stock or liveStock(itemID) end
    -- The first wrapped line beneath the item is the reason. Shift expands below it.
    local reason = ns.Wording.ColoredLine(result, colors, { hint = not shift })
    emit(reason, "line")
    if shift then
        for _, line in ipairs(details(result, itemID, carried, stock, recipes)) do emit(line.text, line.kind) end
    end
end

function Tooltip.Draw(tooltip, itemID, result, shift, carried, stock, recipes)
    lines(itemID,result,shift,carried,stock,recipes,function(text,kind) add(tooltip,text,kind) end)
end

local function section(itemID,shift)
    if disabled or not (profile().tooltip or (ns.Context.DemoActive and ns.Context.DemoActive(itemID))) then return end
    local result = ns.Context.Classify(itemID)
    if not ns.Wording.Line(result) then return end
    local rows = {}
    lines(itemID,result,shift,nil,nil,nil,function(text,kind)
        local c = color(kind)
        rows[#rows+1] = {label=("|cff%02x%02x%02x%s|r"):format(c.r*255,c.g*255,c.b*255,text)}
    end)
    logOnce("added"..itemID..Tooltip.path, ("line added %d via %s"):format(itemID,Tooltip.path))
    return {rows=rows}
end

local cleanup, attached = {}, {}
local watching, late
function Tooltip.Detach()
    for i=#cleanup,1,-1 do cleanup[i](); cleanup[i]=nil end
    attached = {}
end

-- Each tooltip is tried once. An unsupported one stays without the line.
local function attach(tips, tip)
    if attached[tip] then return end
    attached[tip] = true
    local detach, why = tips.AttachWithShift(tip,ns.Adapter.RefreshTooltip)
    if detach then cleanup[#cleanup+1] = detach end
    return detach, why
end

-- The shared library draws only on attached tooltips. Attach any other item tooltip the first time it shows
-- an item. Our hook runs before the library's unless another addon made the library hook first: then the
-- library has already passed this tooltip by, so fill it once more.
local function watchOthers(tips, lib)
    if watching then return end
    late = lib.tooltipPost
    watching = ns.Adapter.OnItemTooltip(function(tip, id)
        if disabled or not cleanup[1] or attached[tip] then return end
        local ok, detach = pcall(attach, tips, tip)
        if ok and detach and late and id then
            ns.Adapter.After(0, function() ns.Adapter.RedrawTooltip(tip, id) end)
        end
    end)
end

function Tooltip.Attach()
    if cleanup[1] or disabled then return end
    local lib = ns.LTTProvider and ns.LTTProvider(17,"NewTooltipSections")
    local tips = lib and lib.ItemTooltips
    if not (tips and tips.Register and tips.AttachWithShift) then return end
    local ok,err = pcall(function()
        watchOthers(tips, lib)
        cleanup[1] = assert(tips.Register("KeepThat","materials",10,function(id,shift)
            local success,value = pcall(section,id,shift)
            if success then return value end
            fail(value)
        end))
        for _,name in ipairs(ns.Adapter.ITEM_TOOLTIPS) do
            local tip = ns.Adapter.Resolve(name)
            if tip then assert(attach(tips, tip)) end
        end
        assert(cleanup[2],"no item tooltips")
    end)
    if not ok then Tooltip.Detach(); fail(err); return end
    Tooltip.path = ns.Adapter.Resolve("TooltipDataProcessor.AddTooltipPostCall") and "postcall" or "settitem"
    if ns.Log then ns.Log.Record("tooltip","hooked "..Tooltip.path) end
    return true
end

ns.Start(function()
    if not Tooltip.Attach() and not disabled then fail("shared item tooltips unavailable") end
end)

-- Choose real material metadata, but classify a private hypothetical character: both categories
-- enabled, no disabled items or integrations, and skills at the start of this item's route segments.
function Tooltip.Sample(random)
    local ctx = ns.Context.Get() or {}
    local catalog, routes = ctx.catalog or {}, ctx.routes or {}
    local candidates = {}
    for id in pairs(catalog.endgame or {}) do candidates[id] = true end
    for _, items in pairs(routes.materials or {}) do for id in pairs(items) do candidates[id] = true end end
    local ids = {}; for id in pairs(candidates) do ids[#ids + 1] = id end; table.sort(ids)
    if #ids == 0 then return nil end
    local id = ids[(random or math.random)(#ids)]
    local skills = {}
    for profession, items in pairs(routes.materials or {}) do
        local segments = items[id] or {}
        for i = 1, #segments, 6 do
            skills[profession] = math.min(skills[profession] or 300, segments[i + 1])
        end
    end
    local result = ns.Classify.Item(id, { catalog = catalog, routes = routes, skills = skills,
        settings = { endgame = true, leveling = true } })
    local name = (ns.Adapter.ItemName and ns.Adapter.ItemName(id)) or (catalog.itemNames or {})[id] or ns.L["Item %d"]:format(id)
    -- Sample recipe knowledge, no hint: even spell IDs learned and Yellow, odd ones not learned, so the
    -- "Recipe order" setting visibly changes the order (Codex review).
    local recipes = {
        status = function(_, spell)
            if spell % 2 == 0 then return { learned = true, difficulty = "yellow" } end
            return { learned = false }
        end,
        hint = function() return false end,
    }
    return { itemID = id, name = name, result = result, carried = 12, recipes = recipes, stock = {
        total = 55, complete = true, rows = { { name = "", self = true, count = 20 }, { name = "Bankmule", count = 30 }, { name = "Hunter", count = 5 } } } }
end

-- Private native item tooltip: sample counts never enter live Context or production hooks.
function Tooltip.Preview()
    if not ns.Adapter.ShowSampleTooltip then return false end
    local sample = Tooltip.Sample()
    if not sample then return false end
    return ns.Adapter.ShowSampleTooltip(sample.itemID, sample.name, function(tooltip, shift)
        Tooltip.Draw(tooltip, sample.itemID, sample.result, shift, function() return sample.carried end, sample.stock, sample.recipes)
    end)
end
