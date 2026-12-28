-- Bind each field before LTT constructs its control.
local _, ns = ...
local L, Options, lib = ns.L, ns.Options, ns.Libraries
local function profile() return ns.addon.db.profile end
-- The rows of one tab, and the state they share. notices also returns its sample function.
local function rows(tab)
    local args = Options.Tree().args.appearance.args
    local state = { sounds={} }
    local errorMessage, failedSample, busy
    local function errorText(message, sample, waiting)
        errorMessage, failedSample, busy = message, sample, waiting
        if state.reflow then state.reflow() end
    end
    local owner = profile()
    local function showSample()
        local ok,reason=ns.Toast.Demo(1,1)
        local known=ns.Slash.REASONS[reason]
        if ok then errorText(nil)
        else errorText(known or L["Check the display settings and try again."],true,reason=="busy") end
    end
    local function retry()
        if failedSample and owner==profile() then showSample() end
    end
    local function message()
        if owner~=profile() then owner,errorMessage,failedSample=profile(),nil,nil end
        return errorMessage or (state.missing and L["Play and live loot use Auction open until the sound pack is available."])
    end
    local statusRow={visible=message,create=function(parent,reflow)
        state.reflow=reflow
        local status=assert(lib.Call("NewStatus",parent))
        return {frame=status.frame,Refresh=function(width)
            if failedSample then
                return status.Render(width,busy and "warning" or "error",busy and L["Sample busy"] or L["Sample failed"],message(),L["Retry"],retry)
            end
            if errorMessage then return status.Render(width,"error",L["Sample failed"],message()) end
            return status.Render(width,"info",L["Missing sound pack"],message())
        end}
    end}
    if tab=="notices" then return {statusRow},showSample end
    if tab=="marks" then
        local function color(key)
            local option = args["color_"..key]
            return { kind="color", title=option.name, scope=profile, pick=true,
                get=function() return {option.get()} end,
                set=function(c)
                    local r,g,b = option.get()
                    if c[1] ~= r or c[2] ~= g or c[3] ~= b then option.set(nil,unpack(c)) end
                end }
        end
        local control = args.maskOpacity
        local examples = args.previews.args
        local example = "tooltip"
        local failed = {tooltip=L["The item tooltip could not open."],tint=L["The icon tint sample could not open."]}
        return {
            {kind="choice",title=L["Example"],choices={{id="tooltip",title=examples.tooltip.name},{id="tint",title=examples.tint.name}},
                get=function() return example end,set=function(id) example=id end},
            {actions={{title=L["Show sample"],run=function()
                local ok,shown=pcall(examples[example].func)
                errorText(not (ok and shown) and failed[example] or nil)
            end}}},statusRow,
            {heading=L["Category colors and icon tint"]},
            {description=L["Distinguish endgame materials from those used for leveling."]},
            color("endgame"),color("leveling"),
            {exact=true, kind="range", title=control.name, scope=profile, unit="%",
                min=control.min*100, max=control.max*100, step=control.step*100,
                disabled=function()
                    if control.disabled() then return L["Turn on Icon tint in Home to change strength."] end
                end,
                get=function() return math.floor(control.get()*100+0.5) end,
                set=function(n) control.set(nil,n/100) end},
        }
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
    sounds()
    -- LibThatThat draws this row again with the page, so it also reads the sounds and the profile again.
    local channel = args.toastSoundChannel
    return {{create=function(parent,reflow)
        local off=L["Loot notices are off. Turn them on in Home to change the sound."]
        state.audio=assert(lib.Call("NewSoundPicker",parent,{
            channels={{id="Master",title=channel.values.Master},{id="SFX",title=channel.values.SFX}},
            muted=function() if state.muted then return L["The selected channel is muted. Check your sound settings."] end end,
            disabled=function() if not profile().toast then return off end end,
            sounds=state.sounds, scope=profile,
            strings={channel=channel.name,sound=args.toastSound.name,muted=off,
                silent=L["Select a sound to enable Play."],play=L["Play"]},
            get=function(k)
                if k=="channel" then return channel.get() end
                return args.toastSound.get()
            end,
            set=function(k,v)
                if k=="channel" then channel.set(nil,v)
                else args.toastSound.set(nil,v) end
            end,
            play=function()
                if args.playSound.func() then return true end
                return false,L["Sound could not play. Check the channel and sound pack."]
            end,
            reflow=reflow,
        }))
        local refresh=state.audio.Refresh
        return {frame=state.audio.frame,Refresh=function(width)
            Options.window.appearance=state
            sounds()
            return refresh(width)
        end}
    end},statusRow}
end

-- KeepThat's own controls for its own toast, for a library without the Notices tab.
local function ownLook(items,sample)
    items[#items+1]={actions={{title=L["Show sample"],run=sample}}}
    local function add(field,title)
        local key="appearance.toast."..field
        local e=ns.Presentation.keys[key]
        items[#items+1]={kind="range",title=title,scope=profile,unit="%",exact=true,min=e.min,max=e.max,step=5,
            get=e.get,set=function(v) return (ns.Presentation.Set(key,v)) end}
    end
    local function background() return profile().colors.background end
    add("scale",L["Size"])
    items[#items+1]={kind="color",title=L["Background color"],scope=profile,pick=true,
        get=function() local c=background(); return {c.r,c.g,c.b} end,
        set=function(c) local b=background(); b.r,b.g,b.b=unpack(c); ns.Presentation.Refresh() end}
    add("background-opacity",L["Background opacity"])
    add("text-opacity",L["Text opacity"])
    add("icon-opacity",L["Icon opacity"])
    return items
end

local function formTab(id,title,items)
    return assert(lib.Call("NewFormPage",{id=id,title=title,scope=profile,items=items}))
end

-- Theme and Notices are the same two tabs in every addon with LibThatThat.
local function notices()
    local before,sample=rows("notices")
    local handle=ns.Toast.notices
    if handle and handle.SettingsTab then
        return assert(handle.SettingsTab({strings=L,before=before,sample=sample}))
    end
    return formTab("notices",L["Notices"],ownLook(before,sample))
end

local function tabbed()
    local tabs={notices(),formTab("marks",L["Tooltip and tint"],rows("marks")),formTab("sound",L["Sound"],rows("sound"))}
    local themes=lib.Themes()
    if themes then
        table.insert(tabs,1,themes.SettingsTab and assert(themes.SettingsTab({strings=L}))
            or formTab("theme",L["Theme"],{themes.Field()}))
    end
    return assert(lib.Call("NewTabbedPage",{id="appearance",title=L["Appearance"],group=L["Display"],
        help=L["Customize notices, item tooltips and bag marks."],scope=profile,
        tabs=tabs}))
end

-- Settings start before the toast joins shared notices, so make the tabs when the page first shows.
function Options.AppearancePage()
    local page
    return {id="appearance",title=L["Appearance"],group=L["Display"],
        help=L["Customize notices, item tooltips and bag marks."],render=function(...)
            page=page or tabbed()
            return page.render(...)
        end}
end
