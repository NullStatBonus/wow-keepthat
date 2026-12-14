-- KeepThat's startup on both clients: the real TOC order, embeds.xml, the Ace3 libraries it ships, and login.
-- covers: Core/Addon.lua, Core/Slash.lua, Options/Options.lua, Integrations/Gate.lua
local ct = ...

local function plain(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- The fake client has no Blizzard Settings categories, so the Options starter fails at its first
-- AddToBlizOptions call. tests/test_smoke.lua runs that starter to its end.
local function unexpected(ctx)
    for _, f in ipairs(ctx.ns.Log.failures) do
        if not tostring(f.message):find("index local 'category'", 1, true) then return tostring(f.message) end
    end
end

ct.test("the addon loads and starts on a fresh account", function(ctx)
    ctx.eq(ctx.ns.client, ct.client, "client")
    ctx.eq(unexpected(ctx), nil, "nothing else failed at startup")
    for _, name in ipairs({ "Context", "Options", "Tooltip", "Toast", "Integrations", "StockRecorder" }) do
        ctx.eq(type(ctx.ns[name]), "table", "module " .. name)
    end
    ctx.eq(type(KeepThatDB), "table", "saved variables were created")
    local db = ctx.ns.addon.db
    ctx.eq(db:GetCurrentProfile(), "Default", "a fresh account uses the shared profile")
    for key, value in pairs(ctx.ns.defaults.profile) do
        if type(value) ~= "table" then ctx.eq(db.profile[key], value, "default " .. key) end
    end
end)

-- Neither client has LEARNED_SPELL_IN_TAB, the old name of LEARNED_SPELL_IN_SKILL_LINE.
ct.test("a skill change and a learned spell refresh the counts", function(ctx)
    local Context, seen = ctx.ns.Context, {}
    Context.SkillsChanged = function() seen.skills = true end
    Context.Invalidate = function() seen.learned = true end
    ctx.fire("SKILL_LINES_CHANGED")
    ctx.eq(seen.skills, true, "SKILL_LINES_CHANGED")
    ctx.fire("LEARNED_SPELL_IN_SKILL_LINE", 1, 1, false)
    ctx.eq(seen.learned, true, "LEARNED_SPELL_IN_SKILL_LINE")
end)

ct.test("the /kt commands run", function(ctx)
    ctx.ns.Adapter.ItemName(12360) -- Decode the fake client item fixture outside the slash command budget.
    for _, cmd in ipairs({ "demo", "test", "test toast", "test tooltip", "test copy", "help", "status" }) do
        ctx.slash("/kt " .. cmd)
    end
    ctx.eq(unexpected(ctx), nil, "no command logged a failure")
end)

ct.test("/kt opens the settings window", function(ctx)
    ctx.ns.Adapter.ItemName(12360) -- Decode the fake client item fixture outside the slash command budget.
    local dialog = LibStub("AceConfigDialog-3.0")
    ctx.eq(dialog.OpenFrames.KeepThat, nil, "closed at login")
    ctx.slash("/kt")
    ctx.ok(ctx.ns.Options.IsOpen(), "open after /kt")
    ctx.ok(ctx.ns.Options.window.frame:IsShown(), "the normal opener uses the shared window")
    ctx.eq(dialog.OpenFrames.KeepThat, nil, "no duplicate dialog")
end)

ct.test("AceConfig accepts the options table and refuses a broken one", function(ctx)
    local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("KeepThat")
    local tree = options("dialog", "KeepThatTest-1.0")
    ctx.eq(type(tree), "table", "the shipped table is valid")
    -- AceConfig checks a table once for each kind of UI, so the broken field is read by the next kind.
    tree.args.home.notAField = true
    ctx.raises(function() options("cmd", "KeepThatTest-1.0") end, "notAField", "an unknown field")
end)

ct.test("no optional addon is loaded, so only Blizzard's integrations start", function(ctx)
    local why = ct.client == "forever" and "not detected" or "not on Classic Era"
    for _, key in ipairs({ "baganator", "bagnon", "ellesmereui", "auctionator", "professionjournal" }) do
        local s = ctx.ns.Integrations.Status(key)
        ctx.eq(s.working, false, key)
        ctx.eq(s.reason, why, key .. " reason")
    end
    for _, key in ipairs({ "blizzard", "merchant" }) do
        ctx.eq(ctx.ns.Integrations.Status(key).working, true, key)
    end
end)

ct.test("the sample classification of /kt demo lasts until it expires", function(ctx)
    local Context = ctx.ns.Context
    local sample = { leveling = { { profession = "engineering", need = { low = 1, high = 1, from = 1, to = 2, sources = {} } } } }
    Context.SetDemo(12360, sample, 100, 15)
    ctx.eq(Context.Classify(12360, 110), sample, "the sample while it lasts")
    ctx.eq(Context.DemoActive(12360, 110), true, "active before it expires")
    ctx.eq(Context.DemoActive(12360, 116), false, "not active after it expires")
    ctx.ok(Context.Classify(12360, 116) ~= sample, "the real classification afterwards")
    ctx.eq(Context.demo, nil, "and the sample is gone")
end)

ct.test("a material page has its recipes, link and export control", function(ctx)
    local ns = ctx.ns
    local page = ns.Options.Materials(1).args.blacksmithing
    local arcanite = page.args.i12360
    ctx.eq(plain(arcanite.args.title.name()), "Arcanite Bar", "the page starts with the item's name")
    ctx.ok(arcanite.args.title.image, "and its icon")
    ctx.eq(arcanite.args.recipeLink1, nil, "no recipe buttons")
    ctx.ok(plain(arcanite.args.recipes.name):find("Arcanite Reaper", 1, true), "recipes listed as text")
    ctx.eq(ns.Options.MaterialText("endgame", "blacksmithing", 12360):find("Source", 1, true), nil, "no source line")
    local copied
    ns.Adapter.ShowCopyBox = function(_, url) copied = url end
    arcanite.args.link.func()
    ctx.eq(copied, "https://www.wowhead.com/classic/item=12360", "the item button opens the copy box")
    ctx.eq(page.args.exportEndgame.disabled(), true, "export disabled without Auctionator")
    ctx.eq(plain(page.args.exportHelp.name()), "Auctionator is needed.", "and says why")
end)

ct.test("a material only Profession Journal uses is on the Materials page with its count", function(ctx)
    local ns = ctx.ns
    ns.ProfessionJournal = { PROFESSIONS = { "alchemy" }, Items = function() return { 999999 } end }
    ns.Context.extra = function(_, id)
        return id == 999999 and { { name = "DFL Profession Journal", segments = { 1, 300, 7, 7, 0 } } } or nil
    end
    ns.Context.Invalidate()
    ctx.ok(ns.Options.Materials(1).args.alchemy.args.i999999, "in the Materials tree")
    ctx.ok(ns.Options.MaterialText("leveling", "alchemy", 999999):find("7 needed", 1, true), "its count includes Profession Journal")
end)
