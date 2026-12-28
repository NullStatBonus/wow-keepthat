-- CheckThat.Commands (api 4): KeepThat declares its slash prefixes at login (issue #55). ct test has already
-- logged in once when a test starts, so these forget that first answer before they log in again.
local ct = ...

local function login(ctx)
    ctx.fire("PLAYER_LOGIN")
end

local function relogin(ctx)
    ctx.ns.CheckThat.commands = nil
    login(ctx)
end

local function spy()
    local calls, real = {}, CheckThat.Commands
    CheckThat.Commands = function(addon, list)
        calls[#calls + 1] = { addon = addon, list = list }
        return real(addon, list)
    end
    return calls
end

ct.test("the slash prefixes are declared to CheckThat at login", function(ctx)
    local calls = spy()
    relogin(ctx)
    ctx.eq(#calls, 1, "Commands called once")
    ctx.eq(calls[1].addon, "KeepThat", "under the addon's name")
    ctx.same(calls[1].list, { "/kt", "/keepthat" }, "both slash prefixes")
    ctx.eq(ctx.ns.CheckThat.commands, true, "CheckThat accepted them")
end)

ct.test("the prefixes are declared when CheckThat loads after KeepThat", { checkThat = "late" }, function(ctx)
    login(ctx)
    ctx.eq(ctx.ns.CheckThat.commands, true, "declared late")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "integration state")
end)

ct.test("a refused declaration is logged once and not retried", function(ctx)
    ctx.ns.addon.db.profile.debug = true
    local n = 0
    CheckThat.Commands = function() n = n + 1; return false end
    relogin(ctx)
    ctx.ns.CheckThat.RegisterCommands()
    ctx.eq(n, 1, "no retry after false")
    ctx.eq(ctx.ns.CheckThat.commands, false, "refused")
    local found = 0
    for _, line in ipairs(KeepThatDB.global.log) do
        if line:find("[checkthat] commands refused: /kt /keepthat", 1, true) then found = found + 1 end
    end
    ctx.eq(found, 1, "one refusal line")
    ctx.eq(ctx.entry("integration", "checkthat"), "working", "a refusal does not turn the integration off")
end)

ct.test("an error from Commands turns the integration off", function(ctx)
    CheckThat.Commands = function() error("boom") end
    relogin(ctx)
    ctx.eq(ctx.entry("integration", "checkthat"):find("^failed") ~= nil, true, "integration failed")
end)

ct.test("nothing is declared without CheckThat", { checkThat = "missing" }, function(ctx)
    login(ctx)
    ctx.eq(CheckThat, nil, "no CheckThat")
    ctx.eq(ctx.ns.CheckThat.RegisterCommands(), nil, "the call is a no-op")
    ctx.eq(ctx.ns.CheckThat.commands, nil, "nothing declared")
end)
