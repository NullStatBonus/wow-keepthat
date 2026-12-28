package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq
local major = "LibThatThat-1.0"

for _, client in ipairs({ "era", "forever" }) do
    for _, first in ipairs({ 15, 16, 17, 18, 19, 20, 21, 22, false }) do
        LibStub = nil
        local ns = H.locale({ version = "fixture", client = client, Start = function() end })
        H.load("Libs/LibStub/LibStub.lua", ns)
        if first then LibStub:NewLibrary(major, first) end
        H.load("Libs/LibThatThat-1.0/LibThatThat-1.0.lua", ns)
        H.load("Libs/LibThatThat-1.0/Versions.lua", ns)
        for _, file in ipairs({ "Core/Defaults", "Core/Libraries", "Core/Presentation", "Options/Options", "Debug/Log" }) do
            H.load(file .. ".lua", ns)
        end
        ns.Options.NotifyChange = function() end
        local pins = ns.LibThatThatPins
        eq(#pins, 7, "shared helper plus six loaded Ace libraries")
        local function check(i, active, status)
            local pin = pins[i]
            local report = ns.Log.Report()
            local actual, state = ns.Libraries.Row(pin)
            eq(actual or "unknown",active,"live minor")
            eq(state,status,"live comparison")
            local line = ("%s embedded=%d active=%s status=%s embeddedRevision=%s embeddedSHA256=%s activeSource=unknown"):format(
                pin.major, pin.minor, active, status, pin.revision, pin.sha256)
            eq(report:find(line, 1, true) ~= nil, true, "diagnostic matches About without attributing active source")
        end
        check(1, first == 22 and 22 or 21, first == 22 and "newer" or "matching")
        eq(ns.Libraries.Has("NewCollectionPage", "NewCollectionBrowser"), not first or first < 21, "inspect the active helpers")
        eq(ns.Libraries.Has("NewCollectionBrowser", "missing"), false, "every helper is required")
        for i = 2, #pins do
            check(i, "unknown", "missing")
            LibStub:NewLibrary(pins[i].major, pins[i].minor)
            check(i, pins[i].minor, "matching")
        end
        LibStub:NewLibrary(major, 22)
        check(1, 22, "newer")
        check(1, 22, "newer")
        LibStub.minors[major] = 15
        LibStub.libs[major].NewProfilesPage = function() error("wrong provider") end
        eq(ns.Libraries.Has("NewProfilesPage"),false,"older provider cannot mount Profiles")
        eq(ns.Libraries.Call("NewProfilesPage",{}),nil,"ignore an older provider's profile method")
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
