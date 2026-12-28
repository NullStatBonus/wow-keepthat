-- The shared glyphs of LibThatThat on KeepThat's windows, and the older library that has none.
local ct = ...

-- Every visible button below f: the glyph names, and whether one shows a typed ×.
local function buttons(f, out)
    out = out or { typed = 0 }
    for _, c in ipairs({ f:GetChildren() }) do
        if c:IsVisible() then
            if c:IsObjectType("Button") then
                if type(c.glyph) == "table" and c.glyph.name then out[c.glyph.name] = (out[c.glyph.name] or 0) + 1 end
                for _, r in ipairs({ c:GetRegions() }) do
                    if r:GetObjectType() == "FontString" and r:IsVisible() and r:GetText() == "×" then out.typed = out.typed + 1 end
                end
            end
            buttons(c, out)
        end
    end
    return out
end

-- The copy window is the one that opened on UIParent.
local function copyWindow(ctx)
    local before = {}
    for _, f in ipairs({ UIParent:GetChildren() }) do before[f] = f:IsVisible() end
    ctx.eq(ctx.ns.Export.Show("Report", "text"), true)
    for _, f in ipairs({ UIParent:GetChildren() }) do
        if f:IsVisible() and not before[f] then return f end
    end
end

ct.test("settings, materials and the copy window draw the shared close glyph", function(ctx)
    local options = ctx.ns.Options
    for _, page in ipairs({ "home", "materials" }) do
        options.Open(page)
        ctx.advance(0.5)
        local seen = buttons(options.window.frame)
        ctx.ok((seen.close or 0) >= 1, page .. " has the close glyph")
        ctx.eq(seen.typed, 0, page .. " types no ×")
    end
    options.Close()
    local seen = buttons(assert(copyWindow(ctx)))
    ctx.eq(seen.close, 1)
    ctx.eq(seen.typed, 0)
end)

ct.test("windows still open when another addon loads a library without glyphs", function(ctx)
    local lib = LibStub("LibThatThat-1.0")
    lib.NewGlyphButton = nil
    for _, name in ipairs({ "NewCopyWindow", "NewCollectionBrowser" }) do
        local create = lib[name]
        lib[name] = function(a, o)
            if o and o.closeStyle == "glyph" then return nil, "closeStyle" end
            return create(a, o)
        end
    end
    ctx.ok(copyWindow(ctx), "the report opens")
    ctx.ns.Export.Close()
    ctx.eq(ctx.ns.Libraries.CloseStyle(), nil)
end)
