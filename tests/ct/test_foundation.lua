local ct=...

ct.test("CheckThat reads the installed settings and demo", {
    scenario="foundation",
    predicts={"kt.s1.1","kt.s1.2","kt.s24.1","kt.s18.1","kt.s16.1","kt.s11.1"},
},function(ctx)
    ctx.fire("PLAYER_LOGIN")
    ctx.run("start",{plan="KeepThat",runId="foundation"})
    ctx.ok(ctx.entry("version")>=10002,"version")
    ctx.slash("/kt debug on")
    ctx.reload()
    ctx.fire("PLAYER_LOGIN")
    ctx.eq(ctx.ns.addon.db.profile.debug,true,"recording")
    ctx.eq(ctx.entry("hooks"),"tooltip:hooked;blizzard:working;merchant:working","hooks")
    local result=ctx.entry("demo")
    ctx.advance(4.2)
    ctx.eq(result,"toasts:3;tooltip:true;tint:true","demo")
    ctx.eq(ctx.entry("window"),"shown:home","window")
    ctx.eq(ctx.entry("failures"),"none","failures")
end)
