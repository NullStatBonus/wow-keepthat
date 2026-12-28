local ct = ...

ct.test("both aliases use one local prefix and leave identities out of support copy", function(ctx)
    local ns = ctx.ns
    local db = ns.addon.db
    db:SetProfile("SecretProfile")
    db.profile.custom = { nested = "SecretAccount|pipe" }
    db.profile.debug = false
    local history = db.global.log
    history[1] = "SecretHistory"
    ns.Log.Failure("options", "SecretError")
    local missing = {{ name="SecretBank|pipe", bank=true }, { name="SecretMail", mail=true }}
    local st = { characters=2, missing=missing, unavailable={bank=false, mail=true} }
    ns.StockRecorder.Identity = function() return "SecretName", "SecretRealm", "Alliance" end
    ns.StockRecorder.State = function() return st end
    ns.StockRecorder.Counted = function() return st.characters end
    ns.StockRecorder.Missing = function() return missing end
    for _, alias in ipairs({"/kt ", "/keepthat "}) do
        local start = #ctx.said()
        ctx.slash(alias.."status")
        local lines = ctx.said()
        ctx.eq(#lines-start,3)
        ctx.ok(lines[start+1]:find("Named profile",1,true))
        ctx.ok(lines[start+2]:find("unavailable",1,true))
        local before = #lines
        ctx.slash(alias.."status all")
        ctx.eq(#ctx.said()-before,#ns.Presentation.Status("all"))
        ctx.slash(alias.."status stock")
        local detail = table.concat(ctx.said(),"\n")
        ctx.ok(detail:find("SecretBank||pipe",1,true))
        ctx.ok(detail:find("SecretMail",1,true))
        ctx.slash(alias.."status SecretUnknown")
        for i=start+1,#ctx.said() do
            local line = ctx.said()[i]
            local _, n = line:gsub("%[KeepThat%]", "")
            ctx.eq(n,1,line)
            ctx.ok(not line:find("SecretUnknown"))
        end
    end
    local function check(_, text, kind)
        ctx.eq(kind,"diagnostics")
        ctx.eq(text,ns.Log.SupportReport())
        ctx.ok(not text:find("Secret"))
        ctx.ok(text:find("Bank: missing=1, unavailable=off",1,true))
        ctx.ok(text:find("Mailbox: missing=1, unavailable=on",1,true))
        ctx.ok(text:find("Last failure: options",1,true))
    end
    local copies=0
    ns.Export.Show=function(...) copies=copies+1;check(...) end
    ctx.slash("/kt log")
    ns.Options.Advanced(1).args.report.func()
    ctx.eq(copies,2)
    ctx.eq(history[1],"SecretHistory")
    st={characters=0,missing={},unavailable={bank=false,mail=false}}
    ctx.ok(ns.Log.SupportReport():find("Bank: missing=0",1,true))
    st=nil
    ctx.ok(ns.Log.SupportReport():find("Bank: missing=unknown",1,true))
    ctx.eq(#ctx.sent(),0)
end)

ct.test("live recording, cancellation, stale confirmation, rollover and reload",function(ctx)
    local ns=ctx.ns
    local db=ns.addon.db
    local lines=db.global.log
    db.profile.debug=false
    lines[1]="[old] before"
    local failures=#ns.Log.failures
    ns.Log.Failure("core","off")
    ctx.eq(#lines,1)
    ctx.eq(#ns.Log.failures,failures+1)
    ctx.slash("/kt debug on")
    ctx.eq(lines[1],"[old] before")
    ctx.ok(db.profile.debug)
    ns.Log.Record("core","literal |pipe")
    ctx.ok(lines[#lines]:match("^%d%d:%d%d:%d%d %[%w+%] %[DEBUG%] %[core%] literal |pipe$"))
    for i=1,305 do ns.Log.Record("core",tostring(i)) end
    ctx.eq(#lines,300)
    ctx.ok(lines[1]:match(" 6$"))
    ctx.slash("/kt debug off")
    ctx.slash("/kt log clear")
    local dialog=ns.Adapter.clearDialog
    local quiet=#ctx.said()
    dialog.cancel:Click()
    ctx.eq(#lines,300)
    ctx.eq(#ctx.said(),quiet,"Cancel says nothing")
    local old=db:GetCurrentProfile()
    ctx.slash("/kt log clear")
    db:SetProfile("Second")
    db:SetProfile(old)
    dialog.confirm:Click()
    ctx.eq(#lines,300)
    ctx.reload()
    ctx.eq(#KeepThatDB.global.log,300)
    ctx.ns.addon.db.profile.tooltip=false
    KeepThatDB.global.kept="stock"
    ctx.slash("/keepthat log clear")
    local before=#ctx.said()
    ctx.ns.Adapter.clearDialog.confirm:Click()
    ctx.eq(#KeepThatDB.global.log,0)
    ctx.eq(#ctx.said(),before+1)
    ctx.ok(ctx.said()[before+1]:find("Recording cleared.",1,true))
    ctx.eq(ctx.ns.addon.db.profile.tooltip,false,"clearing keeps the settings")
    ctx.eq(KeepThatDB.global.kept,"stock","clearing keeps other saved data")
    ctx.eq(#ctx.ns.Log.failures,0)
    -- Failures are kept while recording is off, so the log can be empty.
    ctx.ns.Log.Failure("core","unrecorded")
    ctx.eq(#KeepThatDB.global.log,0)
    -- Another addon's confirmation must not leave ours pending.
    local other=LibStub("LibThatThat-1.0").NewConfirmation(UIParent)
    ctx.ok(other.Open({title="Other",summary="Other",label="Other",reason="Other",confirmTitle="Yes",cancelTitle="No",
        confirm=function() end}))
    local said=#ctx.said()
    ctx.slash("/kt log clear")
    ctx.ok((ctx.said()[said+1] or ""):find("The recording was kept.",1,true),"a busy dialog is reported")
    other.Close()
    ctx.slash("/kt log clear")
    ctx.ok(ctx.ns.Adapter.clearDialog.frame:IsShown(),"clear works after the other dialog closes")
    ctx.ns.Adapter.clearDialog.confirm:Click()
    ctx.eq(#ctx.ns.Log.failures,0,"failures clear with an empty log")
    -- The button asks too when nothing is recorded.
    ctx.ns.Options.Open("advanced")
    local form=ctx.ns.Options.window.form
    local clear
    for _,row in ipairs(form.rows) do
        for _,b in ipairs(row.buttons or {}) do if b.title:GetText()=="Clear recording" then clear=b end end
    end
    ctx.ok(clear and clear:IsEnabled(),"Clear recording works with an empty log")
    clear:Click()
    ctx.ok(ctx.ns.Adapter.clearDialog.frame:IsShown(),"the button asks the same question")
    ctx.ns.Adapter.clearDialog.cancel:Click()
    ctx.eq(#ctx.sent(),0)
end)

ct.test("status tracks both category controls without changing the Materials search",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    o.OpenSearch("Arcanite Bar",o.Find("Arcanite Bar"))
    local home=o.Tree().args.home.args
    for _, pair in ipairs({{true,true},{false,true},{false,false},{true,false}}) do
        home.endgame.set(nil,pair[1])
        home.leveling.set(nil,pair[2])
        ctx.advance(0.1)
        ctx.eq(o.window.collection.query,"Arcanite Bar")
        local status=ns.Presentation.Status("")
        ctx.ok(status[1]:find(pair[1] and "Endgame on" or "Endgame off",1,true))
        ctx.ok(status[1]:find(pair[2] and "Leveling on" or "Leveling off",1,true))
    end
    ctx.slash("/kt testsettings on")
    ctx.ok(ns.Presentation.Status("")[1]:find("Test settings",1,true))
    ctx.slash("/kt testsettings off")
    ctx.eq(ns.Presentation.Scope(),"Shared settings")
    ctx.eq(#ctx.sent(),0)
end)

ct.test("shared errors retain the existing plan failure marker exactly once",function(ctx)
    local log=ctx.ns.Log
    local lines=ctx.ns.addon.db.global.log
    ctx.ns.addon.db.profile.debug=true
    local before=#log.failures
    log.Failure("testsettings","swap: test failure")
    ctx.ok(lines[#lines]:find("[ERROR] [testsettings] FAILED: swap: test failure",1,true),"plan marker")
    ctx.eq(#log.failures,before+1)
    ctx.eq(log.failures[#log.failures].message,"swap: test failure")
    ctx.ok(not log.SupportReport():find("swap: test failure",1,true))
end)

ct.test("missing and throwing formatters still answer locally in escaped plain text",function(ctx)
    local lib=LibStub("LibThatThat-1.0")
    local format=lib.FormatChatLine
    local n=#ctx.said()
    lib.FormatChatLine=nil
    ctx.slash("/kt status")
    ctx.ok(#ctx.said()>n,"a missing formatter still answers")
    ctx.ok(ctx.said()[n+1]:find("[KeepThat]",1,true))
    lib.FormatChatLine=function() error("unavailable") end
    n=#ctx.said()
    ctx.ns.addon:Print("a|b")
    ctx.ok((ctx.said()[n+1] or ""):find("a||b",1,true),"a throwing formatter still answers, pipes escaped")
    lib.FormatChatLine=format
    n=#ctx.said()
    ctx.slash("/kt status")
    ctx.ok(ctx.said()[n+1]:find("[KeepThat]",1,true))
    ctx.eq(#ctx.sent(),0)
end)

ct.test("a damaged embed with only an older formatter still explains missing settings locally",function(ctx)
    local ns=ctx.ns
    ns.Options.window=nil
    LibStub.minors["LibThatThat-1.0"]=16
    local before=#ctx.said()
    ctx.slash("/kt")
    ctx.eq(#ctx.said(),before+1)
    ctx.ok(ctx.said()[before+1]:find("[KeepThat]",1,true))
    ctx.ok(ctx.said()[before+1]:find("settings are unavailable",1,true))
    ctx.eq(ns.Export.Show("Report","private","diagnostics"),false)
    ctx.eq(#ctx.said(),before+1)
    ctx.eq(#ctx.sent(),0)
end)
