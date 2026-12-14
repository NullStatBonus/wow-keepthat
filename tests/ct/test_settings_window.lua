-- covers: Options/Options.lua, Core/Libraries.lua
local ct = ...

local function widget(window, key)
    for _, control in ipairs(window.pane.children[1].children) do
        local path = control:GetUserData("path")
        if path and path[#path] == key then return control end
    end
    error("missing control " .. key)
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
        local deck = w.pane.cards[widget(w, "endgame")]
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
        check(step[2], step[3])
        assert(options.window.Refresh())
        check(step[2], step[3])
        options.Close()
        ctx.reload()
        ctx.ns.Options.Open()
        deck = check(step[2], step[3])
    end
end)

ct.test("shared pages, scope confirmation and preserved fields", function(ctx)
    local ns, dialog = ctx.ns, LibStub("AceConfigDialog-3.0")
    local db, options = ns.addon.db, ns.Options
    local p = db.profile
    p.tooltip, p.maskOpacity, p.future = false, 0, { unknown = 7 }
    local w = options.window
    for _, id in ipairs({"home", "materials", "integrations", "appearance", "about", "advanced", "profiles"}) do
        options.Open(id)
        ctx.eq(w.id, id)
        ctx.ok(w.frame:IsShown() and not dialog.OpenFrames.KeepThat)
        if id == "integrations" then
            ctx.eq(not not widget(w, "use_baganator").disabled, ct.client == "era")
        end
    end
    local function switch(on, button)
        widget(w, "choose"):Fire("OnValueChanged", on and db.keys.char or "Default")
        ctx.ok(dialog.popup:IsShown(), "scope needs confirmation")
        dialog.popup[button]:Click()
    end
    switch(true, "cancel")
    ctx.eq(db:GetCurrentProfile(), "Default")
    switch(true, "accept")
    ctx.eq(db:GetCurrentProfile(), db.keys.char)
    db.profile.maskOpacity = 0.7
    switch(false, "accept")
    ctx.eq(db:GetCurrentProfile(), "Default")
    options.Close()
    ctx.reload()
    db = ctx.ns.addon.db
    ctx.eq(db.profile.tooltip, false)
    ctx.eq(db.profile.maskOpacity, 0)
    ctx.eq(db.profile.future.unknown, 7)
    ctx.eq(db.profile.toastOpacity, nil)
    ctx.ns.Options.SetCharacterProfile(true)
    ctx.eq(db.profile.maskOpacity, 0.7)
end)

ct.test("material links use one window and preserve search across a journal change", function(ctx)
    local ns, dialog = ctx.ns, LibStub("AceConfigDialog-3.0")
    local options = ns.Options
    options.MaterialsLauncher().args.open.func()
    local w = options.window
    ctx.eq(w.id, "materials")
    local original = options.Tree().args.materials
    original.args.browse.args.search.set(nil, "Arcanite Bar")
    local tree = w.pane.children[1]
    ctx.eq(tree.type, "TreeGroup")
    tree:SelectByValue("blacksmithing\001i12360")
    local status = dialog:GetStatusTable("KeepThat", {"materials"})
    ctx.eq(status.groups.selected, "blacksmithing\001i12360")
    ns.ProfessionJournal = { On = function() return true end, PROFESSIONS = { "alchemy" },
        Items = function() return { 999999 } end }
    ns.Context.extra = function() end
    ns.Context.Invalidate()
    options.NotifyChange()
    ctx.advance(0.1)
    ctx.eq(status.groups.selected, "blacksmithing\001i12360", "journal refresh keeps the item")
    local updated = options.Tree().args.materials
    ctx.ok(updated ~= original and updated.args.alchemy.args.i999999)
    ctx.eq(updated.args.browse.args.search.get(), "Arcanite Bar")
    local item = updated.args.blacksmithing.args.i12360
    item.args.keep_endgame.set(nil, false)
    ctx.eq(item.args.keep_endgame.get(), false)
    options.OpenSearch("Arcanite Bar", options.Find("Arcanite Bar"))
    ctx.ok(options.IsOpen() and not w.frame:IsShown())
    options.OpenMaterial({ profession = "blacksmithing", itemID = 12360 })
    ctx.eq(dialog.Status.KeepThat.status.groups.selected, "materials\001blacksmithing\001i12360")
    options.Open("home")
    ctx.ok(w.frame:IsShown() and not dialog.OpenFrames.KeepThat)
    options.Close()
    ctx.eq(options.IsOpen(), false)
end)

