-- /kt commands. Run(args, deps) is plain Lua: it returns the lines to print and calls deps for
-- anything that touches the game, so tests can drive it with fakes.
-- deps = { open(), setDebug(on), report(), show(title, text, kind), probe }
local _, ns = ...
local L = ns.L

local Slash = {}
ns.Slash = Slash

-- Why a sample toast does not show.
local REASONS = {
    busy = L["Wait for the current loot notices to finish."],
    muted = L["KeepThat or its loot notices are muted. Turn off Mute on Appearance > Notices to see them."],
}
Slash.REASONS = REASONS

-- The command list of the CLI tab and /kt help, in the order that all addons share: own commands first, then
-- the common ones. The second list is the topic help.
function Slash.Commands()
    return {
        { "/kt", L["Open the settings."] },
        { "/kt find <name>", L["Find a material and open its page or a list of matches."] },
        { "/kt settings <page>", L["Open a settings page."] },
        { "/kt status", L["Show the current state."] },
        { "/kt get <key>", L["Read one setting, or list them all."] },
        { "/kt set <key> <value>", L["Change a setting."] },
        { "/kt demo", L["Show sample notices, a tooltip and a tint."] },
        { "/kt preview <name>", L["Show one sample."] },
        { "/kt debug <on/off>", L["Start or stop recording."] },
        { "/kt log", L["Open the debug report."] },
        { "/kt log clear", L["Ask to clear the recording."] },
        { "/kt testsettings <on/off>", L["Use default settings for a test."] },
        { "/kt help", L["List the commands."] },
    }, {
        { "/kt help appearance", L["Visual settings, valid values and focused previews."] },
        { "/kt help domain", L["Finding materials and opening feature pages."] },
        { "/kt help diagnostics", L["Recording, copying and clearing diagnostic reports."] },
        { "/kt help stock", L["Counted banks and mailboxes, and the login reminder."] },
    }
end

