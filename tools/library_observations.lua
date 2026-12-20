-- Observe the actual exported version line with a competing provider in either order.
local ns = {}
local function load(file) assert(loadfile("KeepThat/" .. file .. ".lua"))("KeepThat", ns) end
local major = "LibThatThat-1.0"
local function observe()
    print(ns.Libraries.Report():match("^[^\n]+"))
end
for _, first in ipairs({ true, false }) do
    LibStub = nil
    load("Libs/LibStub/LibStub")
    if first then LibStub:NewLibrary(major, 16) end
    load("Libs/LibThatThat-1.0/LibThatThat-1.0")
    load("Libs/LibThatThat-1.0/Versions")
    load("Core/Libraries")
    observe()
    if not first then
        LibStub:NewLibrary(major, 16)
        observe()
        LibStub.minors[major] = 2
        observe()
        LibStub.minors[major], LibStub.libs[major] = nil, nil
        observe()
    end
end
