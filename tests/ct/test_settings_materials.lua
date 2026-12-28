-- covers: Shared Materials views
local ct = ...

ct.test("material links share selection, counts and marks across all three modes", function(ctx)
    local ns, options = ctx.ns, ctx.ns.Options
    local p = ns.addon.db.profile
    options.Open("materials")
    local w = options.window
    local b = w.collection
    ctx.ok(b,tostring(options.fallbackReason))
    ctx.eq(b.mode,"tree")
    ctx.eq(p.materialView,nil)
    ctx.eq(b.SetMode("tree"),false)
    ctx.eq(p.materialView,nil)
    options.OpenSearch("Arcanite Bar",options.Find("Arcanite Bar"))
    ctx.eq(w.collection,b)
    ctx.eq(b.query,"Arcanite Bar")
    ctx.ok(b.Select("blacksmithing","i12360"))
    local node=options.Tree().args.materials.args.blacksmithing.args.i12360
    local toggle=node.args.keep_endgame
    local orig,n=toggle.set,0
    toggle.set=function(...) n=n+1; return orig(...) end
    ctx.ok(b.ToggleMark("endgame"))
    ctx.eq(n,1)
    ctx.eq(toggle.get(),false)
    ctx.click(b.modes.ledger)
    ctx.eq(b.mode,"ledger")
    ctx.eq(b.query,"Arcanite Bar")
    ctx.eq(b.selected[1],"blacksmithing")
    ctx.click(b.modes.gallery)
    ctx.eq(b.mode,"gallery")
    ctx.eq(b.query,"Arcanite Bar")
    ctx.ok(b.inspector.frame:IsShown())
    local inspector=b.inspector
    ctx.ok(b.Select("engineering","i12360"))
    ctx.eq(options.Tree().args.materials.args.engineering.args.i12360.args.keep_endgame.get(),false)
    ctx.eq(b.inspector,inspector)
    b.inspector.Close()
    ctx.ok(w.frame:IsShown())
    b.SetQuery("")
    ctx.eq(p.materialView,"gallery")
    ctx.eq(n,1)
    ctx.eq(toggle.get(),false)
    ctx.ok(b.ToggleMark("endgame"))
    ctx.eq(toggle.get(),true)
    options.OpenMaterial({profession="blacksmithing",itemID=12360})
    ctx.eq(w.collection,b)
    ctx.eq(b.selected[2],"i12360")
    ctx.eq(p.materialView,"gallery")
    options.Close()
    ctx.reload()
    options=ctx.ns.Options
    options.Open("materials")
    ctx.eq(options.window.collection.mode,"gallery")
    ctx.ns.addon.db.profile.materialView="retired"
    options.window.Refresh()
    ctx.eq(options.window.collection.mode,"tree")
    ctx.eq(ctx.ns.addon.db.profile.materialView,"retired")
end)

ct.test("material journal refresh preserves valid paths and drops removed selections",function(ctx)
    local ns=ctx.ns
    local o=ns.Options
    ns.addon.db.profile.leveling=true
    o.Open("materials")
    local b=o.window.collection
    b.SetQuery("Arcanite Bar")
    ctx.ok(b.Select("blacksmithing","i12360"))
    ns.ProfessionJournal={On=function() return true end,PROFESSIONS={"alchemy"},Items=function() return {999999} end}
    ns.Context.extra=function() end
    ns.Context.Invalidate()
    ctx.advance(0.1)
    ctx.eq(b.selected[2],"i12360")
    ctx.eq(b.query,"Arcanite Bar")
    b.SetQuery("")
    ctx.ok(b.Select("alchemy","i999999"))
    ns.Context.extra=nil
    ns.Context.Invalidate()
    ctx.advance(0.1)
    ctx.eq(b.selected,nil)
end)

ct.test("a failed collection constructor recovers inside Materials",function(ctx)
    local lib=LibStub("LibThatThat-1.0")
    local make=lib.NewCollectionBrowser
    lib.NewCollectionBrowser=function() return nil,"unsupported" end
    local o=ctx.ns.Options
    o.OpenMaterial({profession="blacksmithing",itemID=12360})
    lib.NewCollectionBrowser=make
    ctx.ok(o.window.frame:IsShown() and o.window.status)
    ctx.ok(not LibStub("AceConfigDialog-3.0",true))
    ctx.ok(o.window.Retry())
    ctx.ok(o.window.collection)
end)

