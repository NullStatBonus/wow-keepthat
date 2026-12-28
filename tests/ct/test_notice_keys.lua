-- The notice look through /kt set, the profile page and the old controls.
local ct = ...

local function scope(ctx, name) return (ctx.ns.addon.db.global.notices.scopes or {})[name or "Default"] end

local function save(profile, more)
    local profiles = more or {}
    profiles.Default = profile
    return { savedVariables = { KeepThatDB = { profiles = profiles } } }
end

local OLD = { theme = "frostguard", toastScale = 1.5, toastBackgroundOpacity = 0.3, toastTextOpacity = 0.6,
    toastIconOpacity = 0.4, colors = { background = { r = 0.1, g = 0.2, b = 0.3 } } }

-- The player turns on "Show in its own group", which brings back the old place and look.
local function apart(ctx)
    local settings = LibStub("LibThatThat-1.0").NoticeSettings("apart", { saved = {} })
    ctx.eq(settings.SetAddon("KeepThat", { detached = true }), true)
    settings.Release()
end

local function look(ctx)
    local l = ctx.ns.Toast.notices.Look()
    return { l.scale, l.opacity, l.textOpacity, l.iconOpacity, l.color[1], l.color[2], l.color[3] }
end

ct.test("the toast keys read and change the look on the screen", save(OLD), function(ctx)
    local run = function(line) return ctx.ns.Slash.Run(line, ctx.ns.Slash.deps)[1] end
    ctx.eq(run("get appearance.toast.scale"), "appearance.toast.scale = 100", "the shared look")
    apart(ctx)
    ctx.eq(run("get appearance.toast.scale"), "appearance.toast.scale = 150")
    ctx.eq(run("get appearance.toast.background-opacity"), "appearance.toast.background-opacity = 30")
    ctx.eq(run("set appearance.toast.text-opacity 80"), "appearance.toast.text-opacity = 80")
    ctx.eq(ctx.ns.Toast.notices.Look().textOpacity, 0.8)
    ctx.eq(run("get appearance.toast.icon-opacity"), "appearance.toast.icon-opacity = 40", "text does not change icons")
    ctx.eq(ctx.ns.addon.db.profile.toastTextOpacity, 0.6, "the old value stays saved")
    ctx.reload()
    run = function(line) return ctx.ns.Slash.Run(line, ctx.ns.Slash.deps)[1] end
    ctx.eq(run("get appearance.toast.text-opacity"), "appearance.toast.text-opacity = 80")
end)

ct.test("the size key takes 25 to 250 percent", function(ctx)
    for _, size in ipairs({ 25, 250 }) do
        ctx.eq(ctx.ns.Slash.Run("set appearance.toast.scale " .. size, ctx.ns.Slash.deps)[1], "appearance.toast.scale = " .. size)
        ctx.eq(ctx.ns.Toast.notices.Look().scale, size / 100)
    end
end)

ct.test("the lock key locks KeepThat's own group", save({ toastLocked = true }), function(ctx)
    local run = function(line) return ctx.ns.Slash.Run(line, ctx.ns.Slash.deps)[1] end
    ctx.eq(run("get appearance.toast.locked"), "appearance.toast.locked = on")
    ctx.eq(run("set appearance.toast.locked off"), "appearance.toast.locked = off")
    ctx.eq(ctx.ns.Toast.notices.Look().locked, false)
    ctx.reload()
    ctx.eq(ctx.ns.Toast.notices.Look().locked, false)
end)

ct.test("a key that changes all addons says so in a second line", function(ctx)
    local set = "set appearance.toast.scale 120"
    ctx.same(ctx.ns.Slash.Run(set, ctx.ns.Slash.deps),
        { "appearance.toast.scale = 120", "All compatible addons use this value for their notices." })
    ctx.same(ctx.ns.Slash.Run("get appearance.toast.scale", ctx.ns.Slash.deps), { "appearance.toast.scale = 120" })
    ctx.eq(#ctx.ns.Slash.Run("set appearance.toast.locked off", ctx.ns.Slash.deps), 1, "the lock is KeepThat's own")
    LibStub("LibThatThat-1.0").NoticeSettings("test", { saved = {} }).SetAddon("KeepThat", { detached = true })
    ctx.same(ctx.ns.Slash.Run("set appearance.toast.scale 90", ctx.ns.Slash.deps), { "appearance.toast.scale = 90" })
    ctx.eq(ctx.ns.Toast.notices.Look(true).scale, 1.2)
end)

ct.test("copy, reset and delete take the toast look with the profile",
    save(OLD, { Craft = { toastScale = 0.75 }, New = {}, Gone = { toastScale = 2 } }), function(ctx)
    local db = ctx.ns.addon.db
    db:SetProfile("Gone")
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1, "the shared look")
    apart(ctx)
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 2)
    db:SetProfile("Default")
    db:DeleteProfile("Gone")
    ctx.eq(scope(ctx, "Gone"), nil, "a deleted profile leaves nothing")
    db:CopyProfile("Craft") -- never used since the update
    apart(ctx)
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 0.75)
    ctx.ns.Toast.notices.SetLook({ scale = 1.7 })
    db:SetProfile("New")
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1)
    db:CopyProfile("Default") -- the look chosen on Notices, not the old saved one
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1.7)
    ctx.reload()
    db = ctx.ns.addon.db
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1.7)
    db:ResetProfile()
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1)
    ctx.eq(scope(ctx, "New").detached, nil, "back in the shared stack")
    ctx.reload()
    ctx.eq(ctx.ns.Toast.notices.Look().scale, 1, "a reset stays")
end)

ct.test("without the Notices tab the old controls change KeepThat's own toast", save(OLD), function(ctx)
    ctx.ns.Toast.notices.Release()
    ctx.ns.Toast.notices = nil
    ctx.ns.Options.Open("appearance")
    local w = ctx.ns.Options.window
    ctx.click(w.tabs.buttons[2])
    ctx.ok(not w.status, tostring(ctx.ns.Options.fallbackReason))
    ctx.eq(w.form.rows[3].inputs.value:GetText(), "150")
    ctx.eq(ctx.ns.Slash.Run("set appearance.toast.scale 120", ctx.ns.Slash.deps)[1], "appearance.toast.scale = 120")
    ctx.eq(ctx.ns.addon.db.profile.toastScale, 1.2)
end)
