-- The host hands a redacted snapshot to the current shared native provider.
package.path = "tests/?.lua;" .. package.path
local H = require("harness")
local eq = H.eq
local ns=H.locale({})
local kind,title,text,hint,openings,closes,advanced
openings,closes,advanced=0,0,0
local lib={NewMultiline=function() end}
function lib.NewCopyWindow(gui,opts)
    eq(gui,nil,"no GUI dependency")
    eq(opts.native,true,"shared presentation")
    openings=openings+1
    return {Show=function(...)
        kind,title,text,hint=...
        return true
    end,Close=function() closes=closes+1 end}
end
ns.Options={window={},Open=function(id) eq(id,"advanced","same window");advanced=advanced+1 end}
ns.LTTProvider=function(_,k) if lib[k] then return lib,17 end end
H.load("Core/Libraries.lua",ns)
H.load("Debug/Export.lua",ns)
eq(ns.Export.Show("Log","line one\nline two","diagnostics"),true,"native reader")
eq(kind,"diagnostics","log mode")
eq(text,"line one\nline two","snapshot")
eq(title,"Log","title")
eq(hint,ns.L["Press Ctrl+A to select everything, then Ctrl+C to copy."],"hint")
ns.Export.Show("Item","https://www.wowhead.com/classic/item=12360","quick")
eq(kind,"quick","link mode")
eq(closes,1,"first reader retired")
eq(openings,1,"reuse shared reader")
local factory=lib.NewCopyWindow
lib.NewCopyWindow=function() error("constructor") end
eq(ns.Export.Show("Report","data"),false,"constructor contained")
lib.NewCopyWindow=function() return {Show=function() error("broken") end} end
eq(ns.Export.Show("Report","data"),false,"show contained")
lib.NewCopyWindow=nil
eq(ns.Export.Show("Report","data"),false,"missing reader")
eq(advanced,3,"all failures remain local")
lib.NewCopyWindow=factory
eq(ns.Export.Show("Report","data"),true,"provider recovered")
ns.Export.Close()
H.done()