ct.test("Shopping lists stay outside material rows and preserve browser state",function(ctx)
    local ns=ctx.ns
    local o,w=ns.Options,ns.Options.window
    local calls,available=0,false
    ns.addon.db.profile.leveling=true
    ns.AuctionatorExport={
        Available=function() return available end,
        EstimateLines=function() return {"At least 12g."} end,
        Export=function(profession,category)
            ctx.eq(profession,"blacksmithing")
            ctx.eq(category,"endgame")
            calls=calls+1
            return true,1
        end,
    }
    o.Open("materials")
    ctx.ok(not w.shopping or not w.shopping.button.frame:IsShown())
    available=true
    w.Refresh()
    local b,shop=w.collection,w.shopping
    ctx.ok(shop and shop.button.frame:IsShown(),"Shopping lists launcher")
    b.SetQuery("Arcanite Bar")
    ctx.ok(b.Select("blacksmithing","i12360"))
    local offset=b.scroll:GetVerticalScroll()
    local function open()
        shop.button.buttons[1]:Click()
        ctx.ok(shop.drawer.frame:IsShown())
    end
    b.SetMode("gallery")
    b.search:SetFocus()
    ctx.ok(b.Select("blacksmithing","i12360"))
    ctx.ok(b.inspector.frame:IsShown())
    offset=b.scroll:GetVerticalScroll()
    open()
    ctx.ok(not b.inspector.frame:IsShown() and not b.search:HasFocus())
    ctx.ok(shop.forms.tailoring.frame:IsShown(),"search does not filter professions")
    local _,_,_,_,selectedY=shop.forms.blacksmithing.frame:GetPoint()
    local _,_,_,_,otherY=shop.forms.alchemy.frame:GetPoint()
    ctx.ok(selectedY>otherY,"selected profession before alphabetically earlier lists")
    local export=shop.forms.blacksmithing.rows[3].buttons[1]
    ctx.eq(calls,0)
    export:Click()
    ctx.eq(calls,1)
    shop.drawer.back:Click()
    ctx.ok(not shop.drawer.frame:IsShown())
    ctx.eq(b.query,"Arcanite Bar")
    ctx.eq(b.selected[2],"i12360")
    ctx.eq(b.scroll:GetVerticalScroll(),offset)
    local inspect=b.inspector.frame
    ctx.ok(inspect:IsShown())
    inspect:GetScript("OnKeyDown")(inspect,"ESCAPE")
    ctx.ok(not inspect:IsShown() and b.search:HasFocus())
    open()
    local f=shop.drawer.frame
    f:GetScript("OnKeyDown")(f,"ESCAPE")
    ctx.ok(not f:IsShown() and w.frame:IsShown())
    for _,mode in ipairs({"ledger","gallery","tree"}) do
        b.SetMode(mode)
        open()
        ctx.eq(shop.forms.blacksmithing.rows[3].buttons[1],export)
        shop.drawer.Close()
        ctx.eq(b.mode,mode)
    end
    open()
    ctx.slash("/kt find Arcanite Bar")
    ctx.ok(not shop.drawer.frame:IsShown() and b.frame:IsVisible(),"/kt find uncovers the material")
    ctx.eq(b.selected[2],"i12360")
    open()
    available=false
    export:Click()
    ctx.eq(calls,1)
    w.Refresh()
    ctx.ok(not f:IsShown() and not shop.button.frame:IsShown())
    available=true
    w.Refresh()
    open()
    o.Open("home")
    ctx.ok(not f:IsShown())
end)

ct.test("Shopping lists use the full profession on Forever and stay hidden on Era",function(ctx)
    local ns=ctx.ns
    local o,w=ns.Options,ns.Options.window
    local p=ns.addon.db.profile
    local lists={}
    Auctionator={API={v1={
        ConvertToSearchString=function(_,term) return term.searchString end,
        CreateShoppingList=function(_,name,items) lists[#lists+1]={name=name,items=items} end,
    }}}
    p.integrations.auctionator=true
    w.frame:SetSize(340,270)
    o.Open("materials")
    if ct.client=="era" then
        ctx.ok(not w.shopping)
        return
    end
    local b,shop=w.collection,w.shopping
    b.SetQuery("Arcanite Bar")
    shop.button.buttons[1]:Click()
    local s=shop.drawer.scroll
    ctx.ok(s:GetHeight() < 100,"the compact drawer fits the visible page")
    -- The game updates a scroll range in the frame after its content, before a player can scroll.
    ctx.advance(.1)
    ctx.ok(s:GetVerticalScrollRange()>0)
    ctx.scroll(s,-1)
    local offset=s:GetVerticalScroll()
    ctx.ok(offset>0,"the drawer moves with the wheel")
    w.frame:SetSize(340,280)
    ctx.advance(.1)
    ctx.eq(s:GetVerticalScroll(),offset,"the drawer keeps its position after a resize")
    w.Refresh()
    ctx.advance(.1)
    ctx.eq(s:GetVerticalScroll(),offset,"the drawer keeps its position after a refresh")
    s:SetVerticalScroll(s:GetVerticalScrollRange())
    local btn=shop.forms.tailoring.rows[3].buttons[1]
    btn:Click()
    ctx.eq(#lists,1)
    ctx.eq(lists[1].name,"KeepThat: Tailoring Endgame")
    ctx.ok(#lists[1].items>1,"selection and search do not limit the export")
    shop.drawer.Close()
    btn:Click()
    ctx.eq(#lists,1,"a hidden button cannot export")
    ctx.eq(b.query,"Arcanite Bar")
    p.integrations.auctionator=false
    w.Refresh()
    ctx.ok(not shop.button.frame:IsShown())
end)
