-- Bind each field before LTT constructs its control.
local _, ns = ...
local L, Options, lib = ns.L, ns.Options, ns.Libraries
local function profile() return ns.addon.db.profile end
local function toastOff()
    if not profile().toast then return L["Turn on Loot toast to edit this setting."] end
end
local function build(body, view)
    local args = Options.Tree().args.appearance.args
    local state = { sounds={} }
    local errorMessage, failedSample, busy
    local function errorText(message, sample, waiting)
        errorMessage, failedSample, busy = message, sample, waiting
        if state.reflow then state.reflow() end
    end
    local draft,owner = nil,profile()
    local function color(key)
        local option = args["color_"..key]
        return { kind="color", title=option.name, scope=profile, pick=true,
            get=function() return {option.get()} end,
            previewColor=function(rgb,done)
                draft=nil
                if not done then
                    draft=setmetatable({[key]={r=rgb[1],g=rgb[2],b=rgb[3]}},{__index=owner.colors})
                end
                if state.reflow then state.reflow() end
            end,
            set=function(c)
                local r,g,b = option.get()
                if c[1] ~= r or c[2] ~= g or c[3] ~= b then option.set(nil,unpack(c)) end
            end }
    end
    local function percent(id)
        local control = args[id]
        local tint = id == "maskOpacity"
        local factor = tint and 100 or 1
        return { exact=true, kind="range", title=control.name, scope=profile, unit="%",
            min=control.min*factor, max=control.max*factor, step=control.step*factor,
            disabled=function()
                if control.disabled() then
                    if tint then return L["Turn on Icon tint in Home to change strength."] end
                    return toastOff()
                end
            end,
            get=function() return math.floor(control.get()*factor+0.5) end,
            set=function(n) control.set(nil,n/factor) end }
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
        local packs=ns.Adapter.SoundPacks()
        local saved=profile().toastSound or ns.Sounds.default
        state.missing = ns.Sounds.Effective(saved,packs) ~= saved
        state.muted = ns.Adapter.SoundMuted(profile().toastSoundChannel)
        for i, item in ipairs(ns.Sounds.Entries(packs)) do
            list[i]={id=item.key,title=item.label,silent=item.key=="none"}
        end
    end
    local channel = args.toastSoundChannel
    local function showSample(item)
        local ok,reason=ns.Toast.Demo(1,tonumber(item.id))
        if ok then errorText(nil)
        elseif reason=="busy" then errorText(L["Wait for the current loot notifications to finish."],item,true)
        else errorText(L["Check the display settings and try again."],item) end
    end
    local function retry()
        if failedSample and owner==profile() then showSample(failedSample) end
    end
    local function tryPreview(run,reason)
        return function()
            local ok,shown=pcall(run)
            if ok and shown then errorText(nil) else errorText(reason) end
        end
    end
    local function preview(parent,reflow)
        state.preview = assert(lib.Call("NewNotificationPreview",parent,{
            previewTitle=L["Preview"], previewWidth=ns.Toast.WIDTH,
            channels={{id="Master",title=channel.values.Master},{id="SFX",title=channel.values.SFX}},
            muted=function() if state.muted then return L["The selected channel is muted. Check your sound settings."] end end,
            appearance=function()
                local style=ns.Toast.Style(profile())
                if draft and owner==profile() then
                    local c=draft.background
                    style.color={c.r,c.g,c.b}
                end
                return style
            end,
            samples=samples, sounds=state.sounds, scope=profile,
            strings={channel=channel.name,sample=L["Sample"],enabled=L["Loot toast"],sound=L["Sound"],muted=L["Loot toast is off. You can still preview without sound."],
                silent=L["Select a sound to enable Play."],play=L["Play"],preview=L["Preview loot"]},
            get=function(k)
                if k=="enabled" then return profile().toast end
                if k=="channel" then return channel.get() end
                return args.toastSound.get()
            end,
            set=function(k,v)
                errorMessage,failedSample=nil,nil
                if k=="enabled" then Options.Tree().args.home.args.toast.set(nil,v)
                elseif k=="channel" then channel.set(nil,v)
                else args.toastSound.set(nil,v) end
            end,
            play=function()
                if args.playSound.func() then return true end
                return false,L["Sound could not play. Check the channel and sound pack."]
            end,
            preview=showSample,reflow=reflow,
            actions={
                {title=L["Item tooltip"],run=tryPreview(args.previews.args.tooltip.func,L["The item tooltip could not open."])},
                {title=L["Icon tint"],run=tryPreview(args.previews.args.tint.func,L["The icon tint sample could not open."])},
            },
        }))
        return state.preview
    end
    local bg = color("background")
    local position = args.position.args
    local locked = position.locked
    local function editor(parent)
        state.editor=assert(lib.Call("NewAppearanceEditor",parent,{
            scope=profile, pick=true, previewColor=bg.previewColor,
            fields={color=bg,background=percent("backgroundOpacity"),text=percent("textOpacity"),
                icon=percent("iconOpacity"),scale=percent("scale"),locked={}},
            move=false, resetPosition=false,
            strings={color=bg.title,locked=locked.name,
                background=args.backgroundOpacity.name,text=args.textOpacity.name,icon=args.iconOpacity.name,
                scale=args.scale.name},
            get=function(key) assert(key=="locked"); return locked.get() end,
            set=function(key,v) assert(key=="locked"); locked.set(nil,v) end,
        }))
        return state.editor
    end
    local function message()
        return errorMessage or (state.missing and L["Play and live loot use Auction open until the sound pack is available."])
    end
    sounds()
    local function lockReason()
        if locked.get() then return L["Clear Lock position to move or reset the toast."] end
    end
    -- Both sets of controls drive the same NewMove transaction.
    local form=assert(lib.Call("NewForm",body,{
        {create=preview},
        {visible=message,create=function(parent)
            local status=assert(lib.Call("NewStatus",parent))
            return {frame=status.frame,Refresh=function(width)
                if failedSample then
                    return status.Render(width,busy and "warning" or "error",busy and L["Preview busy"] or L["Preview failed"],message(),L["Retry"],retry)
                end
                if errorMessage then return status.Render(width,"error",L["Preview failed"],message()) end
                return status.Render(width,"info",L["Missing sound pack"],message())
            end}
        end},
        {heading=L["Loot toast appearance and position"]},
        {create=editor},
        {visible=lockReason,create=function(parent)
            local status=assert(lib.Call("NewStatus",parent))
            return {frame=status.frame,Refresh=function(width)
                return status.Render(width,"warning",L["Position locked"],lockReason())
            end}
        end},
        {visible=function() return not ns.Toast.move end,disabled=lockReason,actions={
            {title=L["Reset position"],run=ns.Toast.ResetPosition},
            {title=L["Move"],run=position.move.func}}},
        {visible=function() return ns.Toast.move end,actions={
            {title=L["Cancel"],run=position.cancel.func},
            {title=L["Done"],run=position.done.func}}},
        {heading=L["Category colors and icon tint"]},
        color("endgame"),color("leveling"),percent("maskOpacity"),
    },function() if state.reflow then state.reflow() end end))
    state.form=form
    form.frame:SetPoint("TOPLEFT")
    function state.layout(width)
        state.reflow=view.Guard(view.Refresh)
        sounds()
        if owner~=profile() then draft,owner,errorMessage,failedSample=nil,profile(),nil,nil end
        local colors=draft or profile().colors
        for i,index in ipairs(order) do
            local sample,entry=samples[i],ns.Toast.DEMO[index]
            local c=entry.result.endgame and colors.endgame or colors.leveling
            sample.accent={c.r,c.g,c.b}
            sample.text=L["Sample — %s x%d"]:format(sample.title,entry.count)
            sample.subtitle=(index==2 and L["Stock incomplete"] or ns.Wording.ColoredLine(entry.result,colors,{prefix=false}))
        end
        return form.Refresh(width)
    end
    return state
end

function Options.AppearancePage()
    return function(body,width,view)
        view.OnLeave(function() ns.Toast.CancelMove() end,"move")
        view.appearance = view.appearance or build(body,view)
        return view.appearance.layout(width)
    end
end