ct.test("compact navigation, Escape and a failed render use one opener", function(ctx)
    local options, dialog = ctx.ns.Options, LibStub("AceConfigDialog-3.0")
    local w = options.window
    w.frame:SetSize(480, 340)
    options.Open("home")
    ctx.ok(w.frame:IsShown())
    local alt = IsAltKeyDown
    IsAltKeyDown = function() return true end
    local key = w.frame:GetScript("OnKeyDown")
    key(w.frame, "DOWN")
    ctx.eq(w.id, "materials")
    key(w.frame, "UP")
    ctx.eq(w.id, "home")
    IsAltKeyDown = alt
    key(w.frame, "ESCAPE")
    ctx.eq(options.IsOpen(), false)
    local open, calls = dialog.Open, 0
    dialog.Open = function(self, app, container, ...)
        if container then error("render failed") end
        calls = calls + 1
        return open(self, app, container, ...)
    end
    options.Open("about")
    dialog.Open = open
    ctx.eq(calls, 1)
    ctx.ok(not w.frame:IsShown() and options.IsOpen())
    ctx.eq(dialog.Status.KeepThat.status.groups.selected, "about")
    options.Close()
    options.window = nil
    options.Open("advanced")
    ctx.eq(dialog.Status.KeepThat.status.groups.selected, "advanced")
    options.Close()
    options.NotifyChange()
    ctx.advance(0.1)
    ctx.eq(options.IsOpen(), false)
end)

ct.test("temporary settings cannot switch into a saved profile", function(ctx)
    local ns = ctx.ns
    ns.Options.Open()
    ctx.slash("/kt testsettings on")
    ctx.eq(ns.Options.IsOpen(), false)
    ns.Options.Open("profiles")
    ctx.eq(ns.Presentation.Scope(), "Test settings")
    ctx.eq(ns.Options.Tree().args.profiles.args.choose, nil)
    ns.Options.SetCharacterProfile(false)
    ctx.eq(ns.addon.db:GetCurrentProfile(), "KeepThat Test")
    ctx.slash("/kt testsettings off")
    ctx.eq(ns.Presentation.Scope(), "Shared settings")
    ctx.eq(ns.Options.IsOpen(), false)
end)

ct.test("zero preview background hides the fill and edges but preserves ink", function(ctx)
    local ns = ctx.ns
    local lib = LibStub("LibThatThat-1.0")
    local apply, layers, edgeAlpha, visible = lib.ApplySurface
    lib.ApplySurface = function(targets, ...)
        if targets.icon and targets.edge then
            layers = targets
            local edge = targets.edge
            targets.edge = function(alpha, shown)
                edgeAlpha, visible = alpha, shown
                return edge(alpha, shown)
            end
        end
        return apply(targets, ...)
    end
    local p = ns.addon.db.profile
    p.toastBackgroundOpacity, p.toastTextOpacity = 0, 0.6
    ctx.ok(ns.Toast.Demo(1))
    lib.ApplySurface = apply
    ctx.eq(layers.fill:IsShown(), false)
    ctx.eq(layers.accent:IsShown(), false)
    ctx.eq(edgeAlpha, 0)
    ctx.eq(visible, false)
    ctx.eq(layers.icon:GetAlpha(), 0.6)
end)

ct.test("Profiles uses AceDB without exposing test settings or changing other addons", function(ctx)
    local ns = ctx.ns
    local db, options = ns.addon.db, ns.Options
    local popup = LibStub("AceConfigDialog-3.0").popup
    options.Open("profiles")
    local w = options.window
    local group = options.Tree().args.profiles
    ctx.eq(options.Tree().args.advanced.args.charProfile, nil)
    ctx.eq(group.args.new.validate({}, "KeepThat Test"), "KeepThat Test is reserved for test settings.")
    ctx.eq(group.handler:ListProfiles({arg="common"})["KeepThat Test"], nil)
    ctx.eq(LibStub("AceDBOptions-3.0"):GetOptionsTable(db).args.reset.confirm, nil)
    db.profile.maskOpacity = 0.42
    widget(w, "new"):Fire("OnEnterPressed", "Crafting")
    ctx.eq(db:GetCurrentProfile(), "Crafting")
    ctx.eq(ns.Presentation.Scope(), "Named profile")
    local function selectProfile(id, name, button)
        widget(w, id):Fire("OnValueChanged", name)
        ctx.ok(popup:IsShown(), id)
        popup[button]:Click()
    end
    selectProfile("copyfrom", "Default", "cancel")
    ctx.eq(db.profile.maskOpacity, 0.15)
    selectProfile("copyfrom", "Default", "accept")
    ctx.eq(db.profile.maskOpacity, 0.42)
    widget(w, "reset"):Fire("OnClick")
    ctx.ok(popup:IsShown())
    popup.accept:Click()
    ctx.eq(db.profile.maskOpacity, 0.15)
    selectProfile("choose", "Default", "accept")
    ctx.eq(db.profile.maskOpacity, 0.42)
    selectProfile("delete", "Crafting", "accept")
    ctx.eq(db.profiles.Crafting, nil)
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

ct.test("Appearance samples and mover draw above settings without raising live loot", function(ctx)
    local ns = ctx.ns
    ns.Options.Open("appearance")
    local appearance = ns.Options.Tree().args.appearance.args
    local previews = appearance.previews.args
    local create, frames = CreateFrame, {}
    CreateFrame = function(...)
        local f = create(...)
        frames[#frames + 1] = f
        return f
    end
    previews.toast.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    frames = {}
    previews.tint.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    frames = {}
    appearance.position.args.move.func()
    ctx.eq(frames[1]:GetFrameStrata(), "FULLSCREEN_DIALOG")
    appearance.position.args.cancel.func()
    frames = {}
    ns.Toast.factory()
    ctx.eq(frames[1]:GetFrameStrata(), "HIGH")
    CreateFrame = create
end)
