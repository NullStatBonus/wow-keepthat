-- covers: Icon mask
local ct=...

ct.test("LTT tint follows stock and third-party slot owners through recycling and combat",function(ctx)
    local ns=ctx.ns
    local p=ns.addon.db.profile
    p.mask=true
    p.locations.bags,p.locations.bank=true,true
    ns.Integrations.Active=function() return true end
    for _,owner in ipairs({"blizzard","bagnon","baganator","ellesmereui"}) do
        local b=CreateFrame("Button",nil,UIParent)
        b.icon=b:CreateTexture(nil,"BORDER")
        b.icon:SetTexture(134459)
        b.icon:SetSize(36,36)
        b._textOverlay=CreateFrame("Frame",nil,b)
        local parent=owner=="ellesmereui" and b._textOverlay or b
        local count=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        count:SetText("12")
        local function paint(id)
            b.info={itemID=id}
            b.BGR=b.info
            if owner=="bagnon" then ns.Bagnon.Paint(b)
            elseif owner=="baganator" then ns.Baganator.Paint(b)
            elseif owner=="ellesmereui" then ns.EllesmereUI.Paint(b,{bag=-1,slot=1,info=b.info})
            else ns.Overlay.Apply(b,id,"bank",nil,owner,-1,1) end
        end
        local function tint()
            for _,region in ipairs({parent:GetRegions()}) do
                if region.GetBlendMode and region:GetBlendMode()=="ADD" and region:IsShown() then return region end
            end
        end
        local size
        for _,alpha in ipairs({0.15,0,0.65,1}) do
            p.maskOpacity=alpha
            paint(12360)
            local mark=tint()
            ctx.eq(not not mark,alpha>0,owner)
            if mark then
                local layer,level=mark:GetDrawLayer()
                ctx.eq(layer,parent==b and "ARTWORK" or "BACKGROUND")
                ctx.eq(level,1)
                ctx.ok(math.abs(mark:GetAlpha()-alpha)<1/255)
            end
            size=size or select("#",parent:GetRegions())
            ctx.eq(select("#",parent:GetRegions()),size)
            ctx.eq(count:GetText(),"12")
            paint(6948)
            ctx.eq(tint(),nil)
        end
        parent.IsProtected=function() return true end
        local bag,slot
        ns.Adapter.ContainerItemID=function(x,y) bag,slot=x,y; return 6948 end
        ns.EllesmereUI.Repaint=function() paint(6948) end
        ctx.combat(true)
        paint(12360)
        ctx.eq(tint(),nil)
        b.info.itemID=6948
        ctx.combat(false)
        if owner=="blizzard" then ctx.eq(bag,-1); ctx.eq(slot,1) end
        ctx.eq(tint(),nil,owner.." rechecked current slot")
        paint(12360)
        ctx.ok(tint())
        b:Hide()
        b:Show()
        ctx.ok(tint(),owner.." keeps its tint after the bag closes and opens")
        ns.Overlay.Hide(b)
        ctx.eq(tint(),nil)
    end
end)
