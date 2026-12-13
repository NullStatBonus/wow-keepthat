-- covers: UI/Guide.lua
local ct = ...
ct.test("practice guide shortcuts, preview failure, replay and lost targets", function(ctx)
    local ns = ctx.ns
    local db = ns.addon.db
    local p = db.profile
    local action = ns.Options.Home(1).args.guide
    action.func()
    local g = ns.Guide
    ctx.ok(g.tour and g.tour.frame:IsVisible(), "guide starts")
    local marks, search, label, preview = unpack(g.window.children)
    local endgame, leveling = unpack(marks.children)
    ctx.eq(endgame:GetValue(), true)
    leveling:SetValue(true)
    leveling:Fire("OnValueChanged", true)
    ctx.ok(g.tour.buttons.back:IsShown(), "toggle advances")
    ctx.ok(endgame:GetValue() and leveling:GetValue(), "both can be selected")
    ctx.eq(p.leveling, false, "profile still unchanged")
    g.tour.buttons.back:Click()
    g.tour.buttons.next:Click()
    search:Fire("OnEnterPressed", "Arcanite Bar")
    ctx.ok(label.label:GetText():find("Arcanite Bar", 1, true))
    ctx.eq(g.tour.buttons.next:IsShown(), false, "requires a successful preview")
    local demo = ns.Toast.Demo
    ns.Toast.Demo = function() return false end
    preview:Fire("OnClick")
    ctx.eq(g.tour.Next(), false)
    ns.Toast.Demo = demo
    preview:Fire("OnClick")
    ctx.eq(#ns.Toast.samples, 1)
    ctx.ok(g.tour.buttons.next:IsShown(), "finish available")
    g.tour.buttons.next:Click()
    ctx.ok(db.global.guideComplete)
    ctx.eq(action.name(), "Replay guide")
    ctx.eq(db.profile, p)
    ctx.eq(p.leveling, false)
    action.func()
    ctx.eq(leveling:GetValue(), false, "fresh practice state")
    g.tour.buttons.skip:Click()
    ctx.eq(g.window.frame:IsShown(), false)
    action.func()
    marks.frame:Hide()
    ctx.eq(g.tour.frame:IsShown(), false, "hidden target dismisses")
end)

ct.test("a missing tutorial helper leaves Home usable", function(ctx)
    local ns = ctx.ns
    local lib = LibStub("LibThatThat-1.0")
    local helper = lib.NewTutorial
    lib.NewTutorial = nil
    ns.Options.Home(1).args.guide.func()
    lib.NewTutorial = helper
    ctx.eq(ns.Guide.window, nil)
    ctx.eq(ns.Options.Home(1).args.guide.name(), "Start guide")
end)
