-- Model/ProfileKey.lua: guards and failure paths. The migration itself runs on the shipped AceDB, through a real
-- load and reload, in tests/ct/test_saved_names.lua.
package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq

local ns = H.locale({})
H.load("Core/Defaults.lua", ns)
local failures = {}
ns.Log = { Failure = function(area, err) failures[#failures + 1] = area .. ": " .. tostring(err) end }
H.load("Model/ProfileKey.lua", ns)
local Migrate = ns.ProfileKey.Migrate

local function copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = copy(v) end
    return c
end
local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local OLD = "Me - Realm"

-- An older AceDB (key unchanged): a db whose char key is the old key changes nothing.
local fake = { sv = { profileKeys = { [OLD] = OLD }, profiles = { [OLD] = { toastScale = 1.5 } } }, keys = { char = OLD }, GetCurrentProfile = function() return "Default" end,
    SetProfile = function() error("must not switch") end }
local fakeBefore = copy(fake.sv)
eq(Migrate(fake, OLD), false, "no change with the old key")
eq(same(fake.sv, fakeBefore), true, "saved data untouched")

-- Guards: missing pieces return without error.
eq(Migrate(nil, OLD), false, "no db")
eq(Migrate({ keys = { char = "X" } }, OLD), false, "no sv")
eq(Migrate({ sv = {}, keys = { char = "X" } }, nil), false, "no old key")
eq(Migrate({ sv = { profileKeys = { [OLD] = "Gone" }, profiles = {} }, keys = { char = "X" },
    GetCurrentProfile = function() return "Default" end, SetProfile = function() error("no") end }, OLD), false,
    "a chosen profile that no longer exists is not applied")

local Rename = ns.ProfileKey.Rename
local NEW = "Me Smith"
-- Rename, when CopyProfile fails: back on the old profile, no half-made new one, failure recorded.
failures = {}
local current = OLD
local fdb = { sv = { profileKeys = {}, profiles = { [OLD] = { toastScale = 1.5 } } }, keys = { char = NEW } }
function fdb:GetCurrentProfile() return current end
function fdb:SetProfile(n) current = n; if not self.sv.profiles[n] then self.sv.profiles[n] = {} end end
function fdb:CopyProfile() error("copy broke") end
function fdb:DeleteProfile(n) self.sv.profiles[n] = nil end
eq(Rename(fdb, OLD), false, "failed copy: not renamed")
eq(current, OLD, "back on the old profile")
eq(fdb.sv.profiles[NEW], nil, "no half-made new profile")
eq(fdb.sv.profiles[OLD].toastScale, 1.5, "old profile intact")
eq(#failures, 1, "failure recorded")

H.done()
