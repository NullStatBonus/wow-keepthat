-- covers: Shared Materials views
local ct = ...

local function deckFor(window)
    return {buttons={window.form.rows[5].frame:GetChildren()}}
end

ct.test("Home cards apply one independent edit and survive reload", function(ctx)
    local function check(endgame, leveling)
        local ns = ctx.ns
        local p, options = ns.addon.db.profile, ns.Options
        ctx.eq(p.endgame, endgame)
        ctx.eq(p.leveling, leveling)
        ctx.eq(options.Tree().args.home.args.noCategories.hidden(), endgame or leveling)
        ctx.eq(ns.Context.Get().settings.endgame, endgame)
        ctx.eq(ns.Context.Get().settings.leveling, leveling)
        local w = options.window
        local deck = deckFor(w)
        ctx.eq(deck.buttons[1].title:GetText():sub(1, 3), endgame and "[x]" or "[ ]")
        ctx.eq(deck.buttons[2].title:GetText():sub(1, 3), leveling and "[x]" or "[ ]")
        return deck
    end
    ctx.ns.Adapter.ItemName(12360) -- Load CheckThat’s item recording before measuring the slash handler.
    ctx.slash("/kt")
    local deck = check(true, false)
    for _, step in ipairs({ {2,true,true}, {1,false,true}, {2,false,false}, {1,true,false} }) do
        local options = ctx.ns.Options
        local key = step[1] == 1 and "endgame" or "leveling"
        local control = options.Tree().args.home.args[key]
        local set, calls = control.set, 0
        control.set = function(...) calls = calls + 1; return set(...) end
        deck.buttons[step[1]]:Click()
        ctx.eq(calls, 1)
        ctx.advance(0.05)
        check(step[2], step[3])
        assert(options.window.Refresh())
        check(step[2], step[3])
        options.Close()
        ctx.reload()
        ctx.ns.Options.Open()
        deck = check(step[2], step[3])
    end
end)

ct.test("Home has no guide or merchant controls and keep decisions need no opt-in", function(ctx)
    local ns = ctx.ns
    local home = ns.Options.Home(1).args
    ctx.eq(home.guide, nil)
    ctx.eq(home.merchantCompanion, nil)
    ctx.eq(ns.MerchantCompanion, nil)
    ns.Adapter.ItemName = function() return "Arcanite Bar" end
    ctx.eq(KeepThat_ShouldKeep(12360), true)
    ns.Options.Open()
    local w = ns.Options.window
    ctx.ok(w.close, "native close button")
    w.close:Click()
    ctx.eq(ns.Options.IsOpen(), false)
end)

ct.test("Home leaves a disabled card untouched and the other card usable",function(ctx)
    local ns=ctx.ns
    local args=ns.Options.Tree().args.home.args
    local calls=0
    args.endgame.disabled=function() return true end
    args.endgame.set=function() calls=calls+1 end
    ns.Options.Open("home")
    local w=ns.Options.window
    local deck=deckFor(w)
    deck.buttons[1]:Click()
    ctx.eq(calls,0)
    deck.buttons[2]:Click()
    ctx.eq(ns.addon.db.profile.leveling,true)
    ctx.eq(calls,0)
end)
