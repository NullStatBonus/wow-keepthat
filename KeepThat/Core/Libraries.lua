-- LibStub can upgrade a shared library after login. Only the packaged bytes have a known source.
local _, ns = ...
local B = {}
ns.Libraries = B

local function get(major)
    if type(LibStub) ~= "table" then return end
    local ok, lib, minor = pcall(LibStub.GetLibrary, LibStub, major, true)
    if ok and type(lib) == "table" and type(minor) == "number" then return lib, minor end
end

function B.Has(...)
    local lib, minor = get("LibThatThat-1.0")
    if not lib or minor < 6 then return false end
    for i = 1, select("#", ...) do
        if type(lib[select(i, ...)]) ~= "function" then return false end
    end
    return true
end

function B.Call(method, ...)
    local lib, minor = get("LibThatThat-1.0")
    local minimum = (method == "NewSettingsWindow" or method == "NewPanel") and 5 or 4
    if lib and minor >= minimum and type(lib[method]) == "function" then
        local ok, value, extra = pcall(lib[method], ...)
        if ok then return value, extra end
    end
end

function B.Row(pin)
    local _, active = get(pin.major)
    local status = not active and "missing" or active < pin.minor and "older"
        or active > pin.minor and "newer" or "matching"
    return active, status
end

function B.Report()
    local lines = {}
    for i, pin in ipairs(ns.LibThatThatPins or {}) do
        local active, status = B.Row(pin)
        lines[i] = ("%s embedded=%d active=%s status=%s embeddedRevision=%s embeddedSHA256=%s activeSource=unknown"):format(
            pin.major, pin.minor, active or "unknown", status, pin.revision or "unknown", pin.sha256 or "unknown")
    end
    return table.concat(lines, "\n")
end