-- /kt status stock: the scope, then each character whose bank or mailbox is not counted yet.
function Slash.StockStatus()
    local R = ns.StockRecorder
    local ok, name, realm, faction = pcall(function() if R and R.Identity then return R.Identity() end end)
    local okM, missing = pcall(function() return R and R.Missing and R.Missing() end)
    if not ok or not name or not realm or not faction or not okM or type(missing) ~= "table" then
        return { L["Stock is not known yet."] }
    end
    local counted, n = pcall(R.Counted)
    if not counted or type(n) ~= "number" then return { L["Stock is not known yet."] } end
    local out = {}
    if n == 1 then out[1] = L["Stock: 1 character on %s (%s)."]:format(realm, faction)
    else out[1] = L["Stock: %d characters on %s (%s)."]:format(n, realm, faction) end
    for _, m in ipairs(missing) do
        if m.bank and m.mail then out[#out + 1] = L["%s: bank and mailbox not counted."]:format(m.name)
        elseif m.bank then out[#out + 1] = L["%s: bank not counted."]:format(m.name)
        elseif m.mail then out[#out + 1] = L["%s: mailbox not counted."]:format(m.name) end
    end
    if #out == 1 and n == 0 then return out end
    if #out == 1 then
        local okS, st = pcall(function() return R.State and R.State() end)
        local un = okS and type(st) == "table" and st.unavailable
        if type(un) == "table" and (un.bank or un.mail) then
            out[2] = L["Every bank and mailbox this client can read is counted."]
        else
            out[2] = L["Every bank and mailbox is counted."]
        end
    end
    return out
end

function Slash.Run(args, deps)
    local cmd, rest = (args or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if cmd == "" then
        deps.open()
        return {}
    elseif cmd == "settings" then
        local page = rest:lower(); if page == "" then page = "home" end
        local pages = ns.Presentation and ns.Presentation.pages or { home = true, materials = true, integrations = true, appearance = true, profiles = true, advanced = true, about = true }
        if not pages[page] and page:match("^integrations/") then
            for _, provider in ipairs(ns.Options and ns.Options.INTEGRATIONS or {}) do
                if page == "integrations/" .. provider.key then page = "integrations"; break end
            end
        end
        if not pages[page] then return { L["Unknown page. Pages: home, materials, integrations, appearance, profiles, advanced, about."] } end
        deps.open(page); return {}
    elseif cmd == "get" or cmd == "set" then
        local key, value = rest:match("^(%S+)%s*(.-)$")
        key = key and key:lower()
        local P = ns.Presentation
        if not P then return { L["Settings are unavailable."] } end
        if cmd == "get" and not key then return P.List() end
        if not key or (cmd == "get" and value ~= "") then
            return { L["Usage: /kt get <key> or /kt set <key> <value>. Type /kt get to list the settings."] }
        end
        if cmd == "get" then
            if not P.keys[key] then return { P.Syntax(key) } end
            return { L["%s = %s"]:format(key, P.Value(key)) }
        end
        local _, reply, note = P.Set(key, value); return { reply, note }
    elseif cmd == "help" or cmd == "status" then
        local topic = rest:lower()
        if topic ~= "" and not (cmd == "status" and topic == "all") and topic ~= "appearance" and topic ~= "diagnostics" and topic ~= "domain" and topic ~= "stock" then
            return { L["Topics: appearance, diagnostics, domain, stock."] }
        end
        if cmd == "status" and topic == "stock" then return Slash.StockStatus() end
        if cmd == "status" then return ns.Presentation and ns.Presentation.Status(topic) or { L["Settings are unavailable."] } end
        if topic == "appearance" then return {
            L["Keys: toast, tooltip, appearance.toast.background-opacity (0-100), appearance.toast.text-opacity (0-100), appearance.toast.icon-opacity (0-100), appearance.toast.scale (25-250), appearance.toast.locked (on|off), stock.reminder (on|off). Position is on Appearance > Notices. In the shared stack, size and opacity change for all compatible addons."],
            L["Example: /kt set appearance.toast.text-opacity 80. Use /kt preview toast, tooltip, tint or copy; /kt demo shows all samples."] }
        elseif topic == "diagnostics" then return { L["Diagnostics: /kt debug on|off, /kt log, /kt log clear (confirmation required), /kt probe [hover|path <name>], /kt testsettings on|off."] }
        elseif topic == "stock" then return { L["Stock: /kt status stock lists banks and mailboxes not counted. /kt set stock.reminder on|off turns the login reminder on or off."] }
        elseif topic == "domain" then return { L["Materials: /kt find <name>; /kt settings materials; /kt settings integrations."] } end
        local out = {}
        for _, list in ipairs({ Slash.Commands() }) do
            for _, c in ipairs(list) do out[#out + 1] = c[1] .. "  " .. c[2] end
        end
        return out
    elseif cmd == "preview" then
        local kind = rest:lower()
        if kind ~= "toast" and kind ~= "tooltip" and kind ~= "tint" and kind ~= "copy" then
            return { L["Previews: /kt preview toast, /kt preview tooltip, /kt preview tint, /kt preview copy."] }
        end
        if deps.preview then
            local _, reason = deps.preview(kind)
            if REASONS[reason] then return { REASONS[reason] } end
        end
        return {}
    elseif cmd == "find" then
        if rest == "" then return { L["Usage: /kt find <name>"] } end
        local found = deps.find(rest)
        if #found == 0 then return { L["No materials match. Try another name."] } end
        local shown
        for _, r in ipairs(found) do if r.visible ~= false then shown = r; break end end
        -- Hidden by the Home checkboxes: say which one shows it instead of opening a hidden page.
        if not shown then
            local r = found[1]
            if r.flags and r.flags.leveling then
                return { L["%s is a leveling material. Turn on Leveling materials on Home to see it."]:format(r.name) }
            end
            return { L["%s is an endgame material. Turn on Endgame materials on Home to see it."]:format(r.name) }
        end
        -- One path opens its page; several open Materials filtered to the query.
        if #found == 1 then
            deps.openMaterial(shown)
        else
            deps.openSearch(rest, found)
        end
        return {}
    elseif cmd == "testsettings" then
        local arg = rest:lower()
        local TS = deps.testSettings
        if not TS then return { L["Test settings are unavailable."] } end
        if arg == "" then
            if TS.State() == "on" then return { L["Test settings are on. Type /kt testsettings off to get your own settings back."] } end
            return { L["Test settings are off."] }
        elseif arg == "on" then
            local r = TS.Enter(nil)
            if r == "already" then return { L["Test settings are already on."] } end
            if r == nil then return { L["Test settings could not be turned on. Type /kt log for the reason."] } end
            return { L["Test settings are on. Type /kt testsettings off to get your own settings back."] }
        elseif arg == "off" then
            local r = TS.Leave("hand")
            if r == "already" then return { L["Test settings are already off."] } end
            if r == nil then return { L["Your settings could not be given back. Type /kt log for the reason."] } end
            return { L["Your own settings are back."] }
        end
        return { L["Usage: /kt testsettings on|off."] }
    elseif cmd == "debug" then
        local arg = rest:lower()
        if arg == "on" or arg == "off" then
            local ok, reason = deps.setDebug(arg == "on")
            if not ok and reason then return { L["Could not change debug recording."] } end
            if arg == "on" then return { L["Debug recording is on. Type /kt log to see the report."] } end
            return { L["Debug recording is off."] }
        end
        return { L["Usage: /kt debug on|off."] }
    elseif cmd == "demo" and rest == "" then
        -- Always shows the visuals, whatever the settings: sample toasts and a sample tooltip.
        local _, _, _, reason = deps.demo()
        if REASONS[reason] then return { REASONS[reason] } end
        return { L["Showing sample notices, a tooltip and an isolated tint. Hold Shift over the tooltip for details."] }
    elseif cmd == "test" then
        -- One explicit in-game test at a time, like /cvn test <kind> in Closest Vendor.
        local kind = rest:lower()
        if kind == "toast" then
            local _, reason = deps.testToast()
            if REASONS[reason] then return { REASONS[reason] } end
            return { L["Showing one sample loot notice."] }
        elseif kind == "tooltip" then
            deps.testTooltip()
            return { L["Showing a random material tooltip with sample data. Hold Shift over it for the details."] }
        elseif kind == "copy" then
            deps.testCopy()
            return { L["Showing the copy-link box."] }
        end
        return { L["Tests: /kt test toast, /kt test tooltip, /kt test copy. /kt demo shows them all."] }
    elseif cmd == "log" then
        if rest:lower() == "clear" then
            if deps.clearLog then deps.clearLog() end
            return {}
        elseif rest ~= "" then return { L["Usage: /kt log or /kt log clear."] } end
        local function show() deps.show(L["KeepThat debug report"], deps.report(), "diagnostics") end
        local log = ns.Log and ns.Log.Writer and ns.Log.Writer()
        if log then log.HandleCommand("log", { show = show }) else show() end
        return {}
    elseif cmd == "probe" then
        local sub, arg = rest:match("^(%S*)%s*(.-)$")
        if sub:lower() == "hover" then
            deps.show(L["KeepThat probe"], deps.probe.Hover())
        elseif sub:lower() == "path" and arg ~= "" then
            deps.show(L["KeepThat probe"], deps.probe.Path(arg))
        else
            deps.show(L["KeepThat probe"], deps.probe.Run())
        end
        return {}
    end
    return { L["Unknown command. Type /kt help."] }
end

-- /kt demo: sample toasts, a sample tooltip and the tint sample. Logs what was shown, then "ended" once
-- when the tint sample hides (the last sample to end; the toasts and tooltip fade on their own).
-- Returns what it showed: the number of sample toasts on screen, whether the tooltip and the tint are, and
-- "busy" or "muted" when the sample toasts stayed away.
function Slash.Demo(deps)
    local toasts, reason = deps.testToastAll()
    toasts = tonumber(toasts) or 0
    local tooltip = deps.testTooltip() and true or false
    local tint = deps.showTint(function()
        if ns.Log and ns.Log.Record then ns.Log.Record("demo", "ended") end
    end) and true or false
    if ns.Log and ns.Log.Record then
        ns.Log.Record("demo", ("started: toasts=%d tooltip=%s tint=%s"):format(toasts, tostring(tooltip), tostring(tint)))
    end
    return toasts, tooltip, tint, reason
end

-- Whether the samples show, and why not.
local function sampleToasts(only)
    if not (ns.Toast and ns.Toast.Demo) then return false end
    local ok, shown, reason = pcall(ns.Toast.Demo, only)
    if not ok then return false end
    return shown, reason
end

function Slash.Register(addon)
    local deps
    deps = {
        find = function(query) return ns.Options.Find(query) end,
        openMaterial = function(result) return ns.Options.OpenMaterial(result) end,
        openSearch = function(query, found) return ns.Options.OpenSearch(query, found) end,
        probe = ns.Probe,
        show = function(...) return ns.Export.Show(...) end,
        open = function(page) return ns.Options.Open(page) end,
        testToast = function() return sampleToasts(1) end,
        testToastAll = function()
            local started, reason = sampleToasts()
            if not started then return 0, reason end
            local shown = 0
            for _, e in ipairs(ns.Toast.samples) do
                -- A shared notice draws on the next update.
                local ok, visible = true, e.key ~= nil
                if e.frame then ok, visible = pcall(e.frame.IsShown, e.frame) end
                if ok and visible then shown = shown + 1 end
            end
            return shown
        end,
        testTooltip = function() if ns.Tooltip.Preview then return ns.Tooltip.Preview() end end,
        showTint = function(onEnd) return ns.Adapter.ShowTintSample(addon.db.profile, onEnd) end,
        preview = function(kind)
            if kind == "toast" then return deps.testToast()
            elseif kind == "tooltip" then deps.testTooltip()
            elseif kind == "copy" then deps.testCopy()
            elseif kind == "tint" then ns.Adapter.ShowTintSample(addon.db.profile) end
        end,
        clearLog = function()
            ns.Log.ConfirmClear(ns.Options.NotifyChange)
        end,
        testCopy = function()
            ns.Adapter.ShowCopyBox(L["KeepThat - Wowhead link"], "https://www.wowhead.com/classic/item=12360")
        end,
        demo = function() return Slash.Demo(deps) end,
        report = ns.Log.SupportReport,
        setDebug = ns.Log.SetDebug,
        testSettings = ns.TestSettings,
    }
    Slash.deps = deps
    function addon:Print(text)
        local lib = ns.LTTProvider and ns.LTTProvider(12, "FormatChatLine")
        local ok,line
        if lib then ok,line = pcall(lib.FormatChatLine,L["KeepThat"],text) end
        -- Without the shared formatter the message must still show, above all the one that reports it missing.
        if not ok or type(line)~="string" then
            line = ("[%s] %s"):format(L["KeepThat"], (tostring(text):gsub("%c"," "):gsub("|","||")))
        end
        ns.Adapter.LocalMessage(line)
    end
    local function run(args)
        for _, line in ipairs(Slash.Run(args, deps)) do addon:Print(line) end
    end
    addon:RegisterChatCommand("kt", run)
    addon:RegisterChatCommand("keepthat", run)
end
