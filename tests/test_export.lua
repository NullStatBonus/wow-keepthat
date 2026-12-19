-- The copy window shows the report in a read-only, selected text box, and a second report
-- replaces the first window instead of stacking a new one on top.
package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local S = require("stubs")
local eq = H.eq

-- A fake AceGUI that records what Export builds.
local made, released = {}, {}
local function widget(kind)
    local w = { kind = kind, callbacks = {}, children = {} }
    w.editBox = { scripts = {} }
    function w.editBox:GetScript(event) return self.scripts[event] end
    function w.editBox:SetScript(event, fn) self.scripts[event] = fn end
    function w:SetWidth(width) self.width = width end
    function w:SetHeight(height) self.height = height end
    function w:SetMaxLetters(limit) self.limit = limit end
    function w:GetText() return self.text end
    function w:SetTitle(t) self.title = t end
    function w:SetStatusText(t) self.status = t end
    function w:SetLayout(l) self.layout = l end
    function w:SetCallback(name, fn) self.callbacks[name] = fn end
    function w:AddChild(c) self.children[#self.children + 1] = c end
    function w:Release() released[#released + 1] = self end
    function w:SetLabel(l) self.label = l end
    function w:DisableButton(b) self.buttonOff = b end
    function w:SetText(t) self.text = t end
    function w:SetFocus() self.focused = true end
    function w:HighlightText(from, to) self.highlighted = { from, to } end
    made[#made + 1] = w
    return w
end
local AceGUI = {
    Create = function(_, kind) return widget(kind) end,
    Release = function(_, w) released[#released + 1] = w end,
}
S.install({ LibStub = function(name) assert(name == "AceGUI-3.0"); return AceGUI end })

local ns = {}
H.locale(ns)
H.load("Core/Libraries.lua", ns)
H.load("Debug/Export.lua", ns)

ns.Export.Show("KeepThat log", "line one\nline two")
local frame, box = made[1], made[2]
eq(frame.kind, "Frame", "window is an AceGUI Frame")
eq(frame.title, "KeepThat log", "window title")
eq(frame.status, ns.L["Press Ctrl+A to select everything, then Ctrl+C to copy."], "copy hint in the status bar")
eq(box.kind, "MultiLineEditBox", "text box")
eq(frame.children[1], box, "text box is inside the window")
eq(box.text, "line one\nline two", "report text shown")
eq(box.buttonOff, true, "no Accept button")
eq(box.focused, true, "text box focused")
-- HighlightText() with no range selects everything; (0, 0) would clear the selection.
eq(box.highlighted and box.highlighted[1], nil, "whole report selected for Ctrl+C (no start)")
eq(box.highlighted and box.highlighted[2], nil, "whole report selected for Ctrl+C (no end)")

-- Typing in the box puts the report back (read-only).
box.text = "edited"
box.callbacks.OnTextChanged(box)
eq(box.text, "line one\nline two", "edits are undone")

-- A second report releases the first window.
ns.Export.Show("Probe", "other")
eq(released[1], frame, "first window released")
eq(made[4].text, "other", "second report shown")

-- Closing releases the window, and the next report does not release it again.
local second = made[3]
second.callbacks.OnClose(second)
eq(released[2], second, "closed window released")
ns.Export.Show("Again", "x")
eq(#released, 2, "a closed window is not released twice")

S.restore()
local saved = LibStub
LibStub = nil
dofile("KeepThat/Libs/LibStub/LibStub.lua")
H.load("Libs/LibThatThat-1.0/Versions.lua", ns)
local gui = LibStub:NewLibrary("AceGUI-3.0", 1)
gui.Create, gui.Release = AceGUI.Create, AceGUI.Release
H.load("Core/Defaults.lua", ns)
H.load("Debug/Log.lua", ns)
ns.Start = function() end
H.load("Options/Options.lua", ns)
H.load("Core/Slash.lua", ns)
ns.version, ns.client = "fixture", "era"
ns.addon = { db = { profile = ns.defaults.profile, global = { log = { "[toast] shown 12360" } } } }
ns.addon.db.profile.custom = { note = "SecretProfile|pipe" }
ns.addon.db.global.log[1] = "SecretOldHistory"
local report = ns.Log.SupportReport()
eq(report:find("Secret"), nil, "no private values on either copy path")
local function log()
    report = ns.Log.SupportReport()
    ns.Slash.Run("log", { show = ns.Export.Show, report = ns.Log.SupportReport })
    eq(made[#made].text, report, "original report")
end
log()
eq(made[#made-1].width, nil, "missing helper falls back")
local old = LibStub:NewLibrary("LibThatThat-1.0", 2)
local called = false
old.NewCopyWindow = function() called = true end
log()
eq(called, false, "minor 2 skipped")
dofile("KeepThat/Libs/LibThatThat-1.0/LibThatThat-1.0.lua")
log()
local shared = made[#made-1]
eq(shared.width, 640, "slash uses shared window")
eq(shared.title, ns.L["KeepThat debug report"], "translated title")
eq(shared.status, frame.status, "original hint")
box = made[#made]
eq(box.focused and #box.highlighted, 0, "all report text selected")
box.text = "typing"
box.editBox.scripts.OnTextChanged()
eq(box.text, report, "restore report")
ns.Options.Advanced(1).args.report.func()
eq(released[#released], shared, "settings replaces slash")
eq(made[#made-1].width, 640, "settings uses shared window")
eq(made[#made].text, report, "settings report")
local settings = made[#made-1]
made[#made].editBox.scripts.OnEscapePressed()
eq(released[#released], settings, "Escape releases settings")
log()
shared = made[#made-1]
ns.Slash.Run("probe", { show = ns.Export.Show, probe = { Run = function() return "probe" end } })
eq(released[#released], shared, "probe replaces report")
eq(made[#made-1].width, 640, "probe uses shared export")
eq(made[#made].text, "probe", "probe payload")
ns.Export.Show("Item", "https://www.wowhead.com/classic/item=12360", "quick")
eq(made[#made-1].width,440,"short links use the shared single-line copy window")
local quick = made[#made]
eq(quick.kind, "EditBox", "one line")
eq(quick.text, "https://www.wowhead.com/classic/item=12360", "only this item")
quick.editBox.scripts.OnEnterPressed()
eq(quick.text, "", "Enter clears the link")
local unicode = "Étoffe × 2\n布料 × 3"
ns.Export.Show("List", unicode, "export")
local list = made[#made]
eq(list.text, unicode, "Unicode and line breaks")
eq(#list.highlighted, 0, "all lines selected")
list.editBox.scripts.OnEscapePressed()
eq(list.text, "", "Escape clears the report")
local provider = LibStub("LibThatThat-1.0")
local create = provider.NewCopyWindow
provider.NewCopyWindow = nil
log()
eq(made[#made-1].width, nil, "partial provider falls back")
provider.NewCopyWindow = create
gui.Create = function()
    gui.Create = AceGUI.Create
    error("first frame unavailable")
end
log()
eq(made[#made-1].width, nil, "creation failure falls back")
log()
eq(made[#made-1].width, 640, "next report recovers")
eq(ns.Log.SupportReport(), report, "report unchanged")
LibStub = saved
H.done()
