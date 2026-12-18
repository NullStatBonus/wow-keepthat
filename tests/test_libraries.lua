package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq
local major = "LibThatThat-1.0"

for _, client in ipairs({ "era", "forever" }) do
    for _, first in ipairs({ true, false }) do
        LibStub = nil
        local ns = H.locale({ version = "fixture", client = client, Start = function() end })
        H.load("Libs/LibStub/LibStub.lua", ns)
        if first then LibStub:NewLibrary(major, 12) end
        H.load("Libs/LibThatThat-1.0/LibThatThat-1.0.lua", ns)
        H.load("Libs/LibThatThat-1.0/Versions.lua", ns)
        for _, file in ipairs({ "Core/Defaults", "Core/Libraries", "Core/Presentation", "Options/Options", "Debug/Log" }) do
            H.load(file .. ".lua", ns)
        end
        ns.Options.NotifyChange = function() end
        local pins = ns.LibThatThatPins
        eq(#pins, 13, "shared helper plus twelve loaded Ace libraries")
        local about = ns.Options.About(6).args
        eq(about.library1.hidden(), false, "helper always visible")
        eq(about.library2.hidden(), true, "Ace details initially collapsed")
        about.libraries.set(nil, true)
        local function check(i, active, status)
            local pin, w = pins[i], about["library" .. i]
            local label = w.name()
            local report = ns.Log.Report()
            eq(w.hidden(), false, "row expanded")
            eq(label:find(pin.major, 1, true) ~= nil, true, "About major")
            eq(label:find("active " .. active .. " (" .. status .. ")", 1, true) ~= nil, true, "About live state")
            eq(label:find(pin.revision:sub(1, 12), 1, true) ~= nil, true, "known source")
            local line = ("%s embedded=%d active=%s status=%s embeddedRevision=%s embeddedSHA256=%s activeSource=unknown"):format(
                pin.major, pin.minor, active, status, pin.revision, pin.sha256)
            eq(report:find(line, 1, true) ~= nil, true, "diagnostic matches About without attributing active source")
        end
        check(1, first and 12 or 11, first and "newer" or "matching")
        eq(ns.Libraries.Has("NewCollectionPage", "NewCollectionBrowser"), not first, "inspect the active helpers")
        eq(ns.Libraries.Has("NewCollectionBrowser", "missing"), false, "every helper is required")
        for i = 2, #pins do
            check(i, "unknown", "missing")
            LibStub:NewLibrary(pins[i].major, pins[i].minor)
            check(i, pins[i].minor, "matching")
        end
        LibStub:NewLibrary(major, 13)
        check(1, 13, "newer")
        about = ns.Options.About(6).args
        check(1, 13, "newer")
        LibStub.minors[major] = 5
        eq(ns.Libraries.Has("NewCollectionBrowser"), false, "minor 5 uses Ace")
        LibStub.minors[major] = 2
        check(1, 2, "older")
        eq(ns.Libraries.Call("NewMove", {}), nil, "old helper skipped")
        LibStub.libs[major], LibStub.minors[major] = nil, nil
        check(1, "unknown", "missing")
    end
end
H.done()
