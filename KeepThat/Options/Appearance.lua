-- Shared page controls call the registered Appearance options. The original
-- Ace group remains available if any required widget cannot be constructed.
local _, ns = ...
local L, Options, lib = ns.L, ns.Options, ns.Libraries
local function profile() return ns.addon.db.profile end
local function toastOff()
    if not profile().toast then return L["Turn on Loot toast to edit this setting."] end
end
local function position(widget,y)
    widget.frame:ClearAllPoints()
    widget.frame:SetPoint("TOPLEFT",0,-y)
end

local function build(body, w)
    local args = Options.Tree().args.appearance.args
    local function make(name, options)
        return assert(lib.Call(name,body,options))
    end
    local state = { fields={}, sounds={} }
    local errorMessage
    local function errorText(message)
        errorMessage = message
        Options.NotifyChange()
    end
    local function color(key)
        local option = args["color_"..key]
        return { kind="color", title=option.name, scope=profile, pick=ns.Adapter.PickColor,
            get=function() return {option.get()} end,
            set=function(c)
                local r,g,b = option.get()
                if c[1] ~= r or c[2] ~= g or c[3] ~= b then option.set(nil,unpack(c)) end
            end }
    end
    local function percent(id)
        local control = args[id]
        local tint = id == "maskOpacity"
        local factor = tint and 100 or 1
        local field = { kind="range", title=control.name, scope=profile, unit="%",
            min=control.min*factor, max=control.max*factor, step=control.step*factor,
            disabled=function()
                if control.disabled() then
                    if tint then return L["Turn on Icon tint in Home to change strength."] end
                    return toastOff()
                end
            end,
            get=function() return math.floor(control.get()*factor+0.5) end,
            set=function(n) control.set(nil,n/factor) end }
        local row = make("NewFieldRow",field)
        ns.Adapter.EditPercent(row,field)
        return row
    end
    local samples, order = {}, {1,3,2}
    for _, i in ipairs(order) do
        local entry = ns.Toast.DEMO[i]
        local title = ns.Adapter.ItemName(entry.itemID) or ns.Context.Get().catalog.itemNames[entry.itemID]
        samples[#samples+1] = { id=tostring(i), title=title, icon=ns.Adapter.ItemIcon(entry.itemID) or 134400,
            text=title }
    end
    local function sounds()
        local list = state.sounds
        for i=#list,1,-1 do list[i]=nil end
        local found = false
        state.muted = ns.Adapter.SoundMuted(profile().toastSoundChannel)
        for i, item in ipairs(ns.Sounds.Entries(ns.Adapter.SoundPacks())) do
            list[i]={id=item.key,title=item.label,silent=item.key=="none" or state.muted}
            if item.key==profile().toastSound then found=true end
        end
        state.missing = not found
        if not found then
            list[#list+1]={id=profile().toastSound,title=L["Missing sound pack"],disabledReason=L["Load the sound pack or choose another sound."]}
        end
    end
    sounds()
    local preview = make("NewNotificationPreview",{
        samples=samples, sounds=state.sounds, scope=profile,
        strings={sample=L["Sample"],enabled=L["Loot toast"],sound=L["Sound"],muted=L["Live loot is off. You can still preview."],
            play=L["Play"],preview=L["Preview loot"]},
        get=function(k)
            if k=="enabled" then return profile().toast end
            return profile().toastSound
        end,
        set=function(k,v)
            errorMessage=nil
            if k=="enabled" then Options.Tree().args.home.args.toast.set(nil,v)
            else args.toastSound.set(nil,v) end
        end,
        play=function()
            if not profile().toast or profile().toastSound == "none" then return end
            if args.playSound.func() then errorText(nil)
            else errorText(L["Sound could not play. Check the channel and sound pack."]) end
        end,
        preview=function(item) ns.Toast.Demo(1,tonumber(item.id)) end,
    })
    state.preview = preview
    local channel = args.toastSoundChannel
    state.channel=make("NewFieldRow",{title=channel.name,kind="choice",scope=profile,disabled=toastOff,
        choices={{id="Master",title=channel.values.Master},{id="SFX",title=channel.values.SFX}},
        get=channel.get,set=function(v) errorMessage=nil; channel.set(nil,v) end})
    local bg = color("background")
    local locked = args.position.args.locked
    local editor
    editor = make("NewAppearanceEditor",{
        scope=profile, pick=bg.pick, preview=function() return 0 end,
        move=ns.Toast.EditorHost(function() return editor end),
        resetPosition=ns.Toast.ResetPosition,
        strings={color=bg.title,locked=locked.name,move=L["Move"],resetPosition=L["Reset position"],done=L["Done"],cancel=L["Cancel"]},
        get=function(k) if k=="color" then return bg.get() end; return locked.get() end,
        set=function(k,v) if k=="color" then bg.set(v) else locked.set(nil,v) end end,
        onError=function() errorText(L["The toast could not move. Check the position lock."]) end,
    })
    -- Minor 6 hard-codes 75–125. Use the shared range field with the
    -- registered bounds and disabled reasons for each percentage.
    for key,id in pairs({background="backgroundOpacity",text="textOpacity",icon="iconOpacity",scale="scale"}) do
        editor.rows[key].frame:Hide()
        editor.rows[key]=percent(id)
    end
    state.editor=editor
    state.fields={make("NewFieldRow",color("endgame")),make("NewFieldRow",color("leveling")),percent("maskOpacity")}
    local actions = assert(lib.Call("NewActions",body,w,{
        {id="tooltip",title=L["Item tooltip"],run=args.previews.args.tooltip.func},
        {id="tint",title=L["Icon tint"],run=args.previews.args.tint.func},
    }))
    -- The library also refreshes its own sample on menu selection.
    local refresh = preview.Refresh
    function preview.Refresh(width)
        local height = refresh(width)
        local p, sample = profile(), preview.stack.rows[1]
        sample.fill:SetColorTexture(unpack(bg.get()))
        lib.Call("ApplySurface",sample.targets,p.toastBackgroundOpacity or 0.8,p.toastTextOpacity or 1,
            p.toastIconOpacity or p.toastTextOpacity or 1)
        return height
    end
    local status=make("NewStatus")
    function state.layout(width)
        sounds()
        local y=0
        local function field(row)
            position(row,y)
            row.Refresh()
            y=y+row.Layout(width)+6
        end
        position(preview,y)
        local p=profile()
        for i,index in ipairs(order) do
            local sample,entry=samples[i],ns.Toast.DEMO[index]
            local c=entry.result.endgame and p.colors.endgame or p.colors.leveling
            sample.accent={c.r,c.g,c.b}
            sample.text=L["Sample — %s x%d"]:format(sample.title,entry.count) .. "\n" ..
                (index==2 and L["Stock incomplete"] or ns.Wording.ColoredLine(entry.result,p.colors,{prefix=false}))
        end
        y=preview.Refresh(width)+6
        field(state.channel)
        for i,k in ipairs({"tooltip","tint"}) do
            local b=actions.buttons[k]
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",body,"TOPLEFT",(i-1)*width/2,-y)
            b:SetWidth(width/2-4)
        end
        y=y+36
        local message=errorMessage or (not profile().toast and L["Loot toast is off. You can still preview without sound."])
            or (profile().toastSound == "none" and L["Select a sound to enable Play."])
            or (state.missing and L["Load the sound pack or choose another sound."])
            or (state.muted and L["The selected channel is muted. Check your sound settings."])
        status.frame:SetShown(not not message)
        if message then
            position(status,y)
            y=y+status.Render(width,errorMessage and "error" or "warning",L["Appearance"],message)+6
        end
        position(editor,y)
        y=y+editor.Refresh(width)+8
        for _,row in ipairs(state.fields) do field(row) end
        return y
    end
    return state
end

function Options.AppearancePage()
    if not lib.Has or not lib.Has("NewAppearanceEditor","NewNotificationPreview","NewFieldRow","NewActionMenu",
        "NewStatus","NewActions","NewMove","NewToastStack") then return end
    return function(body,width,view)
        view.appearance = view.appearance or build(body,width)
        return view.appearance.layout(width)
    end
end
