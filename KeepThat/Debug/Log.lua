-- Debug log. Log.Record(area, message) keeps the last lines in saved variables while debugging is on,
-- and always keeps failures (Log.Failure) so the report can name a disabled integration.
-- Report is local. Only SupportReport can enter the copy window.
local _, ns = ...

local Log = { MAX = 300, failures = {} }
ns.Log = Log

local function store()
    local db = ns.addon and ns.addon.db
    return db and db.global and db.global.log
end

local function recording()
    local db = ns.addon and ns.addon.db
    return db and db.profile and db.profile.debug or false
end

local function failure(area, message)
    Log.failures[#Log.failures + 1] = { area = tostring(area), message = tostring(message) }
end

local writer, constructor
function Log.Writer()
    local lib = ns.LTTProvider and ns.LTTProvider(12, "NewLogger")
    if not lib then return end
    if constructor ~= lib.NewLogger then
        local ok,logger = pcall(lib.NewLogger,{
            addon = "KeepThat", entries = store, limit = Log.MAX,
            debug = recording, recording = recording,
            -- FAILED belongs to the persisted evidence, not the session failure reason.
            onError = function(area, text) failure(area, (text:gsub("^FAILED: ", ""))) end,
            setDebug = function(on) ns.addon.db.profile.debug = on end,
            onChange = function(action) if action == "clear" then Log.failures = {} end end,
        })
        if not ok or type(logger)~="table" then return end
        writer,constructor=logger,lib.NewLogger
    end
    return writer
end

function Log.Enabled()
    local log = Log.Writer()
    if log then return log.IsEnabled("DEBUG") end
    return recording()
end

function Log.Record(area, message)
    local log = Log.Writer()
    if log then return log.Debug(area, message) end
    local lines = store()
    if not lines or not Log.Enabled() then return end
    lines[#lines + 1] = ("[%s] %s"):format(tostring(area), tostring(message))
    while #lines > Log.MAX do table.remove(lines, 1) end
end

-- A failure that turned something off for the session (an integration, a hook). Kept in memory for the
-- report even when debugging is off.
function Log.Failure(area, message)
    local log = Log.Writer()
    if log then
        local text = tostring(message):gsub("%c", " ")
        return log.Error(area, "FAILED: " .. text)
    end
    failure(area, message)
    Log.Record(area, "FAILED: " .. tostring(message))
end

-- Every saved setting as sorted "path = value" lines (tables are walked).
local function flatten(t, prefix, out)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
        if type(a) == type(b) then return a < b end
        return type(a) < type(b)
    end)
    for _, k in ipairs(keys) do
        local v, path = t[k], prefix .. tostring(k)
        if type(v) == "table" then flatten(v, path .. ".", out)
        else out[#out + 1] = ("  %s = %s"):format(path, tostring(v)) end
    end
end

local function describe(status)
    if type(status) ~= "table" then return tostring(status) end
    local parts = {}
    for _, k in ipairs({ "detected", "working", "reason" }) do
        if status[k] ~= nil then parts[#parts + 1] = k .. "=" .. tostring(status[k]) end
    end
    return table.concat(parts, ", ")
end

-- Local diagnostics for verification only: settings, integration state, failures, then the recorded lines.
function Log.Report()
    local out = { ("KeepThat %s, client %s"):format(tostring(ns.version), tostring(ns.client)) }
    if ns.Libraries then out[#out + 1] = ns.Libraries.Report() end
    out[#out + 1] = "\nSettings:"
    local db = ns.addon and ns.addon.db
    local settings = db and db.profile or ns.defaults.profile
    flatten(settings, "", out)
    if settings.materialView == nil then out[#out+1] = "  materialView = tree (default)" end
    if settings.toastIconOpacity == nil then
        out[#out+1] = "  toastIconOpacity = " .. tostring(settings.toastTextOpacity or settings.toastOpacity or 1)
    end

    out[#out + 1] = ""
    out[#out + 1] = "Presentation:"
    if ns.Presentation then
        out[#out + 1] = "  contract = " .. ns.Presentation.version
        out[#out + 1] = "  scope = " .. ns.Presentation.Scope()
    end
    if ns.Toast then
        out[#out + 1] = "  notices = " .. (ns.Toast.notices and "shared" or "own")
        for _, key in ipairs({ "background-opacity", "text-opacity", "icon-opacity", "scale", "locked" }) do
            out[#out + 1] = ("  %s = %s"):format(key, tostring(ns.Presentation.Value("appearance.toast." .. key)))
        end
        out[#out + 1] = "  samples = " .. tostring(#ns.Toast.samples)
    end
    -- Sound packs from LibSharedMedia-3.0 for the toast sound picker (Core/Adapter_Sound.lua).
    local okP, packs = pcall(function() return ns.Adapter and ns.Adapter.SoundPacks and ns.Adapter.SoundPacks() end)
    local nPacks = 0
    if okP and type(packs) == "table" then for _ in pairs(packs) do nPacks = nPacks + 1 end end
    out[#out + 1] = "  sound packs = " .. ((okP and type(packs) == "table") and tostring(nPacks) or "none")
    -- Test settings (Core/TestSettings.lua): the run id is CheckThat's, never a character or profile name.
    out[#out + 1] = "Test settings:"
    local TS = ns.TestSettings
    local okT, state, runId = pcall(function() if TS and TS.State then return TS.State() end end)
    out[#out + 1] = "  state = " .. (okT and state or "unknown")
    out[#out + 1] = "  run = " .. ((okT and state == "on") and (runId and tostring(runId) or "by hand") or "(none)")
    out[#out + 1] = "Stock:"
    local R = ns.StockRecorder
    local okS, st = pcall(function() return R and R.State and R.State() end)
    if not okS or type(st) ~= "table" then
        out[#out + 1] = "  stock: unknown"
    else
        local names = {}
        for _, m in ipairs(st.missing or {}) do
            local what = m.bank and m.mail and "bank and mailbox" or m.bank and "bank" or "mailbox"
            names[#names + 1] = ("%s (%s)"):format(tostring(m.name), what)
        end
        local un = st.unavailable or {}
        local unList = {}
        if un.bank then unList[#unList + 1] = "bank" end
        if un.mail then unList[#unList + 1] = "mailbox" end
        out[#out + 1] = "  version = " .. tostring(st.version)
        out[#out + 1] = "  characters = " .. tostring(st.characters)
        out[#out + 1] = "  missing = " .. (#names > 0 and table.concat(names, ", ") or "(none)")
        out[#out + 1] = "  unavailable = " .. (#unList > 0 and table.concat(unList, ", ") or "(none)")
        out[#out + 1] = "  reminder = " .. (st.reminder and "on" or "off")
    end
    -- Recipe knowledge per profession (spec recipe-knowledge, "Knowledge sources in the debug report").
    out[#out + 1] = "Recipes:"
    local okR, rlines = pcall(function()
        local ctx = ns.Context and ns.Context.Get and ns.Context.Get()
        return ns.Recipes and ns.Recipes.ReportLines(ctx and ctx.skills or {})
    end)
    if okR and type(rlines) == "table" then
        for _, l in ipairs(rlines) do out[#out + 1] = l end
    else
        out[#out + 1] = "  recipes: unknown"
    end
    out[#out + 1] = "Integrations:"
    local status = ns.Integrations and ns.Integrations.Status
    if type(status) ~= "function" then
        out[#out + 1] = "  (state not available)"
    else
        local keys = {}
        if ns.Integrations.Keys then
            for _, k in ipairs(ns.Integrations.Keys()) do keys[#keys + 1] = k end
        else
            for k in pairs(ns.defaults.profile.integrations) do keys[#keys + 1] = k end
            table.sort(keys)
        end
        for _, k in ipairs(keys) do
            local ok, s = pcall(status, k)
            out[#out + 1] = ("  %s: %s"):format(k, ok and describe(s) or ("error: " .. tostring(s)))
        end
    end

    out[#out + 1] = ""
    out[#out + 1] = "Failures:"
    for _, f in ipairs(Log.failures) do out[#out + 1] = ("  [%s] %s"):format(f.area, f.message) end
    if #Log.failures == 0 then out[#out + 1] = "  (none)" end

    out[#out + 1] = ""
    out[#out + 1] = "Recorded lines:"
    local log = Log.Writer()
    local lines = log and log.Lines(Log.MAX) or store() or {}
    for _, line in ipairs(lines) do out[#out + 1] = "  " .. line end
    if #lines == 0 then out[#out + 1] = "  (none)" end
    return table.concat(out, "\n")
end

function Log.Clear()
    local log = Log.Writer()
    if log then
        local ok, reason = log.Clear()
        if ok then Log.failures = {} end -- the logger reports no change when no lines were recorded
        return ok, reason
    end
    local lines = store()
    if lines then for i = #lines, 1, -1 do lines[i] = nil end end
    Log.failures = {}
end

function Log.SetDebug(on)
    local log = Log.Writer()
    if log then return log.HandleCommand(on and "debug on" or "debug off") end
    ns.addon.db.profile.debug = on
    return true
end

local pending
function Log.CancelClear()
    if pending then
        pending()
        local dialog = ns.Adapter.clearDialog
        if dialog then dialog.Close() end
    end
end

function Log.ConfirmClear(refresh)
    if pending then return true end
    local function ask(accept, cancel)
        local profile = ns.addon.db.profile
        local function dismiss()
            if pending == dismiss then pending = nil; cancel() end
        end
        pending = dismiss
        local opened = ns.Adapter.ConfirmClearLog(function()
            if pending ~= dismiss or profile ~= ns.addon.db.profile then return dismiss() end
            pending = nil
            if not accept() then return end
            Log.failures = {}
            if refresh then refresh() end
            ns.addon:Print(ns.L["Recording cleared."])
        end, dismiss)
        if not opened then
            dismiss()
            ns.addon:Print(ns.L["The recording was kept. Close other questions and try again."])
        end
        return opened
    end
    local log = Log.Writer()
    if log then return log.HandleCommand("log clear", { confirmClear = ask }) end
    return ask(function() Log.Clear(); return true end, function() end)
end

-- Only reviewed fields cross the copy boundary. Never parse free text for identities.
function Log.SupportReport()
    local db = ns.addon.db
    local p = db.profile
    local function flag(v) return v == true and "on" or v == false and "off" or "unknown" end
    local function number(v) return type(v) == "number" and v >= 0 and v % 1 == 0 and tostring(v) or "unknown" end
    local client = (ns.client == "era" or ns.client == "forever") and ns.client or "unknown"
    local version = tostring(ns.version):match("^%d+%.%d+%.%d+$") or "unknown"
    local _, build
    if ns.Adapter and ns.Adapter.Call then _, build = ns.Adapter.Call("GetBuildInfo") end
    local test = ns.TestSettings and ns.TestSettings.State()
    local out = {
        ("KeepThat %s, client %s, build %s"):format(version, client, number(tonumber(build))),
        "Scope: " .. (ns.Presentation and ns.Presentation.Scope() or "unknown"),
        "Test settings: " .. (test == "on" and "on" or test == "off" and "off" or "unknown"),
        "Recording: " .. flag(p.debug),
        "Endgame: " .. flag(p.endgame) .. ", Leveling: " .. flag(p.leveling),
        "Toast: " .. flag(p.toast) .. ", Tooltip: " .. flag(p.tooltip) .. ", Tint: " .. flag(p.mask),
        "Estimate leveling cost: " .. flag(p.estimateLevelingCost),
    }
    local placed, place = pcall(function() return ns.Toast.Place() end)
    table.insert(out, 7, "Toast place: " .. (placed and place or "unknown"))
    local ok, st = pcall(function() return ns.StockRecorder.State() end)
    if not ok or type(st) ~= "table" then st = {} end
    out[#out+1] = "Stock: characters=" .. number(st.characters) .. ", freshness=unknown"
    for _, key in ipairs({"bank", "mail"}) do
        local count
        if type(st.missing) == "table" then
            count = 0
            for _, row in ipairs(st.missing) do if row[key] then count = count + 1 end end
        end
        local unavailable = st.unavailable and st.unavailable[key]
        out[#out+1] = (key == "bank" and "Bank" or "Mailbox") .. ": missing=" .. number(count)
            .. ", unavailable=" .. flag(unavailable)
    end
    local reasons = { ["not detected"]=true, ["not on Classic Era"]=true, off=true, ["not started"]=true }
    out[#out+1] = "Integrations:"
    local keys = {"blizzard","merchant","checkthat","baganator","bagnon","ellesmereui","auctionator","professionjournal"}
    for _, key in ipairs(keys) do
        local success, s = pcall(function() return ns.Integrations.Status(key) end)
        local state = "unknown"
        if success and type(s) == "table" then
            state = s.working and "working" or reasons[s.reason] and s.reason or "failed"
        end
        out[#out+1] = key .. ": " .. state
    end
    local last = Log.failures[#Log.failures]
    local area = "none"
    if last then
        area = "other"
        for _, key in ipairs({"options","core","toast","tooltip","stock","start","profile","recipes","auctionator-estimate","testsettings"}) do
            if key == last.area then area = key end
        end
        for _, key in ipairs(keys) do if key == last.area then area = key end end
        if area == "options" and ns.Presentation then
            local page, phase = last.message:match("^(%a+) (%a+) ")
            local phases = { open=true, select=true, resize=true, refresh=true, retry=true }
            if ns.Presentation.pages[page] and phases[phase] then area = area .. " " .. page .. " " .. phase end
        end
    end
    out[#out+1] = "Last failure: " .. area
    out[#out+1] = "Local history excluded: " .. number(store() and #store())
    if ns.Libraries then out[#out+1] = ns.Libraries.Report() end
    return table.concat(out, "\n")
end
