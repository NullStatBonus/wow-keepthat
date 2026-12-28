-- LibStub can upgrade a shared library after login. Only the packaged bytes have a known source.
local _, ns = ...
local B = {}
ns.Libraries = B

local function get(major)
    if type(LibStub) ~= "table" then return end
    local ok, lib, minor = pcall(LibStub.GetLibrary, LibStub, major, true)
    if ok and type(lib) == "table" and type(minor) == "number" then return lib, minor end
end

local native = {NewProfilesPage=true, NewSettingsWindow=true, NewSettingsRegistry=true, NewFormPage=true,
    NewSettingsLauncher=true, NewCollectionBrowser=true, NewCollectionPage=true, NewItemCue=true,
    NewCopyWindow=true}
local function minimum(method)
    return native[method] and 17 or 11
end

function B.Has(...)
    if ns.LTTProvider then return ns.LTTProvider(minimum(...),...) ~= nil end
    if native[(...)] then return false end
    local lib, minor = get("LibThatThat-1.0")
    if not lib or minor < 6 then return false end
    for i = 1, select("#", ...) do
        if type(lib[select(i, ...)]) ~= "function" then return false end
    end
    return true
end

function B.Call(method, ...)
    local lib, minor
    if ns.LTTProvider then lib,minor = ns.LTTProvider(minimum(method),method)
    elseif native[method] then return
    else lib,minor = get("LibThatThat-1.0") end
    if lib and minor >= 4 and type(lib[method])=="function" then
        local ok, value, extra = pcall(lib[method], ...)
        if ok then return value, extra end
        return nil, value
    end
end

-- The player's theme covers every KeepThat window. Black is KeepThat's own look, and the start look before 1.1.0.
function B.Themes()
    if B.themes == nil then
        B.themes = B.Has("NewThemes") and B.Call("NewThemes", {
            id="KeepThat", addon=ns.L["KeepThat"], saved=ns.addon.db.global,
            look=function() return ns.addon.db.profile.look end,
            get=function() return ns.addon.db.profile.theme end,
            set=function(id) ns.addon.db.profile.theme = id; return true end,
            themes={{id="black", title=ns.L["Black"], style={["surface.panel.fill"]={0,0,0}}}},
            strings={title=ns.L["Theme"], help=ns.L["Changes the colors of KeepThat windows."],
                classic=ns.L["Classic"], applying=ns.L["Applying theme"]},
        }) or false
    end
    return B.themes or nil
end

-- Add the window colors to the options of a LibThatThat window.
function B.Colored(options)
    local themes = B.Themes()
    if themes then options.style = themes.Style()
    else options.rgb, options.popupRgb = {0,0,0}, {0,0,0} end
    return options
end

-- An older active library refuses the shared glyphs, and then the window would not open.
function B.CloseStyle()
    return B.Has("NewGlyphButton") and "glyph" or nil
end

function B.Row(pin)
    local rows = B.Call("LibraryVersions",{pin})
    if rows then return rows[1].active, rows[1].status end
    local _, active = get(pin.major)
    local status = not active and "missing" or active < pin.minor and "older"
        or active > pin.minor and "newer" or "matching"
    return active, status
end

function B.Report()
    local report = B.Call("VersionReport",ns.LibThatThatPins)
    if report then
        -- Preserve the existing diagnostic keys and missing-value spelling.
        return (report:gsub(" source="," embeddedRevision="):gsub(" sha256="," embeddedSHA256=")
            :gsub(" active=%- "," active=unknown "))
    end
    local lines = {}
    for i, pin in ipairs(ns.LibThatThatPins or {}) do
        local active, status = B.Row(pin)
        lines[i] = ("%s embedded=%d active=%s status=%s embeddedRevision=%s embeddedSHA256=%s activeSource=unknown"):format(
            pin.major, pin.minor, active or "unknown", status, pin.revision or "unknown", pin.sha256 or "unknown")
    end
    return table.concat(lines, "\n")
end
