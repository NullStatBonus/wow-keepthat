-- covers: Shared helpers and diagnostics
local ct=...

ct.test("the compact picker names the page once and widening restores its heading",function(ctx)
    local options=ctx.ns.Options
    options.Open("home")
    local w=options.window
    local function headings()
        local count=0
        for _,r in ipairs({w.frame:GetRegions()}) do
            if r:GetObjectType()=="FontString" and r:IsVisible() and r:GetText()=="Home" then count=count+1 end
        end
        return count
    end
    w.frame:SetSize(940,690)
    ctx.eq(headings(),1)
    for _,size in ipairs({{340,520},{940,340}}) do
        w.frame:SetSize(size[1],size[2])
        ctx.ok(w.picker.frame:IsVisible())
        ctx.eq(w.picker.buttons[1].title:GetText(),"Home")
        ctx.eq(headings(),0)
        w.frame:SetSize(580,410)
        ctx.ok(not w.picker.frame:IsShown())
        ctx.eq(headings(),1)
    end
end)

ct.test("a short copy fills the window and a long report still scrolls",function(ctx)
    local export,lib=ctx.ns.Export,LibStub("LibThatThat-1.0")
    local create,read=lib.NewWindow,lib.NewMultiline
    local window,field
    lib.NewWindow=function(...) window=assert(create(...));return window end
    lib.NewMultiline=function(...) field=assert(read(...));return field end
    ctx.ok(export.Show("Report","Short summary","diagnostics"))
    local function fits()
        ctx.eq(window.body:GetHeight(),window.scroll:GetHeight())
        ctx.eq(field.frame:GetHeight(),window.scroll:GetHeight())
        ctx.ok(field.edit:HasFocus())
        ctx.eq(field.edit:GetText(),"Short summary")
    end
    fits()
    window.frame:SetSize(580,620)
    fits()
    local report=string.rep("Counts only\n",150)
    ctx.ok(export.Show("Report",report,"diagnostics"))
    ctx.ok(window.body:GetHeight()>window.scroll:GetHeight())
    ctx.eq(field.edit:GetText(),report)
    field.edit:GetScript("OnEscapePressed")(field.edit)
    ctx.ok(not window.frame:IsShown() and not field.edit:HasFocus())
end)
