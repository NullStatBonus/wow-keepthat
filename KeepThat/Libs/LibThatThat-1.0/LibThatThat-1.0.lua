local stub = _G.LibStub
if type(stub) ~= "table" or type(stub.minor) ~= "number" or not (stub.minor >= 2)
    or type(stub.GetLibrary) ~= "function" or type(stub.NewLibrary) ~= "function"
    or type(stub.libs) ~= "table" or type(stub.minors) ~= "table" then
    return nil, "LibStub 2 required"
end
local lib = stub:NewLibrary("LibThatThat-1.0", 6)
if not lib then return end

local roles = { "fill", "edge", "accent", "text", "icon" }
local function level(n)
    return type(n) == "number" and n >= 0 and n <= 1
end

local function paint(targets, background, text, icon)
    for i, role in ipairs(roles) do
        local target = targets[role]
        if target ~= nil and type(target) ~= "function" then
            if type(target) ~= "table" or type(target.SetAlpha) ~= "function"
                or (i <= 3 and (type(target.Hide) ~= "function" or type(target.Show) ~= "function")) then
                return nil, role
            end
        end
    end
    for i, role in ipairs(roles) do
        local target = targets[role]
        if target then
            local alpha = i <= 3 and background or i == 4 and text or icon
            if type(target) == "function" then
                if target(alpha, i <= 3 and alpha > 0) == false then return nil, role end
            elseif i > 3 then
                target:SetAlpha(alpha)
            elseif alpha == 0 then
                target:Hide()
            else
                target:SetAlpha(alpha)
                target:Show()
            end
        end
    end
    return true
end

function lib.ApplySurface(targets, background, text, icon)
    if type(targets) ~= "table" or not (level(background) and level(text) and level(icon)) then
        return nil, "surface"
    end
    local ok, result, reason = pcall(paint, targets, background, text, icon)
    if not ok then return nil, result end
    return result, reason
end

local function invoke(fn, ...)
    local ok, result = pcall(fn, ...)
    if not ok then return nil, result or "callback" end
    if result == false then return nil, "rejected" end
    return true, result
end

function lib.NewMove(host)
    for _, key in ipairs({"owner", "locked", "preview", "stop", "candidate", "commit", "apply", "finish"}) do
        if type(host) ~= "table" or type(host[key]) ~= "function" then return nil, key end
    end
    local active, owner, busy
    local move = {}

    local function eligible(expected)
        local token = host.owner()
        if token == nil or token == false or (expected ~= nil and not rawequal(expected, token)) then
            return nil, "owner"
        end
        if host.locked() ~= false then return nil, "locked" end
        return token
    end

    local function save()
        local point = host.candidate()
        if not point then return false end
        if not eligible(owner) then return false end
        return host.commit(point, owner)
    end

    -- Keep transitions closed through every callback, including Hide during finish.
    local function close(confirm, failure)
        local ok, reason = invoke(host.stop)
        if not ok then failure = failure or reason end
        if confirm and not failure then
            ok, reason = invoke(save)
            if not ok then failure = reason end
        end
        active, owner = nil, nil
        ok, reason = invoke(host.apply)
        if not ok then failure = failure or reason end
        ok, reason = invoke(host.finish, confirm and not failure)
        if not ok then failure = failure or reason end
        busy = false
        if failure then return nil, failure end
        return true
    end

    function move.Begin()
        if busy then return nil, "busy" end
        busy = true
        local ok, token, why = pcall(eligible, owner)
        if not ok or not token then
            local reason = why or token or "owner"
            if active then return close(false, reason) end
            busy = false
            return nil, reason
        end
        if not active then
            active, owner = {}, token
            local started, err = invoke(host.preview, active)
            if not started then return close(false, err) end
        end
        busy = false
        return active
    end

    local function complete(session, confirm)
        if busy or not active or not rawequal(session, active) then return nil, "inactive" end
        busy = true
        return close(confirm)
    end

    function move.Done(session) return complete(session, true) end
    function move.Cancel(session) return complete(session, false) end
    return move
end

-- The host supplies its existing AceGUI and retains one controller per copy slot.
-- No GUI lookup, report generation or fallback output at library load time.
function lib.NewCopyWindow(gui)
    if type(gui) ~= "table" or type(gui.Create) ~= "function" or type(gui.Release) ~= "function" then
        return nil, "AceGUI"
    end
    local active, busy
    local copy = {}

    local function release(view)
        active = nil -- AceGUI:Release hides the frame, which fires OnClose again.
        local failure
        local function attempt(fn, ...)
            local ok, err = pcall(fn, ...)
            if not ok then failure = failure or err or "cleanup" end
        end
        for event, original in pairs(view.scripts) do
            attempt(view.edit.SetScript, view.edit, event, original or nil)
        end
        if view.box then
            attempt(view.box.SetText, view.box, "")
            -- AddChild inserts before layout. A failed layout can still own the box.
            local children = view.frame.children or {}
            if children[1] ~= view.box then attempt(gui.Release, gui, view.box) end
        end
        if view.frame then attempt(gui.Release, gui, view.frame) end
        if failure then return nil, failure end
        return true
    end

    function copy.Close()
        if busy then return nil, "busy" end
        if not active then return true end
        busy = true
        local ok, err = release(active)
        busy = false
        return ok, err
    end

    local function open(view, kind, title, text, hint)
        local quick = kind == "quick"
        local frame = assert(gui:Create("Frame"), "Frame")
        view.frame = frame
        frame:SetTitle(title)
        frame:SetStatusText(hint)
        frame:SetWidth(quick and 440 or 640)
        frame:SetHeight(quick and 200 or 460)
        frame:SetLayout("Fill")
        local function close()
            if active == view then copy.Close() end
        end
        frame:SetCallback("OnClose", close)

        local box = assert(gui:Create(quick and "EditBox" or "MultiLineEditBox"), "copy box")
        view.box = box
        box:SetLabel("")
        box:DisableButton(true)
        box:SetMaxLetters(0)
        box:SetText(text)
        assert(box:GetText() == text, "incomplete text")
        frame:AddChild(box)

        -- Ace's two edit widgets have different field names. Lease their scripts
        -- instead of permanent hooks so reused widgets never keep host data.
        local edit = assert(box.editBox or box.editbox, "edit control")
        view.edit = edit
        local function bind(event, fn)
            view.scripts[event] = edit:GetScript(event) or false
            edit:SetScript(event, fn)
        end
        bind("OnEscapePressed", close)
        if quick then bind("OnEnterPressed", close) end
        local function restore()
            if box:GetText() == text then return true end
            box:SetText(text)
            box:HighlightText()
            return box:GetText() == text
        end
        bind("OnTextChanged", function()
            if active ~= view or busy then return end
            busy = true
            local ok, restored = pcall(restore)
            busy = false
            if not ok or not restored then copy.Close() end
        end)
        box:SetFocus()
        box:HighlightText()
    end

    function copy.Show(kind, title, text, hint)
        if busy then return nil, "busy" end
        if kind ~= "diagnostics" and kind ~= "export" and kind ~= "quick" then return nil, "kind" end
        if type(title) ~= "string" or not title:find("%S") or title:find("%z")
            or type(hint) ~= "string" or not hint:find("%S") or hint:find("%z")
            or type(text) ~= "string" or text:find("%z")
            or (kind == "quick" and text:find("[\r\n]")) then return nil, "content" end
        local closed, reason = copy.Close()
        if not closed then return nil, reason end
        busy = true
        active = {scripts = {}}
        local ok, err = pcall(open, active, kind, title, text, hint)
        if not ok then release(active) end
        busy = false
        if not ok then return nil, err or "open" end
        return true
    end
    return copy
end

-- The caller owns the parent, localized strings, profile and lifetime.
local function label(frame, font, text, x, y, width)
    local region = frame:CreateFontString(nil, "OVERLAY", font)
    region:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
    region:SetWidth(width)
    region:SetJustifyH("LEFT")
    region:SetWordWrap(true)
    region:SetText(text)
    return region
end

local function color(frame, r, g, b, alpha)
    local region = frame:CreateTexture(nil, "BACKGROUND")
    region:SetColorTexture(r, g, b, alpha)
    region:SetAllPoints(frame)
    return region
end

local function stripe(frame)
    local region = frame:CreateTexture(nil, "ARTWORK")
    region:SetColorTexture(0.95, 0.75, 0.35, 1)
    region:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -4)
    region:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 4)
    region:SetWidth(3)
    return region
end

local function validText(s)
    return type(s) == "string" and s:find("%S") and not s:find("%z")
end

local function atLeast(w, minimum)
    return type(w) == "number" and w >= minimum and w < math.huge
end

-- IDs are stable host keys. Selection is always read back after the host acts.
local function buttons(parent, width, entries, read, choose, cards)
    local group = {buttons={}, height=0}
    function group.Refresh()
        local selected = read()
        for id, button in pairs(group.buttons) do
            button.mark:SetShown(id == selected)
            button.selected:SetShown(id == selected)
            button.title:SetTextColor(1, id == selected and 0.87 or 1, id == selected and 0.60 or 1)
        end
    end
    for _, entry in ipairs(entries) do
        local id = entry.id
        local button = CreateFrame("Button", nil, parent)
        group.buttons[id] = button
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -group.height)
        button:SetWidth(width)
        color(button, 0.10, 0.10, 0.12, 1)
        button.selected = color(button, 0.30, 0.22, 0.12, 1)
        button.selected:SetDrawLayer("BORDER")
        button.mark = stripe(button)
        button:SetHighlightTexture("Interface/Buttons/UI-Listbox-Highlight2", "ADD")
        button.title = label(button, "GameFontNormal", entry.title, 12, 10, width-24)
        local height = button.title:GetStringHeight()+20
        if cards then
            button.description = label(button, "GameFontHighlightSmall", entry.description, 12, height-2, width-24)
            height = math.max(68, height+button.description:GetStringHeight()+12)
        end
        button:SetHeight(height)
        group.height = group.height+height+8
        button:SetScript("OnClick", function()
            local ok, err = pcall(choose, id)
            group.Refresh()
            if not ok then error(err, 0) end
        end)
    end
    group.Refresh()
    return group
end

local function entriesValid(entries, field)
    if type(entries) ~= "table" or #entries == 0 then return false end
    local seen = {}
    for i = 1, #entries do
        local item = entries[i]
        if type(item) ~= "table" or not validText(item.id) or seen[item.id]
            or not validText(item.title) or (field and not validText(item[field])) then return false end
        seen[item.id] = true
    end
    return true
end

function lib.NewChoices(parent, width, entries, read, choose)
    if not parent or not atLeast(width, 120) or not entriesValid(entries, "description")
        or type(read) ~= "function" or type(choose) ~= "function" then return nil, "choices" end
    return buttons(parent, width, entries, read, choose, true)
end

local function orderedPages(pages)
    local ordered, reserved = {}, {}
    for _,page in ipairs(pages) do
        local id = page.id
        if id=="home" or id=="advanced" or id=="profiles" or id=="about" then
            reserved[id] = page
        else
            ordered[#ordered+1] = page
        end
    end
    if reserved.home then table.insert(ordered,1,reserved.home) end
    local firstAddon = #ordered+1
    for _,id in ipairs({"advanced","profiles","about"}) do
        if reserved[id] then ordered[#ordered+1] = reserved[id] end
    end
    return ordered,firstAddon,reserved
end

function lib.NewSettings(parent, width, pages)
    if not parent or not atLeast(width, 400) or not entriesValid(pages, "scope") then
        return nil, "settings"
    end
    pages = orderedPages(pages)
    local view = {content={}, width=width-192}
    local panes, current = {}, pages[1].id
    local nav = CreateFrame("Frame", nil, parent)
    nav:SetPoint("TOPLEFT")
    nav:SetPoint("BOTTOMLEFT")
    nav:SetWidth(160)
    color(nav, 0.06, 0.06, 0.08, 1)
    for _, page in ipairs(pages) do
        local pane = CreateFrame("Frame", nil, parent)
        panes[page.id] = pane
        pane:SetPoint("TOPLEFT", parent, "TOPLEFT", 168, 0)
        pane:SetPoint("BOTTOMRIGHT")
        color(pane, 0, 0, 0, 0.8)
        local title = label(pane, "GameFontHighlightLarge", page.title, 12, 12, view.width)
        local y = 20+title:GetStringHeight()
        local scope = label(pane, "GameFontHighlightSmall", page.scope, 12, y, view.width)
        local content = CreateFrame("Frame", nil, pane)
        content:SetPoint("TOPLEFT", pane, "TOPLEFT", 12, -y-scope:GetStringHeight()-12)
        content:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -12, 12)
        view.content[page.id] = content
        pane:SetShown(page.id == current)
    end
    function view.Select(id)
        if not panes[id] then return nil, "page" end
        current = id
        for key, pane in pairs(panes) do pane:SetShown(key == id) end
        view.tree.Refresh()
        return true
    end
    view.tree = buttons(nav, 160, pages, function() return current end, view.Select, false)
    return view
end

-- Allocate one stack per host anchor. Render snapshots, never schedule expiry here.
function lib.NewToastStack(parent, width, capacity)
    if not parent or not atLeast(width, 120) or not atLeast(capacity, 1)
        or capacity%1 ~= 0 then return nil, "stack" end
    local stack = {rows={}, height=0}
    local function create(index)
        local frame = CreateFrame("Frame", nil, parent)
        frame:SetWidth(width)
        if index == 1 then frame:SetPoint("TOPLEFT")
        else frame:SetPoint("TOPLEFT", stack.rows[index-1], "BOTTOMLEFT", 0, -8) end
        frame.fill = color(frame, 0, 0, 0, 1)
        frame.accent = stripe(frame)
        frame.icon = frame:CreateTexture(nil, "ARTWORK")
        frame.icon:SetPoint("LEFT", frame, "LEFT", 8, 0)
        frame.icon:SetSize(28, 28)
        frame.message = label(frame, "GameFontHighlight", "", 8, 8, width-16)
        frame.targets = {fill=frame.fill, text=frame.message, icon=frame.icon}
        stack.rows[index] = frame
        return frame
    end
    function stack.SetWidth(w)
        if not atLeast(w,120) then return nil,"width" end
        width=w
        for _,row in ipairs(stack.rows) do row:SetWidth(w) end
        return true
    end
    function stack.Render(items, background, text, icon)
        if type(items) ~= "table" or #items > capacity or not (level(background) and level(text)
            and level(icon)) then return nil, "stack" end
        for i = 1, #items do
            local item = items[i]
            if type(item) ~= "table" or not validText(item.text)
                or (item.icon ~= nil and not validText(item.icon) and not atLeast(item.icon, 1))
                or (item.accent ~= nil and (type(item.accent) ~= "table"
                    or not level(item.accent[1]) or not level(item.accent[2])
                    or not level(item.accent[3]))) then return nil, "item" end
        end
        local height = 0
        for i, item in ipairs(items) do
            local row = stack.rows[i] or create(i)
            row.icon:SetTexture(item.icon)
            row.icon:SetShown(item.icon ~= nil)
            row.accent:Hide()
            row.targets.accent = nil
            if item.accent then
                row.accent:SetColorTexture(item.accent[1], item.accent[2], item.accent[3], 1)
                row.targets.accent = row.accent
            end
            local x = item.icon and 44 or 8
            row.message:ClearAllPoints()
            row.message:SetPoint("TOPLEFT", row, "TOPLEFT", x, -8)
            row.message:SetWidth(width-x-8)
            row.message:SetText(item.text)
            local h = math.max(item.icon and 44 or 32, row.message:GetStringHeight()+16)
            row:SetHeight(h)
            local ok, reason = lib.ApplySurface(row.targets, background, text, icon)
            if not ok then return nil, reason end
            row:Show()
            height = height+h+(i > 1 and 8 or 0)
        end
        for i = #items+1, #stack.rows do
            local row = stack.rows[i]
            row:Hide()
            row.message:SetText("")
            row.icon:SetTexture(nil)
        end
        stack.height = height
        return true
    end
    return stack
end

-- Read LibStub afresh on every About refresh and export. Embedded metadata
-- belongs to the requesting addon, never to the winning library table.
function lib.LibraryVersions(pins)
    if type(pins) ~= "table" or #pins == 0 then return nil, "pins" end
    local rows, seen = {}, {}
    for i = 1, #pins do
        local pin = pins[i]
        if type(pin) ~= "table" or not validText(pin.major) or seen[pin.major]
            or not atLeast(pin.minor, 0) or pin.minor%1 ~= 0
            or pin.major:find("%s")
            or (pin.revision ~= nil and (type(pin.revision) ~= "string" or #pin.revision ~= 40
                or not pin.revision:match("^%x+$")))
            or (pin.sha256 ~= nil and (type(pin.sha256) ~= "string" or #pin.sha256 ~= 64
                or not pin.sha256:match("^%x+$"))) then return nil, "pin" end
        seen[pin.major] = true
        local _, active = stub:GetLibrary(pin.major, true)
        local status = "missing"
        if type(active) == "number" then
            status = active == pin.minor and "matching" or active > pin.minor and "newer" or "older"
        end
        rows[i] = {major=pin.major, embedded=pin.minor, active=active, status=status,
            revision=pin.revision, sha256=pin.sha256}
    end
    return rows
end

function lib.VersionReport(pins)
    local rows, reason = lib.LibraryVersions(pins)
    if not rows then return nil, reason end
    local lines = {}
    for i, row in ipairs(rows) do
        lines[i] = ("%s embedded=%d active=%s status=%s source=%s sha256=%s"):format(
            row.major, row.embedded, row.active or "-", row.status,
            row.revision or "unknown", row.sha256 or "unknown")
    end
    return table.concat(lines, "\n")
end

-- First pin stays visible. Hosts provide localized labels for the expandable list.
function lib.NewAbout(parent, width, pins, strings)
    if not parent or not atLeast(width, 180) or type(strings) ~= "table"
        or not lib.LibraryVersions(pins) then return nil, "about" end
    for _, key in ipairs({"libraries", "embedded", "active", "missing", "older", "newer", "matching"}) do
        if not validText(strings[key]) then return nil, key end
    end
    local title = label(parent, "GameFontHighlight", "", 0, 0, width)
    local toggle = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    toggle:SetWidth(width)
    toggle:SetHeight(26)
    local detail = label(parent, "GameFontHighlightSmall", "", 0, 0, width)
    local expanded = false
    local view = {toggle=toggle, title=title, detail=detail}
    function view.Refresh()
        local rows, reason = lib.LibraryVersions(pins)
        if not rows then return nil, reason end
        local lines = {}
        for i, row in ipairs(rows) do
            local value = row.major.."  "..strings.embedded.." "..row.embedded
                .."  "..strings.active.." "..(row.active or "—").."  "..strings[row.status]
            if i == 1 then title:SetText(value)
            else lines[#lines+1] = value end
            if row.revision then lines[#lines+1] = row.major.." @ "..row.revision:sub(1, 12) end
        end
        local y = title:GetStringHeight()+8
        toggle:ClearAllPoints()
        toggle:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
        toggle:SetText((expanded and "− " or "+ ")..strings.libraries)
        detail:ClearAllPoints()
        detail:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y-34)
        detail:SetText(table.concat(lines, "\n"))
        detail:SetShown(expanded)
        view.height = y+34+(expanded and detail:GetStringHeight() or 0)
        return true
    end
    toggle:SetScript("OnClick", function() expanded = not expanded; view.Refresh() end)
    view.Refresh()
    return view
end

-- Bind host-owned preview, movement and reset handlers without owning policy.
local function checkActions(width, actions)
    if not atLeast(width, 96) or type(actions) ~= "table" or #actions < 1
        or width < 96*#actions-8 then return nil, "actions" end
    if not entriesValid(actions) then return nil, "action" end
    for _, action in ipairs(actions) do
        if type(action.run) ~= "function" then return nil, "action" end
    end
    return true
end

function lib.NewActions(parent, width, actions)
    if not parent then return nil, "actions" end
    local ok, reason = checkActions(width, actions)
    if not ok then return nil, reason end
    local result = {buttons={}, height=28}
    local step = (width+8)/#actions
    for i, action in ipairs(actions) do
        local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        button:SetPoint("TOPLEFT", parent, "TOPLEFT", (i-1)*step, 0)
        button:SetSize(step-8, result.height)
        button:SetText(action.title)
        button:SetScript("OnClick", action.run)
        result.buttons[action.id] = button
    end
    return result
end

-- The host owns page changes and confirms actions after they succeed.
local anchors = {
    LEFT={"RIGHT", -12, 0}, RIGHT={"LEFT", 12, 0},
    TOP={"BOTTOM", 0, 12}, BOTTOM={"TOP", 0, -12},
}
function lib.NewTutorial(parent, width, steps, strings, onStep, onClose)
    if not parent or not atLeast(width, 300) or type(steps) ~= "table" or #steps == 0
        or type(strings) ~= "table" or (onStep ~= nil and type(onStep) ~= "function")
        or (onClose ~= nil and type(onClose) ~= "function") then return nil, "tutorial" end
    for _, key in ipairs({"back", "skip", "next", "finish"}) do
        if not validText(strings[key]) then return nil, key end
    end
    local ids = {}
    for i = 1, #steps do
        local s = steps[i]
        if type(s) ~= "table" or not validText(s.id) or ids[s.id]
            or type(s.target) ~= "table" or type(s.target.GetPoint) ~= "function"
            or (s.side ~= nil and not anchors[s.side]) or not validText(s.title) or not validText(s.text)
            or (s.action ~= nil and type(s.action) ~= "boolean") then return nil, "step" end
        ids[s.id] = true
    end

    local tip = CreateFrame("Frame", nil, parent)
    tip:Hide()
    tip:SetFrameStrata("DIALOG")
    tip:SetClampedToScreen(true)
    tip:EnableMouse(true)
    tip:SetWidth(width)
    color(tip, .045, .065, .09, .98)
    stripe(tip)
    local title = label(tip, "GameFontNormal", "", 14, 12, width-28)
    local body = label(tip, "GameFontHighlight", "", 14, 0, width-28)
    local footer = CreateFrame("Frame", nil, tip)
    footer:SetPoint("BOTTOMLEFT", tip, "BOTTOMLEFT", 10, 10)
    footer:SetSize(width-20, 28)
    -- A mouse-transparent outline follows the target without changing its scripts.
    local outline = CreateFrame("Frame", nil, tip)
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local edge = outline:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(.95, .75, .35, 1)
        if side == "TOP" or side == "BOTTOM" then
            edge:SetPoint(side.."LEFT", outline, side.."LEFT")
            edge:SetPoint(side.."RIGHT", outline, side.."RIGHT")
            edge:SetHeight(2)
        else
            edge:SetPoint("TOP"..side, outline, "TOP"..side)
            edge:SetPoint("BOTTOM"..side, outline, "BOTTOM"..side)
            edge:SetWidth(2)
        end
    end
    local tour, current = {frame=tip}, nil
    local function detach()
        tip:Hide()
        tip:ClearAllPoints()
        outline:ClearAllPoints()
    end
    local function close(done)
        if not current then return false end
        local id = steps[current].id
        current = nil
        detach()
        if onClose then onClose(done, id) end
        return true
    end
    local function show(i)
        if i > #steps then return close(true) end
        local s = steps[i]
        current = i
        detach()
        if onStep then onStep(s.id, i) end
        if current ~= i then return false end
        outline:SetPoint("TOPLEFT", s.target, "TOPLEFT", -5, 5)
        outline:SetPoint("BOTTOMRIGHT", s.target, "BOTTOMRIGHT", 5, -5)
        local side = s.side or "BOTTOM"
        local a = anchors[side]
        tip:SetPoint(a[1], s.target, side, a[2], a[3])
        title:SetText(i.." / "..#steps.."   "..s.title)
        local y = 20+title:GetStringHeight()
        body:ClearAllPoints()
        body:SetPoint("TOPLEFT", tip, "TOPLEFT", 14, -y)
        body:SetText(s.text)
        tip:SetHeight(y+body:GetStringHeight()+50)
        tour.buttons.back:SetShown(i > 1)
        tour.buttons.next:SetShown(not s.action)
        tour.buttons.next:SetText(i == #steps and strings.finish or strings.next)
        tip:Show()
        return true
    end
    function tour.Start() return show(1) end
    function tour.Back() return current and current > 1 and show(current-1) or false end
    function tour.Skip() return close(false) end
    function tour.Next()
        return current and not steps[current].action and show(current+1) or false
    end
    function tour.Advance(id)
        local s = current and steps[current]
        return s and s.id == id and show(current+1) or false
    end
    tour.buttons = lib.NewActions(footer, width-20, {
        {id="skip", title=strings.skip, run=tour.Skip},
        {id="back", title=strings.back, run=tour.Back},
        {id="next", title=strings.next, run=tour.Next},
    }).buttons
    return tour
end

-- Coordinates and sizes are in the host's effective scale. Only windows
-- registered on the same Blizzard frame share space.
local function dock(group)
    local host = group.host
    local left, right, top = host:GetLeft(), host:GetRight(), host:GetTop()
    local screenRight, screenTop = UIParent:GetRight(), UIParent:GetTop()
    if not left or not right or not top or not screenRight or not screenTop then
        for _, v in ipairs(group) do
            v.side, v.index = nil, nil
            v.frame:Hide()
        end
        return
    end
    local scale = UIParent:GetEffectiveScale()/host:GetEffectiveScale()
    local width, height = screenRight*scale, screenTop*scale
    local space = {RIGHT=math.min(width,width-right), LEFT=math.min(width,left)}
    local room, count, overflow = {RIGHT=space.RIGHT, LEFT=space.LEFT}, 0, false
    local limit = math.min(host:GetHeight(), height)
    local first, selected
    for _, v in ipairs(group) do
        v.side = nil
        local need = v.width+6
        if not v.closed and v.fit(limit) and need <= math.max(space.RIGHT, space.LEFT) then
            count = count+1
            first = first or v
            if v == group.selected then selected = v end
            v.index = count
            local side = room.RIGHT >= need and "RIGHT" or "LEFT"
            if room[side] < need then
                overflow = true
            else
                v.side = side
                v.offset = space[side]-room[side]+6
                room[side] = room[side]-need
            end
        else
            v.index = nil
        end
    end
    group.selected = selected or first
    for _, v in ipairs(group) do
        if overflow then
            v.side = nil
            if v == group.selected then
                v.side = space.RIGHT >= v.width+6 and "RIGHT" or "LEFT"
                v.offset = 6
                v.cycle:SetText(v.index.."/"..count.." >")
            end
        end
        v.cycle:SetShown(overflow and v.side ~= nil)
        v.title:SetWidth(v.titleWidth-(overflow and 64 or 0))
        local f = v.frame
        if v.side then
            local r = v.side == "RIGHT"
            local dy = math.min(height, math.max(v.height, top))-top
            local dx = r and (v.offset+math.max(0,-right)) or (-v.offset-math.max(0,left-width))
            f:ClearAllPoints()
            f:SetPoint(r and "TOPLEFT" or "TOPRIGHT", host, r and "TOPRIGHT" or "TOPLEFT",
                dx, dy)
            f:Show()
        else
            f:Hide()
        end
    end
end

local function companionGroup(host)
    lib._companions = lib._companions or {}
    local group = lib._companions[host]
    if group then return group end
    group = {host=host}
    lib._companions[host] = group
    local function refresh() dock(group) end
    -- Two opposite spans change size on movement or resolution changes.
    host:HookScript("OnSizeChanged", refresh)
    host:HookScript("OnShow", function()
        for _, v in ipairs(group) do v.closed = false end
        refresh()
    end)
    for _, pair in ipairs({{"TOPLEFT","BOTTOMRIGHT"}, {"BOTTOMRIGHT","TOPLEFT"}}) do
        local span = CreateFrame("Frame", nil, host)
        span:SetPoint(pair[1], UIParent, pair[1])
        span:SetPoint(pair[2], host, pair[2])
        span:SetScript("OnSizeChanged", refresh)
    end
    return group
end

local function companionButton(frame, title, width, x, y, run)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetPoint("TOPRIGHT", frame, "TOPRIGHT", x, -y)
    b:SetSize(width, 24)
    b:SetText(title)
    b:SetScript("OnClick", run)
    return b
end

local function closeButton(frame, view, inset)
    local button = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    button:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -inset)
    button:SetScript("OnClick", function() view.Close() end)
    button:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(CLOSE)
        GameTooltip:Show()
    end)
    local function dismiss(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    button:HookScript("OnLeave", dismiss)
    button:HookScript("OnHide", dismiss)
    return button
end

function lib.NewCompanionWindow(host, options)
    if type(host) ~= "table" or type(host.HookScript) ~= "function" or type(host.GetLeft) ~= "function"
        or type(host.GetHeight) ~= "function" or type(host.GetRight) ~= "function" or type(host.GetTop) ~= "function"
        or type(host.GetEffectiveScale) ~= "function" or type(options) ~= "table"
        or not validText(options.title) or not atLeast(options.width, 320)
        or not atLeast(options.height, 120) then return nil, "window" end
    local width, height = options.width, options.height
    local inner, y, bottom = width-24, 44, height-12
    local tabs, settings = options.tabs, options.settings
    if (options.scroll ~= nil and type(options.scroll) ~= "boolean")
        or (options.status ~= nil and type(options.status) ~= "boolean") then return nil, "window" end
    if options.scrollStep ~= nil and (not options.scroll or not atLeast(options.scrollStep, 1)) then
        return nil, "scrollStep"
    end
    if options.background ~= nil and not level(options.background) then return nil, "background" end
    if settings ~= nil and (type(settings) ~= "table" or not validText(settings.title)
        or type(settings.run) ~= "function") then return nil, "settings" end
    if tabs ~= nil then
        if not entriesValid(tabs) or inner < 96*#tabs-8
            or type(options.onTab) ~= "function" then return nil, "tabs" end
        y = y+36
    end
    if options.actions ~= nil then
        if not checkActions(inner, options.actions) then return nil, "actions" end
        bottom = bottom-36
    end
    if options.detailHeight ~= nil then
        if not atLeast(options.detailHeight, 1) then return nil, "detail" end
        bottom = bottom-options.detailHeight-8
    end
    if options.onPage ~= nil and type(options.onPage) ~= "function" then return nil, "page" end
    if options.status or options.onPage then bottom = bottom-32 end
    if bottom-y < 48 then return nil, "height" end

    local group = companionGroup(host)
    local f = CreateFrame("Frame", nil, host)
    f:Hide()
    f:SetSize(width, height)
    f:SetFrameStrata("HIGH")
    f:EnableMouse(true)
    local view = {frame=f, width=width, height=height}
    local bg = color(f, .06, .08, .11, 1)
    local edge = stripe(f)
    function view.SetBackground(alpha)
        return lib.ApplySurface({fill=bg, accent=edge}, alpha, 1, 1)
    end
    view.SetBackground(options.background or .96)
    function view.Refresh() dock(group) end
    function view.Close() view.closed=true; dock(group) end
    function view.Open() view.closed=false; group.selected=view; dock(group) end
    view.close = closeButton(f, view, 4)
    if settings then
        view.settings = companionButton(f, settings.title, 88, -38, 8, settings.run)
    end
    local right = settings and 130 or 38
    view.titleWidth = width-right-12
    view.title = label(f, "GameFontNormalLarge", options.title, 12, 12, view.titleWidth)
    view.title:SetWordWrap(false)
    view.cycle = companionButton(f, "", 60, -right, 8, function()
        local nextView
        for _, other in ipairs(group) do
            if other.index then
                nextView = nextView or other
                if other.index > view.index then nextView=other; break end
            end
        end
        if nextView then nextView.Open() end
    end)

    local function region(top, h)
        local pane = CreateFrame("Frame", nil, f)
        pane:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -top)
        pane:SetSize(inner, h)
        return pane
    end
    if tabs then
        local actions = {}
        for i, tab in ipairs(tabs) do
            local id = tab.id
            actions[i] = {id=id, title=tab.title, run=function() view.Select(id) end}
        end
        view.tabs = lib.NewActions(region(40, 28), inner, actions).buttons
        for _, button in pairs(view.tabs) do button.mark = stripe(button) end
        local function selectTab(id)
            view.tab = id
            for key, button in pairs(view.tabs) do button.mark:SetShown(key == id) end
        end
        selectTab(tabs[1].id)
        function view.Select(id)
            if not view.tabs[id] or id == view.tab then return false end
            selectTab(id)
            if view.scroll then view.scroll:SetVerticalScroll(0) end
            options.onTab(id)
            return true
        end
    end
    if options.scroll then
        local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -y)
        scroll:SetSize(inner-26, bottom-y)
        if options.scrollStep then scroll.scrollStep = options.scrollStep end
        view.scroll = scroll
        view.content = CreateFrame("Frame", nil, scroll)
        view.content:SetSize(inner-26, bottom-y)
        scroll:SetScrollChild(view.content)
    else
        view.content = region(y, bottom-y)
    end
    -- Keep the footer outside the scrolling child. Only the list loses height.
    local fixed = height-(bottom-y)
    local function restore(offset)
        local range = math.max(0, view.content:GetHeight()-view.scroll:GetHeight())
        view.scroll:SetVerticalScroll(math.min(offset, range))
    end
    if view.scroll then
        function view.SetContentHeight(h)
            if not atLeast(h, 0) then return false end
            local offset = view.scroll:GetVerticalScroll()
            view.content:SetHeight(math.max(1, h))
            restore(offset)
            return true
        end
    end
    function view.fit(limit)
        local h = math.min(height, limit)
        if h-fixed < 48 then return false end
        if h ~= view.height then
            local offset = view.scroll and view.scroll:GetVerticalScroll()
            view.height = h
            f:SetHeight(h)
            local body = view.scroll or view.content
            body:SetHeight(h-fixed)
            if view.scroll then restore(offset) end
        end
        return true
    end

    local footer = CreateFrame("Frame", nil, f)
    footer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT")
    footer:SetSize(width, height-bottom)
    local row = 0
    if options.detailHeight then
        view.detail = CreateFrame("Frame", nil, footer)
        view.detail:SetPoint("TOPLEFT", footer, "TOPLEFT", 12, -8)
        view.detail:SetSize(inner, options.detailHeight)
        row = 8+options.detailHeight
    end
    if options.status then
        view.status = label(footer, "GameFontHighlightSmall", "", 12, row+12,
            inner-(options.onPage and 132 or 0))
        view.status:SetWordWrap(false)
    end
    if options.onPage then
        local function turn(delta)
            if not view.SetPages(view.page+delta, view.pages) then return end
            if view.scroll then view.scroll:SetVerticalScroll(0) end
            options.onPage(view.page)
        end
        view.previous = companionButton(footer, "<", 28, -104, row+8, function() turn(-1) end)
        view.next = companionButton(footer, ">", 28, -12, row+8, function() turn(1) end)
        local counter = label(footer, "GameFontHighlightSmall", "", width-104, row+13, 64)
        counter:SetJustifyH("CENTER")
        function view.SetPages(page, pages)
            if not atLeast(page, 1) or page%1 ~= 0 or not atLeast(pages, page)
                or pages%1 ~= 0 then return false end
            view.page, view.pages = page, pages
            counter:SetText(page.." / "..pages)
            view.previous:SetEnabled(page > 1)
            view.next:SetEnabled(page < pages)
            return true
        end
        view.SetPages(1, 1)
    end
    if options.actions then
        local bar = CreateFrame("Frame", nil, footer)
        bar:SetPoint("BOTTOMLEFT", footer, "BOTTOMLEFT", 12, 12)
        bar:SetSize(inner, 28)
        view.actions = lib.NewActions(bar, inner, options.actions).buttons
    end
    group[#group+1] = view
    dock(group)
    return view
end

-- Only decorate regions created for the participating host.
local gold = {0.96, 0.76, 0.39}
local cream = {1, 0.94, 0.81}
local function rule(parent, x, y, width, height)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    line:SetSize(width, height)
    line:SetColorTexture(.55, .41, .21, .6)
    return line
end

function lib.NewPanel(parent, rgb)
    rgb = rgb or {.055, .059, .067}
    if not parent or type(rgb) ~= "table" or not level(rgb[1]) or not level(rgb[2])
        or not level(rgb[3]) then return nil, "panel" end
    local frame = CreateFrame("Frame", nil, parent)
    local fill = color(frame, rgb[1], rgb[2], rgb[3], 1)
    local edges = {}
    for i, point in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local line = frame:CreateTexture(nil, "BORDER")
        line:SetColorTexture(.53,.41,.24,.85)
        if i <= 2 then
            line:SetPoint(point.."LEFT")
            line:SetPoint(point.."RIGHT")
            line:SetHeight(1)
        else
            line:SetPoint("TOP"..point)
            line:SetPoint("BOTTOM"..point)
            line:SetWidth(1)
        end
        edges[i] = line
    end
    return frame, {fill=fill, edge=function(alpha, visible)
        for _, edge in ipairs(edges) do
            edge:SetAlpha(alpha)
            edge:SetShown(visible)
        end
    end}
end

local function place(frame, parent, x, y, w, h)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    frame:SetSize(w, h)
end

local function action(parent, title, run)
    local b = CreateFrame("Button", nil, parent)
    b.title = label(b,"GameFontHighlight",title,12,0,100)
    b.title:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-10,0)
    b.title:SetWidth(0)
    b.fill = color(b,.18,.14,.08,.8)
    b.mark = stripe(b)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b:SetScript("OnClick",run)
    function b:Update(selected, disabled)
        self:SetEnabled(not disabled)
        self.mark:SetShown(selected)
        self.fill:SetAlpha(selected and 1 or .32)
        self.title:SetTextColor(unpack(selected and gold or cream))
        self:SetAlpha(disabled and .48 or 1)
    end
    b:Update(false,false)
    return b
end

-- read(id) returns selected, disabled. The host owns all changes.
function lib.NewChoiceCards(parent, entries, read, choose, multiple)
    if not parent or not entriesValid(entries,"description") or type(read)~="function"
        or type(choose)~="function" then return nil, "cards" end
    local deck = {frame=CreateFrame("Frame",nil,parent), buttons={}}
    for i, item in ipairs(entries) do
        local b = action(deck.frame,"",function()
            local on, disabled = read(item.id)
            if not disabled and (multiple or not on) then choose(item.id, not on) end
        end)
        b.title:ClearAllPoints()
        b.title:SetPoint("TOPLEFT",14,-12)
        b.help = label(b,"GameFontHighlightSmall",item.description,14,36,100)
        b.help:SetTextColor(.78,.76,.7)
        deck.buttons[i] = b
    end
    function deck.Refresh(width)
        local columns = width >= 164 * #entries and #entries or 1
        local w = (width+8)/columns-8
        local height = 66
        for i,b in ipairs(deck.buttons) do
            local on, disabled = read(entries[i].id)
            b:Update(on,disabled)
            local marker = multiple and (on and "[x]" or "[ ]") or (on and "(*)" or "( )")
            b.title:SetWidth(w-26)
            b.title:SetText(marker.."  "..entries[i].title)
            local top = 20+b.title:GetStringHeight()
            b.help:SetWidth(w-26)
            b.help:ClearAllPoints()
            b.help:SetPoint("TOPLEFT",14,-top)
            height = math.max(height,top+b.help:GetStringHeight()+14)
        end
        for i,b in ipairs(deck.buttons) do
            place(b,deck.frame,((i-1)%columns)*(w+8),math.floor((i-1)/columns)*(height+8),w,height)
        end
        local total = (#entries/columns)*(height+8)-8
        deck.frame:SetSize(width,total)
        return total
    end
    return deck
end

function lib.ProfileOptions(db, noDefaultProfiles)
    local profiles = stub:GetLibrary("AceDBOptions-3.0",true)
    if not profiles or not profiles.GetOptionsTable or not db or not db.GetProfiles then
        return nil, "AceDBOptions-3.0"
    end
    return profiles:GetOptionsTable(db,noDefaultProfiles)
end

-- A reusable renderer for feature summaries, integration links and diagnostics.
function lib.NewFeaturePage(entries, pins, strings)
    if not entriesValid(entries,"description") then return nil,"features" end
    local views = {}
    return function(body,width,view)
        local page = views[body]
        if not page then
            page = {}
            views[body] = page
            for i,item in ipairs(entries) do
                local b = action(body,item.title,function()
                    if item.run then item.run() else view.Select(item.id) end
                end)
                b.title:ClearAllPoints()
                b.title:SetPoint("TOPLEFT",12,-10)
                b.help = label(b,"GameFontHighlightSmall","",12,30,width-24)
                page[i] = b
            end
            if pins then
                local area = CreateFrame("Frame",nil,body)
                page.about = assert(lib.NewAbout(area,width,pins,strings))
                page.area = area
                page.about.toggle:HookScript("OnClick",function() view.Refresh() end)
            end
        end
        local y = 0
        for i,item in ipairs(entries) do
            local b = page[i]
            b:Update(false,item.enabled and not item.enabled())
            b.title:SetWidth(width-24)
            local state = item.status and item.status()
            b.title:SetText(item.title..(state and "   "..state or "").."   >")
            local top = b.title:GetStringHeight()+16
            b.help:SetWidth(width-24)
            b.help:SetText(item.description)
            b.help:ClearAllPoints()
            b.help:SetPoint("TOPLEFT",12,-top)
            local height = top+b.help:GetStringHeight()+12
            place(b,body,0,y,width,height)
            y = y+height+6
        end
        if page.about then
            local about = page.about
            about.title:SetWidth(width)
            about.detail:SetWidth(width)
            about.toggle:SetWidth(width)
            assert(about.Refresh())
            place(page.area,body,0,y+8,width,about.height)
            y = y+about.height+8
        end
        return y
    end
end

-- Separate the registrations from a previously loaded minor 5 pane.
local paneType = "LibThatThatSettingsPaneV2"
local rows = "LibThatThatRowsV2"
local unitSlot,resetSlot=56,62
local function fieldColumns(width)
    local stacked=width<400
    local available=stacked and width or math.min(346,math.max(246,math.floor(width*.46)))
    local right=width-unitSlot-resetSlot
    return stacked,stacked and width or width-available-14,
        stacked and 0 or width-available,math.max(52,available-unitSlot-resetSlot),right
end

local function dimCaption(pane,caption)
    if not pane.restore[caption] then pane.restore[caption]=caption:GetAlpha() end
    caption:SetAlpha(0)
end

-- Keep Ace's button over the label and glyph. Its original scripts own the edit.
local function ordinaryRow(pane,row,widget,width)
    local kind=widget.type
    local option=widget:GetUserData("option")
    local glyph
    if kind=="CheckBox" and option and option.type=="toggle" and widget.image and not widget.image:GetTexture() then
        glyph=widget.checkbg
    elseif kind=="ColorPicker" then glyph=widget.colorSwatch end
    local standard=kind=="Dropdown" or kind=="Slider" or kind=="EditBox"
    local caption=glyph and widget.text or standard and widget.label
    local name=caption and caption:GetText()
    if not validText(name) then
        row.text:Hide()
        row.help:Hide()
        widget:SetWidth(width)
        return 0,6,widget.frame:GetHeight()+12
    end
    dimCaption(pane,caption)
    local stacked,tw,x,cw,right=fieldColumns(width)
    local help=option and option.desc
    if widget.desc and widget.desc:IsShown() then
        help=widget.desc:GetText()
        dimCaption(pane,widget.desc)
    end
    row.text:Show()
    row.text:SetWidth(tw)
    row.text:SetText(name)
    row.text:SetAlpha(widget.disabled and .5 or 1)
    local bottom=8+row.text:GetStringHeight()
    row.help:Hide()
    if validText(help) then
        row.help:ClearAllPoints()
        row.help:SetPoint("TOPLEFT",8,-bottom-3)
        row.help:SetWidth(tw)
        row.help:SetText(help)
        row.help:Show()
        bottom=bottom+row.help:GetStringHeight()+3
    end
    local top=stacked and bottom+5 or 6
    if glyph then
        if not pane.anchors[glyph] then pane.anchors[glyph]={glyph:GetPoint(1)} end
        local h=math.max(bottom+8,top+32)
        widget:SetWidth(stacked and width or right)
        widget:SetHeight(h)
        glyph:ClearAllPoints()
        if stacked then glyph:SetPoint("BOTTOMLEFT",widget.frame,"BOTTOMLEFT",0,4)
        else glyph:SetPoint("RIGHT",widget.frame,"RIGHT",0,0) end
        return 0,0,h
    end
    widget:SetWidth(cw)
    return x,top,math.max(bottom+8,top+widget.frame:GetHeight()+6)
end

local function layoutRows(content, children)
    local scroll = content.obj
    local pane = scroll:GetUserData(paneType)
    if not pane or pane.busy then return end
    pane.busy = true
    local width = math.max(150,(content.width or content:GetWidth())-8)
    local y = 0
    for i,widget in ipairs(children) do
        local frame = widget.frame
        local row = pane.lines[i]
        if not row then
            row = CreateFrame("Frame",nil,content)
            row.text = label(row,"GameFontHighlight","",8,8,100)
            row.help = label(row,"GameFontHighlightSmall","",8,0,100)
            row.help:SetTextColor(.76,.74,.7)
            row.line = rule(row,0,0,100,1)
            pane.lines[i] = row
        end
        row:SetParent(content)
        row:Show()
        row.line:SetWidth(width)
        row.line:SetAlpha(.32)
        local deck = pane.cards[widget]
        local h
        if deck then
            frame:Hide()
            row.text:Hide()
            row.help:Hide()
            if deck.first == widget then
                deck.frame:SetParent(row)
                deck.frame:ClearAllPoints()
                deck.frame:SetPoint("TOPLEFT",0,-6)
                deck.frame:Show()
                h = deck.Refresh(width)+12
            else
                row:Hide()
                h = 0
            end
        else
            local x,top
            x,top,h=ordinaryRow(pane,row,widget,width-16)
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT",content,"TOPLEFT",x+8,-y-top)
            frame:Show()
        end
        place(row,content,0,y,width,math.max(1,h))
        y = y+h
    end
    pane.busy = nil
    scroll:LayoutFinished(width,y)
end

local function registerPane(gui)
    if gui:GetWidgetVersion(paneType) then return end
    gui:RegisterLayout(rows,layoutRows)
    gui:RegisterWidgetType(paneType,function()
        local frame = CreateFrame("Frame",nil,UIParent)
        local pane = {type=paneType,frame=frame,content=CreateFrame("Frame",nil,frame),
            lines={},restore={},anchors={},cards={},decks={}}
        pane.content:SetAllPoints(frame)
        function pane:OnAcquire() self.frame:Show() end
        function pane:ReleaseChildren()
            for glyph,point in pairs(self.anchors) do
                glyph:ClearAllPoints()
                glyph:SetPoint(unpack(point))
            end
            self.anchors={}
            for caption,alpha in pairs(self.restore) do caption:SetAlpha(alpha) end
            for _,line in ipairs(self.lines) do line:Hide() line:SetParent(self.frame) end
            for _,deck in pairs(self.decks) do
                deck.frame:Hide()
                deck.first,deck.controls = nil,nil
                for _,b in ipairs(deck.buttons) do b:SetEnabled(false) end
            end
            self.restore,self.cards,self.busy = {},{},nil
            self.base.ReleaseChildren(self)
        end
        function pane:OnRelease()
            self.page,self.updateHeader = nil,nil
            self.frame:ClearAllPoints()
            self.frame:SetParent(UIParent)
        end
        -- AceConfigDialog also calls Show on its own rebuild after an edit.
        function pane:Show()
            self.updateHeader()
            local scroll = self.children[1]
            if not scroll or scroll.type~="ScrollFrame" then return end
            local items = self.page.cards
            if items then
                local controls = {}
                for _,widget in ipairs(scroll.children) do
                    local path = widget:GetUserData("path")
                    if path and widget.GetValue then
                        local id = path[#path]
                        if controls[id]~=nil then controls[id]=false else controls[id]=widget end
                    end
                end
                local usable = true
                for _,item in ipairs(items) do
                    local w = controls[item.id]
                    local option = w and w:GetUserData("option")
                    if not option or option.type~="toggle" or w.tristate then usable=false end
                end
                if usable then
                    local deck = self.decks[#items]
                    if not deck then
                        local slots = {}
                        for i,item in ipairs(items) do
                            slots[i]={id=tostring(i),title=item.title,description=item.description}
                        end
                        deck = lib.NewChoiceCards(self.frame,slots,function(id)
                            if not deck.controls then return false,true end
                            local w = deck.controls[id]
                            return w:GetValue(),w.disabled
                        end,function(id,value)
                            deck.controls[id]:Fire("OnValueChanged",value)
                        end,true)
                        deck.slots = slots
                        self.decks[#items] = deck
                    end
                    deck.controls,deck.first = {},controls[items[1].id]
                    for i,item in ipairs(items) do
                        local w = controls[item.id]
                        deck.slots[i].title = item.title
                        deck.buttons[i].help:SetText(item.description)
                        deck.controls[tostring(i)] = w
                        self.cards[w] = deck
                    end
                end
            end
            scroll:SetUserData(paneType,self)
            scroll:SetLayout(rows)
            scroll:DoLayout()
        end
        return gui:RegisterAsContainer(pane)
    end,1)
end

local function viewport(parent)
    local scroll = CreateFrame("ScrollFrame",nil,parent,"UIPanelScrollFrameTemplate")
    local body = CreateFrame("Frame",nil,scroll)
    scroll:SetScrollChild(body)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function(s,delta)
        s:SetVerticalScroll(math.max(0,math.min(s:GetVerticalScrollRange(),s:GetVerticalScroll()-delta*32)))
    end)
    return scroll,body
end

-- Restore only an unfinished standard input at the same option path and scope.
local function editState(container, saved)
    for _,child in ipairs(container.children or {}) do
        if child.type=="EditBox" and child.editbox and not child.disabled then
            local path = child:GetUserData("path")
            local key = path and table.concat(path,"\0")
            if key and saved and saved.key==key then
                child:SetText(saved.text)
                child:SetFocus()
                child.editbox:SetCursorPosition(saved.cursor)
                return saved
            elseif key and not saved and child.editbox:HasFocus() then
                return {key=key,text=child:GetText(),cursor=child.editbox:GetCursorPosition()}
            end
        elseif child.children then
            local result = editState(child,saved)
            if result then return result end
        end
    end
end

local function windowFrame(host,view)
    local f,surface = lib.NewPanel(host.parent or UIParent,host.rgb)
    assert(f,surface)
    view.frame,view.surface = f,surface
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetResizable(true)
    f:SetResizeBounds(340,270)
    f:SetPoint("CENTER")
    f:SetSize(math.max(340,math.min(host.width or 940,UIParent:GetWidth()-32)),
        math.max(270,math.min(host.height or 620,UIParent:GetHeight()-32)))
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    local grip = CreateFrame("Button",nil,f)
    grip:SetPoint("BOTTOMRIGHT",-2,2)
    grip:SetSize(18,18)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp",function() f:StopMovingOrSizing() end)
    return f,surface
end

local function buildWindow(host, gui, registry, dialog, view, navigation, firstAddon, addonTitle)
    registerPane(gui)
    local f,surface=windowFrame(host,view)
    local icon = f:CreateTexture(nil,"ARTWORK")
    icon:SetTexture(host.icon or "Interface\\Buttons\\UI-GroupLoot-Coin-Up")
    place(icon,f,14,12,32,32)
    surface.icon = icon
    local title = label(f,"GameFontNormalLarge",host.title,56,10,220)
    title:SetTextColor(unpack(cream))
    local scope = label(f,"GameFontHighlightSmall","",56,33,240)
    local divider = rule(f,1,55,100,1)
    surface.accent = divider
    surface.text = function(alpha)
        title:SetAlpha(alpha)
        scope:SetAlpha(alpha)
    end
    view.close = closeButton(f, view, 11)
    local actions = {}
    for _,key in ipairs({"undo","guide"}) do
        local a = host[key]
        if a then
            local b = action(f,a.title,a.run)
            actions[#actions+1] = {button=b,config=a}
        end
    end
    local nav, list = viewport(f)
    local heading = label(f,"GameFontNormalLarge","",0,0,100)
    local hint = label(f,"GameFontHighlightSmall","",0,0,100)
    local area = CreateFrame("Frame",nil,f)
    local pages,order,names,links = {},{},{},{}
    local lastGroup
    for i,page in ipairs(navigation) do
        local id = page.id
        pages[id],order[i],names[id] = page,id,page.title
        local b = action(list,page.title,function() view.Select(id) end)
        local group = page.group
        if i>=firstAddon then group = addonTitle end
        if group and (i==firstAddon or group~=lastGroup) then
            b.group = label(list,"GameFontNormalSmall",group,0,0,150)
        end
        lastGroup = group
        links[id] = b
    end
    local pane,picker,current,watching,pending
    local bodies = {}
    local function release()
        if pane then
            local old = pane
            pane,view.pane = nil,nil
            gui:Release(old)
        end
        if current then current.scroll:Hide() current=nil end
        view.collection=nil
    end
    local function cleanup()
        pending = nil
        if watching then registry.UnregisterCallback(view,"ConfigTableChange") watching=nil end
        release()
        if picker then gui:Release(picker) picker=nil end
    end
    f:SetScript("OnHide",cleanup)
    function view.Close()
        f:Hide()
        cleanup()
    end
    f:EnableKeyboard(true)
    f:SetPropagateKeyboardInput(true)
    f:SetScript("OnKeyDown",function(_,key)
        if InCombatLockdown() then return end
        local move = IsAltKeyDown() and (key=="UP" or key=="DOWN")
        f:SetPropagateKeyboardInput(key~="ESCAPE" and not move)
        if key=="ESCAPE" and view.collection and view.collection.inspector
            and view.collection.inspector.frame:IsShown() then view.collection.inspector.Close()
        elseif key=="ESCAPE" then view.Close()
        elseif move then
            for i,id in ipairs(order) do
                if id==view.id then
                    view.Select(order[(i-1+(key=="UP" and -1 or 1))%#order+1])
                    return
                end
            end
        end
    end)
    local function updateHeader()
        scope:SetText(host.scope and host.scope() or "")
        for _,a in ipairs(actions) do
            a.button:Update(false,a.config.enabled and not a.config.enabled())
        end
    end
    local function layout(page)
        local w,h = f:GetWidth(),f:GetHeight()
        local compact = w<580 or h<410
        local x,y = compact and 16 or 206,compact and 104 or 72
        local right = 50
        for _,a in ipairs(actions) do
            local width = math.max(56,a.button.title:GetStringWidth()+25)
            right = right+width
            place(a.button,f,w-right,12,width,30)
            right = right+6
        end
        title:SetWidth(math.max(60,w-right-56))
        scope:SetWidth(math.max(60,w-right-56))
        updateHeader()
        divider:SetWidth(w-2)
        nav:SetShown(not compact)
        if compact then
            if not picker then
                picker = gui:Create("Dropdown")
                picker.frame:SetParent(f)
                picker:SetList(names,order)
                picker:SetCallback("OnValueChanged",function(_,_,id) view.Select(id) end)
            end
            picker:SetWidth(w-32)
            picker.frame:ClearAllPoints()
            picker.frame:SetPoint("TOPLEFT",f,"TOPLEFT",16,-60)
            picker:SetValue(page.id)
            picker.frame:Show()
        else
            if picker then picker.frame:Hide() end
            place(nav,f,10,66,158,h-84)
            local top,selectedTop,selectedBottom = 0
            for i,p in ipairs(navigation) do
                local b = links[p.id]
                if b.group then
                    b.group:ClearAllPoints()
                    b.group:SetPoint("TOPLEFT",10,-top-10)
                    top = top+18+b.group:GetStringHeight()
                end
                local indent = i>1 and i<firstAddon and p.sub and 14 or 0
                b:Update(p==page,false)
                b.title:SetText((p==page and ">  " or "")..p.title)
                local bh = math.max(32,b.title:GetStringHeight()+12)
                place(b,list,indent,top,158-indent,bh)
                if p==page then selectedTop,selectedBottom=top,top+bh end
                top = top+bh+2
            end
            list:SetSize(158,top)
            local offset = math.min(nav:GetVerticalScroll(),selectedTop)
            nav:SetVerticalScroll(math.max(0,offset,selectedBottom-nav:GetHeight()))
        end
        local width = w-x-18
        heading:ClearAllPoints()
        heading:SetPoint("TOPLEFT",x,-y)
        heading:SetWidth(width)
        heading:SetText(page.title)
        y = y+heading:GetStringHeight()+8
        hint:ClearAllPoints()
        hint:SetPoint("TOPLEFT",x,-y)
        hint:SetWidth(width)
        hint:SetText(page.help or "")
        if page.help then y = y+hint:GetStringHeight()+8 end
        place(area,f,x,y,width,math.max(50,h-y-20))
        return width
    end
    local function render(page,resize)
        local previous = scope:GetText()
        local w = layout(page)
        if page.render then
            if not bodies[page] then
                local scroll,body = viewport(area)
                bodies[page] = {scroll=scroll,body=body}
            end
            current = bodies[page]
            local s,body = current.scroll,current.body
            local offset = s:GetVerticalScroll()
            place(s,area,0,0,w-26,area:GetHeight())
            s:Show()
            body:SetWidth(w-26)
            local height = page.render(body,w-26,view,area:GetHeight())
            assert(atLeast(height,0),"page height")
            body:SetHeight(math.max(1,height))
            s:SetVerticalScroll(math.max(0,math.min(offset,height-area:GetHeight())))
        else
            if not pane then
                pane = gui:Create(paneType)
                view.pane = pane
                pane.frame:SetParent(area)
                pane.frame:SetAllPoints(area)
                pane.page,pane.updateHeader = page,updateHeader
            end
            if resize then pane:DoLayout() return end
            local editing = previous==scope:GetText() and editState(pane)
            dialog:Open(host.app,pane,unpack(page.path or {page.id}))
            if editing then editState(pane,editing) end
        end
    end
    local function failed(id,reason)
        view.Close()
        if host.fallback then host.fallback(id,reason) end
        return nil,reason
    end
    local function selectPage(id,page)
        pending = nil
        if id~=view.id then release() end
        if not InCombatLockdown() then f:SetPropagateKeyboardInput(true) end
        view.id = id
        f:Show()
        if not watching then
            registry.RegisterCallback(view,"ConfigTableChange",function(_,app)
                if app~=host.app or pending then return end
                local token = {}
                pending = token
                C_Timer.After(0,function() if pending==token then view.Refresh() end end)
            end)
            watching=true
        end
        render(page)
    end
    function view.Select(id)
        local page = pages[id]
        if not page or page.legacy then return failed(id,"legacy page") end
        local ok,reason = pcall(selectPage,id,page)
        if not ok then return failed(id,reason) end
        return true
    end
    function view.Open(id) return view.Select(id or view.id or order[1]) end
    function view.Refresh()
        if f:IsShown() then return view.Select(view.id) end
    end
    f:SetScript("OnSizeChanged",function()
        if f:IsShown() and view.id then
            local ok,reason = pcall(render,pages[view.id],true)
            if not ok then failed(view.id,reason) end
        end
    end)
end

function lib.NewSettingsWindow(host)
    if type(host)~="table" or not validText(host.app) or not validText(host.title)
        or not entriesValid(host.pages) then return nil,"settings" end
    local navigation,firstAddon,reserved = orderedPages(host.pages)
    if not reserved.home then return nil,"home" end
    local addonTitle = host.addonTitle or (reserved.profiles and reserved.profiles.group)
        or (reserved.about and reserved.about.group) or (reserved.advanced and reserved.advanced.group)
        or "Addon"
    if not validText(addonTitle) then return nil,"addonTitle" end
    for _,key in ipairs({"guide","undo"}) do
        local a = host[key]
        if a and (type(a)~="table" or not validText(a.title) or type(a.run)~="function"
            or (a.enabled and type(a.enabled)~="function")) then return nil,key end
    end
    if host.fallback and type(host.fallback)~="function" then return nil,"fallback" end
    local gui = stub:GetLibrary("AceGUI-3.0",true)
    local registry = stub:GetLibrary("AceConfigRegistry-3.0",true)
    local dialog = stub:GetLibrary("AceConfigDialog-3.0",true)
    if not gui or not gui.RegisterAsContainer or not registry or not registry.GetOptionsTable or not registry.RegisterCallback
        or not registry.UnregisterCallback or not dialog or not dialog.Open then return nil,"Ace3" end
    for _,page in ipairs(host.pages) do
        if page.path and type(page.path)~="table" then return nil,"path" end
        for _,key in ipairs(page.path or {}) do if not validText(key) then return nil,"path" end end
        if page.render and type(page.render)~="function" then return nil,"render" end
        if page.cards and not entriesValid(page.cards,"description") then return nil,"cards" end
        if not page.render and not page.legacy and not registry:GetOptionsTable(host.app) then
            return nil,"unregistered app"
        end
    end
    local view = {}
    local ok,reason = pcall(buildWindow,host,gui,registry,dialog,view,navigation,firstAddon,addonTitle)
    if not ok then
        if view.frame then view.frame:Hide() end
        return nil,reason
    end
    return view
end

-- Collection state belongs to one host. Providers own the data and localization.
local function collectionText(source,key,default)
    return source.strings and source.strings[key] or default
end

local function collectionPanel(parent,source)
    local f,surface = lib.NewPanel(parent,source.rgb or {.058,.061,.07})
    if source.background then assert(lib.ApplySurface(surface,source.background,1,1)) end
    f.surface = surface
    return f
end

local function collectionRow(parent)
    local b=action(parent,"",function(self)
        if self.run and not self.reason then self.run() end
    end)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.info=label(b,"GameFontHighlightSmall","",0,0,100)
    b.info:SetTextColor(.8,.77,.7)
    b.swatches={}
    b:SetScript("OnEnter",function(self)
        if self.reason or self.tip then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(self.reason or self.tip,1,.94,.81,1,true)
            GameTooltip:Show()
        end
    end)
    local function leave(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    function b:Bind(text,run,selected,reason)
        self.run,self.reason,self.tip=run,reason,nil
        self:Update(selected,reason~=nil)
        self:EnableMouse(true)
        self.title:ClearAllPoints()
        self.title:SetJustifyH("LEFT")
        self.title:SetText(text)
        self.title:SetMaxLines(2)
        self.icon:Hide()
        self.info:Hide()
        for _,s in ipairs(self.swatches) do s:Hide() end
        self:Show()
    end
    function b:Swatch(i,rgb,x,y)
        local s=self.swatches[i] or self:CreateTexture(nil,"OVERLAY")
        self.swatches[i]=s
        s:SetColorTexture(rgb[1],rgb[2],rgb[3],1)
        place(s,self,x,y,9,9)
        s:Show()
    end
    return b
end

local function setOffset(scroll,offset,extent)
    scroll:SetVerticalScroll(math.max(0,math.min(offset,extent-scroll:GetHeight())))
end

local function newDetail(parent,owner,source)
    local pane=collectionPanel(parent,source)
    local scroll,body=viewport(pane)
    local icon=pane:CreateTexture(nil,"ARTWORK")
    local heading=label(pane,"GameFontNormalLarge","",50,20,150)
    heading:SetTextColor(unpack(cream))
    heading:SetMaxLines(2)
    local crumb=label(pane,"GameFontNormalSmall","",50,5,150)
    crumb:SetMaxLines(1)
    local rows={}
    local function render(w,h,group,item,detail)
        local offset=scroll:GetVerticalScroll()
        if pane.group~=group.id or pane.item~=item.id then offset=0 end
        pane.group,pane.item=group.id,item.id
        icon:SetTexture(item.icon or 134400)
        place(icon,pane,9,9,34,34)
        heading:SetWidth(w-60)
        heading:SetText(item.title)
        crumb:SetWidth(w-60)
        crumb:SetText(group.title)
        local top=math.min(math.max(52,heading:GetStringHeight()+28),math.max(34,h-36))
        place(scroll,pane,6,top,w-32,math.max(32,h-top-6))
        local width=w-32
        body:SetWidth(width)
        local n,y=0,0
        local function line(text,kind,run,reason)
            n=n+1
            local b=rows[n] or collectionRow(body)
            rows[n]=b
            b:Bind(text,run,false,reason)
            b.title:SetMaxLines(0)
            b.title:SetWidth(width-24)
            b.title:SetPoint("TOPLEFT",12,-6)
            b.title:SetTextColor(unpack(kind=="header" and gold or cream))
            b.fill:SetAlpha(run and .8 or 0)
            b:GetHighlightTexture():SetAlpha(run and 1 or 0)
            b:EnableMouse(run~=nil)
            local height=math.max(run and 30 or 20,b.title:GetStringHeight()+12)
            place(b,body,0,y,width,height)
            y=y+height+2
            return b
        end
        if detail.description or item.description then line(detail.description or item.description) end
        for _,key in ipairs({"required","owned","remaining"}) do
            if item[key]~=nil then
                line(collectionText(source,key,({required="Required",owned="Owned",remaining="Remaining"})[key]).."   "..item[key])
            end
        end
        for _,cat in ipairs(source.categories or {}) do
            local on,why=owner.Mark(item,cat,group)
            if on~=nil then
                local b=line("    "..(on and "[x] " or "[ ] ")..cat.label,nil,
                    function() owner.ToggleMark(cat.id) end,why)
                b:Swatch(1,cat.rgb,8,10)
            end
        end
        for _,section in ipairs(detail.sections or {}) do
            if section.title then line(section.title,"header") end
            for _,row in ipairs(section.rows) do
                line(type(row)=="string" and row or row.label.."    "..tostring(row.value))
            end
        end
        for _,a in ipairs(detail.actions or {}) do
            line(a.label,nil,function() owner.Run(a,group,item) end,a.disabledReason)
        end
        for i=n+1,#rows do rows[i]:Hide(); rows[i].run=nil end
        body:SetHeight(math.max(1,y))
        setOffset(scroll,offset,y)
    end
    pane.Render,pane.scroll=render,scroll
    return pane
end

local function collectionInspector(owner,source)
    local f=collectionPanel(UIParent,source)
    f:Hide()
    f:SetSize(math.max(300,math.min(430,UIParent:GetWidth()-28)),
        math.max(220,math.min(530,UIParent:GetHeight()-28)))
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    label(f,"GameFontNormalLarge",collectionText(source,"inspect","Inspect"),14,12,f:GetWidth()-60)
    local pane=newDetail(f,owner,source)
    place(pane,f,6,42,f:GetWidth()-12,f:GetHeight()-48)
    local view={frame=f,pane=pane}
    function view.Close()
        f:Hide()
        if view.refocus and owner.search:IsVisible() then owner.search:SetFocus() end
        view.refocus=nil
    end
    view.close=closeButton(f,view,4)
    f:EnableKeyboard(true)
    f:SetPropagateKeyboardInput(true)
    f:SetScript("OnKeyDown",function(_,key)
        if InCombatLockdown() then return end
        f:SetPropagateKeyboardInput(key~="ESCAPE")
        if key=="ESCAPE" then view.Close() end
    end)
    function view.Show(group,item,detail)
        if not f:IsShown() then
            view.refocus=owner.search:HasFocus()
            owner.search:ClearFocus()
            if not InCombatLockdown() then f:SetPropagateKeyboardInput(true) end
        end
        f:Show()
        f:Raise()
        pane.Render(pane:GetWidth(),pane:GetHeight(),group,item,detail)
    end
    return view
end

local collectionModes={"tree","ledger","gallery"}
local function validMode(mode)
    return mode=="tree" or mode=="ledger" or mode=="gallery"
end

function lib.NewCollectionBrowser(parent,source)
    if not parent or type(source)~="table" or type(source.groups)~="function"
        or type(source.detail)~="function" then return nil,"collection" end
    local categories=source.categories or {}
    if type(categories)~="table" then return nil,"categories" end
    for _,cat in ipairs(categories) do
        if type(cat)~="table" or not validText(cat.id) or not validText(cat.label) or type(cat.rgb)~="table"
            or not level(cat.rgb[1]) or not level(cat.rgb[2]) or not level(cat.rgb[3]) then return nil,"category" end
    end
    if #categories>0 and (type(source.getMark)~="function" or type(source.setMark)~="function") then
        return nil,"marks"
    end
    for _,key in ipairs({"getMode","setMode","children","run","matches"}) do
        if source[key]~=nil and type(source[key])~="function" then return nil,key end
    end
    local function tr(key,default) return collectionText(source,key,default) end
    local f=CreateFrame("Frame",nil,parent)
    f:SetPoint("TOPLEFT")
    f:Hide()
    local v={frame=f,mode="tree",query="",expanded={},modes={},buttons={}}
    local scroll,body=viewport(f)
    v.scroll=scroll
    local pane=newDetail(f,v,source)
    v.detail=pane
    local searchPanel=collectionPanel(f,source)
    local search=CreateFrame("EditBox",nil,searchPanel)
    search:SetAutoFocus(false)
    search:SetFontObject("GameFontHighlight")
    search:SetMaxLetters(120)
    v.search=search
    local placeholder=label(searchPanel,"GameFontDisableSmall",tr("search","Search materials"),10,9,100)
    local clear=action(f,"×",function() v.SetQuery(""); search:SetFocus() end)
    clear:SetScript("OnEnter",function()
        GameTooltip:SetOwner(clear,"ANCHOR_LEFT")
        GameTooltip:SetText(tr("clear","Clear search"))
        GameTooltip:Show()
    end)
    local function hideHint()
        if GameTooltip:IsOwned(clear) then GameTooltip:Hide() end
    end
    clear:SetScript("OnLeave",hideHint)
    clear:SetScript("OnHide",hideHint)
    local back=action(f,tr("back","Back"),function() v.Back() end)
    local inspect=action(f,tr("inspect","Inspect"),function() v.Inspect() end)
    local sort=action(f,"",function() v.Sort() end)
    local legend={}
    for i,cat in ipairs(categories) do
        local text=label(f,"GameFontHighlightSmall",cat.label,0,0,80)
        text:SetMaxLines(1)
        local swatch=f:CreateTexture(nil,"ARTWORK")
        swatch:SetColorTexture(cat.rgb[1],cat.rgb[2],cat.rgb[3],1)
        legend[i]={text=text,swatch=swatch}
    end
    local filter=action(f,"",function() v.Filter((v.filter+1)%(#categories+2)) end)
    v.filter=0
    local rows,groups,activeGroup,activeItem,selection={},{}
    local tabs={}
    local function turn(step)
        for i,g in ipairs(groups) do
            if v.group==g.id then v.SetGroup(groups[(i-1+step)%#groups+1].id); return end
        end
    end
    local previous=action(f,"<",function() turn(-1) end)
    local following=action(f,">",function() turn(1) end)
    local prompt=label(f,"GameFontHighlight",tr("choose","Select an item to inspect"),0,0,180)
    local width,height,compact,listWidth,scrollTop,extent
    local offsets,focusIndex={},nil
    local function selected(group,item)
        return v.selected and group.id==v.selected[1] and item.id==v.selected[2]
    end
    local function markID(item) return item.itemID or item.id end
    function v.Mark(item,cat,group)
        return source.getMark(markID(item),cat.id,group.id)
    end
    function v.ToggleMark(id)
        if not activeItem then return end
        for _,cat in ipairs(categories) do
            if cat.id==id then
                local on,why=v.Mark(activeItem,cat,activeGroup)
                if on==nil or why then return end
                source.setMark(markID(activeItem),id,not on,activeGroup.id)
                v.Refresh()
                return true
            end
        end
    end
    function v.Run(a,group,item)
        if source.run and not a.disabledReason then
            source.run(a.id,group.id,item and markID(item))
        end
    end
    local function passes(group,item,query)
        if query~="" then
            if source.matches then
                if not source.matches(group,item,v.query) then return false end
            elseif not item.title:lower():find(query,1,true) then return false end
        end
        if v.filter==0 then return true end
        local cat=categories[v.filter]
        if cat then return v.Mark(item,cat,group) end
        for _,c in ipairs(categories) do if v.Mark(item,c,group) then return false end end
        return true
    end
    local function bind(b,r)
        local w,h=r.w,r.h-2
        place(b,body,r.x,r.y,w,h)
        b:Bind(r.text,r.run,r.selected or focusIndex==r.index,r.reason)
        b.tip=r.text
        local x=10
        if r.item then
            local item=r.item
            local gallery=v.mode=="gallery"
            local size=gallery and 38 or 23
            b.icon:SetTexture(item.icon or 134400)
            place(b.icon,b,gallery and (w-size)/2 or 8,gallery and 7 or 6,size,size)
            b.icon:Show()
            local marks=0
            for _,cat in ipairs(categories) do
                if v.Mark(item,cat,r.group) then
                    b.tip=b.tip.."\n[x] "..cat.label
                    marks=marks+1
                    b:Swatch(marks,cat.rgb,w-13*marks,8)
                end
            end
            if gallery then
                b.title:SetJustifyH("CENTER")
                b.title:SetPoint("TOPLEFT",4,-47)
                b.title:SetWidth(w-8)
                b.info:SetText(item.owned and tr("owned","Owned").." "..item.owned or "")
                b.info:SetJustifyH("CENTER")
                place(b.info,b,3,h-20,w-6,16)
                b.info:Show()
                return
            end
            x=37
            w=w-marks*13
            if v.mode=="ledger" then
                local amounts={}
                for _,key in ipairs({"required","owned","remaining"}) do
                    amounts[#amounts+1]=tostring(item[key] or "–")
                end
                local field=math.min(182,math.floor(w*.48))
                b.info:SetText(table.concat(amounts,"  /  "))
                b.info:SetJustifyH("RIGHT")
                place(b.info,b,w-field-6,0,field,h)
                b.info:Show()
                w=w-field-4
            end
        end
        if r.cat then b:Swatch(1,r.cat.rgb,8,10); x=24 end
        b.title:SetWidth(math.max(30,w-x-5))
        b.title:SetPoint("LEFT",x,0)
    end
    -- Only allocate buttons for the visible portion of the list, including tiles.
    local function paint()
        if not extent then return end
        local first=scroll:GetVerticalScroll()
        local last=first+scroll:GetHeight()
        local lo,hi=1,#rows
        while lo<=hi do
            local mid=math.floor((lo+hi)/2)
            if rows[mid].y+rows[mid].h<=first then lo=mid+1 else hi=mid-1 end
        end
        local n=0
        for i=lo,#rows do
            local r=rows[i]
            if r.y>=last then break end
            n=n+1
            local b=v.buttons[n] or collectionRow(body)
            v.buttons[n]=b
            bind(b,r)
        end
        for i=n+1,#v.buttons do
            local b=v.buttons[i]
            b:Hide()
            b.run=nil
        end
    end
    scroll:HookScript("OnVerticalScroll",paint)
    scroll:SetScript("OnMouseWheel",function(s,delta)
        setOffset(s,s:GetVerticalScroll()-delta*36,extent)
        paint()
    end)
    local function buildRows()
        rows={}
        local y=0
        local query=v.query:lower()
        local ledger=v.mode=="ledger"
        local gallery=v.mode=="gallery"
        local columns=gallery and math.max(1,math.floor(listWidth/128)) or 1
        local function add(text,h,run,reason)
            local r={text=text,h=h,x=0,w=listWidth,y=y,run=run,reason=reason,index=#rows+1}
            rows[#rows+1]=r
            y=y+h
            return r
        end
        local count=0
        activeItem,activeGroup,selection=nil,nil,nil
        for _,group in ipairs(groups) do
            local open=v.expanded[group.id]
            if open==nil then open=group.expanded or false end
            local searching=query~="" or v.filter~=0
            if searching then open=not v.folded[group.id] end
            if ledger then open=v.group==group.id end
            local items={}
            if open or (v.selected and v.selected[1]==group.id) or (searching and not ledger) then
                local children=source.children and source.children(group) or group.items or {}
                for _,item in ipairs(children) do
                    if selected(group,item) then activeGroup,activeItem=group,item end
                    if passes(group,item,query) then items[#items+1]=item end
                end
            end
            if not ledger and (not searching or #items>0) then
                local function toggle()
                    if searching then v.folded[group.id]=open else v.expanded[group.id]=not open end
                    v.Refresh()
                end
                local name=group.title..(group.skill and "  "..group.skill or "")
                add((open and "−  " or "+  ")..name,32,toggle)
            end
            if open then
                for _,a in ipairs(group.actions or {}) do
                    add(a.label,30,function() v.Run(a,group) end,a.disabledReason)
                end
                if ledger and v.sorted then
                    table.sort(items,function(a,b)
                        local x,z=a.shortage or -1,b.shortage or -1
                        if x==z then return a.title<b.title end
                        return x>z
                    end)
                end
                local start=y
                for i,item in ipairs(items) do
                    count=count+1
                    local function pick()
                        if ledger and selected(group,item) and v.inline then v.inline=false; v.Refresh()
                        else v.Select(group.id,item.id) end
                    end
                    local r=add(item.title,gallery and 104 or 38,pick)
                    r.group,r.item,r.selected=group,item,selected(group,item)
                    if gallery then
                        r.w=math.floor(listWidth/columns)-4
                        r.x=((i-1)%columns)*(r.w+4)
                        r.y=start+math.floor((i-1)/columns)*104
                        y=r.y+104
                    end
                    if r.selected then
                        selection=r
                        if ledger and v.inline then
                            for _,cat in ipairs(categories) do
                                local on,why=v.Mark(item,cat,group)
                                if on~=nil then
                                    add((on and "[x] " or "[ ] ")..cat.label,30,
                                        function() v.ToggleMark(cat.id) end,why).cat=cat
                                end
                            end
                            add(tr("details","Recipes & stock"),32,function() v.Inspect() end)
                        end
                    end
                end
            end
        end
        if count==0 and (ledger or query~="" or v.filter~=0 or #groups==0) then
            add(tr("empty","No matches"),34,nil,tr("empty","No matches"))
        end
        if v.selected and not activeItem then
            v.selected=nil
            v.drill=false
            if v.inspector then v.inspector.Close() end
        end
        return math.max(1,y)
    end
    local function focusRow(r)
        if not r then return end
        local offset=scroll:GetVerticalScroll()
        if r.y<offset then offset=r.y
        elseif r.y+r.h>offset+scroll:GetHeight() then offset=r.y+r.h-scroll:GetHeight() end
        setOffset(scroll,offset,extent)
        paint()
    end
    local function layoutTabs(visible)
        local n=visible and math.min(#groups,math.max(1,math.floor(width/140))) or 0
        local arrows=n>0 and n<#groups
        previous:SetShown(arrows)
        following:SetShown(arrows)
        for _,b in ipairs(tabs) do b:Hide() end
        if n==0 then return end
        local start=1
        if arrows then
            for i,g in ipairs(groups) do
                if g.id==v.group then start=math.floor((i-1)/n)*n+1 end
            end
            place(previous,f,0,68,36,28)
            place(following,f,width-36,68,36,28)
        end
        local pad=arrows and 38 or 0
        local w=(width-pad*2)/n
        for i=1,n do
            local group=groups[start+i-1]
            if not group then break end
            local b=tabs[i] or collectionRow(f)
            tabs[i]=b
            b:Bind(group.title,function() v.SetGroup(group.id) end,group.id==v.group)
            b.tip=group.title
            b.title:SetPoint("LEFT",8,0)
            b.title:SetWidth(w-15)
            place(b,f,pad+(i-1)*w,68,w-3,28)
        end
    end
    local function redraw(reveal)
        if not width then return end
        local offset=offsets[v.mode] or 0
        groups=source.groups()
        local found=false
        for _,g in ipairs(groups) do if g.id==v.group then found=true end end
        if not found then v.group=groups[1] and groups[1].id end
        local mode=source.getMode and source.getMode()
        if source.getMode and not validMode(mode) then mode="tree" end
        if validMode(mode) and mode~=v.mode then
            if v.inspector then v.inspector.Close() end
            v.mode=mode
            offset=offsets[mode] or 0
        end
        local tabWidth=(width+4)/3
        for i,key in ipairs(collectionModes) do
            local b=v.modes[key]
            place(b,f,(i-1)*tabWidth,0,tabWidth-4,28)
            b:Update(key==v.mode,false)
        end
        local tree=v.mode=="tree"
        compact=tree and width<520
        local left=tree and not compact and math.floor(width*.41) or width
        listWidth=left-24
        extent=nil
        extent=buildRows()
        local single=compact and v.drill and activeItem~=nil
        local showList=not single
        local showDetail=tree and (not compact or single) and activeItem~=nil
        layoutTabs(v.mode=="ledger")
        prompt:SetShown(tree and not compact and not activeItem)
        if tree and not compact then place(prompt,f,left+14,55,width-left-24,50) end
        back:SetShown(single)
        inspect:SetShown(showDetail)
        pane:SetShown(showDetail)
        searchPanel:SetShown(showList)
        clear:SetShown(showList)
        filter:SetShown(showList and #categories>0)
        sort:SetShown(showList and v.mode=="ledger")
        scroll:SetShown(showList)
        local bottom=0
        for i,key in ipairs(legend) do
            local step=left/#legend
            bottom=20
            key.swatch:SetShown(showList)
            key.text:SetShown(showList)
            place(key.swatch,f,(i-1)*step+3,height-14,9,9)
            place(key.text,f,(i-1)*step+17,height-18,math.max(10,step-18),17)
        end
        if showList then
            local fw=#categories>0 and math.min(106,left*.35) or 0
            local sw=left-fw-45
            place(searchPanel,f,0,34,sw,30)
            place(search,searchPanel,7,0,sw-14,30)
            placeholder:SetWidth(sw-12)
            placeholder:SetShown(v.query=="")
            place(clear,f,sw+2,34,40,30)
            clear:Update(false,v.query=="")
            place(filter,f,sw+44,34,math.max(1,fw),30)
            local cat=categories[v.filter]
            filter.title:SetText(cat and cat.label or (v.filter==0 and tr("all","All") or tr("none","Unmarked")))
            filter:Update(v.filter~=0,false)
            scrollTop=68
            if v.mode=="ledger" then
                scrollTop=scrollTop+32
                place(sort,f,0,scrollTop,left,28)
                sort.title:SetText(tr("columns","Required / Owned / Need")..(v.sorted and "  ↓" or "  ↕"))
                sort:Update(v.sorted,false)
                scrollTop=scrollTop+30
            end
            place(scroll,f,0,scrollTop,listWidth,math.max(34,height-scrollTop-bottom))
            body:SetSize(listWidth,extent)
            setOffset(scroll,offset,extent)
            if reveal then focusRow(selection) end
            paint()
        end
        if showDetail or (v.inspector and v.inspector.frame:IsShown() and activeItem) then
            local detail=source.detail(activeGroup,activeItem)
            if showDetail then
                local x=compact and 0 or left+8
                local w=width-x
                place(back,f,0,34,math.min(100,w*.42),28)
                place(inspect,f,compact and w*.45 or x,34,compact and w*.55 or w,28)
                place(pane,f,x,66,w,math.max(76,height-66))
                pane.Render(w,pane:GetHeight(),activeGroup,activeItem,detail)
            end
            if v.inspector and v.inspector.frame:IsShown() then
                v.inspector.Show(activeGroup,activeItem,detail)
            end
        end
    end
    local function save()
        if scroll:IsShown() and width then offsets[v.mode]=scroll:GetVerticalScroll() end
    end
    function v.Refresh()
        save()
        focusIndex=nil
        redraw()
    end
    function v.Layout(w,h)
        assert(atLeast(w,200) and atLeast(h,1),"collection bounds")
        save()
        width,height=w,math.max(188,h)
        f:SetSize(width,height)
        f:Show()
        redraw()
        return height
    end
    function v.SetMode(mode)
        if not validMode(mode) or mode==v.mode then return false end
        save()
        v.mode=mode
        v.drill=false
        focusIndex=nil
        if v.selected and mode=="ledger" then v.group=v.selected[1] end
        if v.inspector then v.inspector.Close() end
        if source.setMode then source.setMode(mode) end
        redraw(offsets[mode]==nil)
        if mode=="gallery" and activeItem and selection and v.mode==mode then v.Inspect() end
        return true
    end
    function v.SetQuery(text)
        if type(text)~="string" then return false end
        v.query=text
        if search:GetText()~=text then search:SetText(text) end
        v.folded={}
        focusIndex=nil
        offsets={}
        v.drill=false
        redraw()
        return true
    end
    function v.Filter(index)
        if type(index)~="number" or index%1~=0 or index<0 or index>#categories+1 then return false end
        v.filter=index
        return v.SetQuery(v.query)
    end
    function v.SetGroup(id)
        for _,group in ipairs(groups) do
            if group.id==id then
                v.group=id
                v.expanded[id]=true
                offsets.ledger=0
                focusIndex=nil
                redraw()
                return true
            end
        end
        return false
    end
    function v.Sort()
        v.sorted=not v.sorted
        offsets.ledger=0
        redraw()
    end
    function v.Select(group,id)
        save()
        v.group=group
        v.selected={group,id}
        v.expanded[group]=true
        v.folded[group]=nil
        v.inline=true
        v.drill=true
        focusIndex=nil
        v.refocus=search:HasFocus()
        if compact then search:ClearFocus() end
        redraw(true)
        if not activeItem then return false end
        if v.mode=="gallery" and not (v.inspector and v.inspector.frame:IsShown()) then return v.Inspect() end
        return true
    end
    function v.Back()
        v.drill=false
        redraw()
        if v.refocus then search:SetFocus() end
    end
    function v.Inspect()
        if not activeItem then return false end
        v.inspector=v.inspector or collectionInspector(v,source)
        v.inspector.Show(activeGroup,activeItem,source.detail(activeGroup,activeItem))
        return true
    end
    function v.Close()
        save()
        f:Hide()
    end
    f:SetScript("OnHide",function()
        if v.inspector then v.inspector.Close() end
        search:ClearFocus()
    end)
    for i,key in ipairs(collectionModes) do
        v.modes[key]=action(f,tr(key,({"Tree","Ledger","Gallery"})[i]),function() v.SetMode(key) end)
    end
    v.folded={}
    search:SetScript("OnTextChanged",function(self)
        if self:GetText()~=v.query then v.SetQuery(self:GetText()) end
    end)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    search:SetScript("OnArrowPressed",function(_,key)
        if key=="UP" or key=="DOWN" then
            focusIndex=math.min(#rows,math.max(1,(focusIndex or 0)+(key=="DOWN" and 1 or -1)))
            focusRow(rows[focusIndex])
        end
    end)
    search:SetScript("OnEnterPressed",function()
        local r=rows[focusIndex]
        if not r then
            for _,row in ipairs(rows) do if row.item then r=row; break end end
        end
        if r and r.run and not r.reason then r.run() end
    end)
    return v
end

-- Give each settings body its own reusable controller. An unsupported page uses
-- the original opener through NewSettingsWindow's render failure path.
function lib.NewCollectionPage(source)
    local browsers={}
    return function(body,width,view,height)
        local browser=browsers[body]
        if not browser then
            browser=assert(lib.NewCollectionBrowser(body,source))
            browsers[body]=browser
        end
        view.collection=browser
        return browser.Layout(width,height)
    end
end

-- A field edit crosses the addon boundary only as an exact integer.
local function whole(n)
    return atLeast(n,0) and n<=9007199254740991 and n%1==0
end

function lib.MoneyParts(amount)
    if not whole(amount) then return nil,"amount" end
    return math.floor(amount/10000),math.floor(amount/100)%100,amount%100
end

function lib.MoneyCopper(goldAmount,silver,copper)
    if not whole(goldAmount) then return nil,"gold" end
    if not whole(silver) or silver>99 then return nil,"silver" end
    if not whole(copper) or copper>99 then return nil,"copper" end
    local amount=goldAmount*10000+silver*100+copper
    if not whole(amount) then return nil,"gold" end
    return amount
end

local function inputBox(parent)
    local box=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    box:SetAutoFocus(false)
    box:SetFontObject("GameFontHighlight")
    return box
end

local function widgetHost(parent,options)
    return parent and type(options)=="table" and type(options.get)=="function"
        and type(options.set)=="function"
end

local function disabled(options)
    return options.disabled and options.disabled() or nil
end

-- Menus use host IDs, never display text, for dispatch.
function lib.NewActionMenu(parent)
    if not parent then return nil,"parent" end
    local f=lib.NewPanel(parent)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:Hide()
    f:EnableMouse(true)
    local view={frame=f,buttons={}}
    local current,items,choose
    function view.Close() f:Hide() end
    f:SetScript("OnHide",function()
        items,choose,current=nil,nil,nil
        f:Hide()
        for _,b in ipairs(view.buttons) do b.run=nil end
    end)
    local function selectItem(i)
        if not items or not items[i] or items[i].disabledReason then return end
        local callback,id=choose,items[i].id
        view.Close()
        callback(id)
    end
    local function focus(i)
        current=(i-1)%#items+1
        for j,b in ipairs(view.buttons) do
            if items[j] then b:Update(j==current,items[j].disabledReason~=nil) end
        end
    end
    f:EnableKeyboard(true)
    f:SetPropagateKeyboardInput(true)
    f:SetScript("OnKeyDown",function(_,key)
        if InCombatLockdown() or not items then return end
        f:SetPropagateKeyboardInput(key~="ESCAPE" and key~="UP" and key~="DOWN" and key~="ENTER")
        if key=="ESCAPE" then view.Close()
        elseif key=="ENTER" then selectItem(current)
        elseif key=="UP" then focus(current-1)
        elseif key=="DOWN" then focus(current+1) end
    end)
    function view.Open(anchor,entries,callback,width)
        if not anchor or not anchor:IsVisible() or not entriesValid(entries) or type(callback)~="function" then return nil,"menu" end
        width=math.max(160,width or 220)
        items,choose=entries,callback
        f:ClearAllPoints()
        f:SetPoint("TOPRIGHT",anchor,"BOTTOMRIGHT",0,-2)
        f:SetClampedToScreen(true)
        local y=5
        for i,item in ipairs(entries) do
            local b=view.buttons[i] or collectionRow(f)
            view.buttons[i]=b
            b:Bind(item.title,function() selectItem(i) end,false,item.disabledReason)
            b.title:SetPoint("LEFT",10,0)
            b.title:SetWidth(width-32)
            b.title:SetMaxLines(0)
            local h=math.max(28,b.title:GetStringHeight()+10)
            place(b,f,5,y,width-10,h)
            y=y+h+2
        end
        for i=#items+1,#view.buttons do view.buttons[i]:Hide() end
        f:SetSize(width,y+3)
        focus(1)
        if not InCombatLockdown() then f:SetPropagateKeyboardInput(true) end
        f:Show()
        f:Raise()
        return true
    end
    return view
end

-- Native rows for custom screens. Existing AceConfig pages retain their own dispatch.
function lib.NewFieldRow(parent,o)
    if not widgetHost(parent,o) or not validText(o.title) then return nil,"field" end
    local kind=o.kind or "text"
    local money=kind=="money"
    local editable=money or kind=="number" or kind=="text"
    if kind=="choice" and not entriesValid(o.choices) then return nil,"choices" end
    if kind=="range" and (type(o.min)~="number" or type(o.max)~="number" or o.max<=o.min
        or not atLeast(o.step or 1,.000001)) then return nil,"range" end
    if not editable and kind~="range" and kind~="check" and kind~="choice" and kind~="color" then
        return nil,"kind"
    end
    if kind=="color" and type(o.pick)~="function" then return nil,"picker" end
    local f=CreateFrame("Frame",nil,parent)
    local view={frame=f,inputs={}}
    local controls=CreateFrame("Frame",nil,f)
    local title=label(f,"GameFontHighlight",o.title,0,6,100)
    local help=label(f,"GameFontHighlightSmall","",0,24,100)
    local err=label(f,"GameFontHighlightSmall","",0,0,100)
    err:SetTextColor(1,.58,.48)
    help:SetTextColor(.76,.74,.7)
    view.error=err
    local width,dirty,scope,rendering,busy
    local tr=function(k,default) return collectionText(o,k,default) end
    local function fail(why)
        err:SetText(why or tr("invalid","Invalid value"))
        if width then view.Layout(width) end
        if o.reflow then o.reflow() end
        return nil,why
    end
    local function stale()
        return o.scope and scope~=o.scope()
    end
    local function write(value,reset)
        if busy or rendering then return false end
        if disabled(o) or stale() then view.Refresh(true); return false end
        if not reset then
            if kind=="choice" then
                local allowed=false
                for _,choice in ipairs(o.choices) do
                    if choice.id==value and not choice.disabledReason then allowed=true end
                end
                if not allowed then return false end
            end
            if type(value)=="number" and (value~=value or math.abs(value)==math.huge
                or (o.min and value<o.min) or (o.max and value>o.max)) then return fail(o.invalid) end
            if o.validate then
                local ok,why=o.validate(value)
                if not ok then return fail(why) end
            end
            if o.get()==value then view.Refresh(true); return true end
        end
        busy=true
        local hadError=validText(err:GetText())
        local ok,accepted,why
        if reset then ok,accepted,why=pcall(o.reset)
        else ok,accepted,why=pcall(o.set,value) end
        busy=false
        if not ok then error(accepted,0) end
        if accepted==false then return fail(why) end
        view.Refresh(true)
        if hadError and o.reflow then o.reflow() end
        return true
    end
    function view.Commit()
        if not editable or not dirty then return false end
        local value,why
        if money then
            local function part(key)
                local text=view.inputs[key]:GetText()
                if text:match("^%d+$") then return tonumber(text) end
            end
            value,why=lib.MoneyCopper(part("gold"),part("silver"),part("copper"))
            if not value then
                return fail(why=="gold" and tr("invalidGold","Enter a whole, nonnegative gold amount.")
                    or tr("invalidCoins","Silver and copper must each be 0–99."))
            end
        else
            value=view.inputs.value:GetText()
            if kind=="number" then
                value=tonumber(value)
                if not value or (o.integer and value%1~=0) then return fail(o.invalid) end
            end
        end
        return write(value)
    end
    local keys=money and {"gold","silver","copper"} or {"value"}
    local captions={}
    if editable then
        for i,key in ipairs(keys) do
            local box=inputBox(controls)
            view.inputs[key]=box
            if money then
                captions[i]=label(controls,"GameFontHighlightSmall",tr(key,({"Gold","Silver","Copper"})[i]),0,0,70)
                captions[i]:SetTextColor(unpack(({{1,.8,.35},{.85,.9,1},{1,.65,.45}})[i]))
            end
            box:SetScript("OnTextChanged",function() if not rendering then dirty=true end end)
            box:SetScript("OnEnterPressed",function(self) if view.Commit() then self:ClearFocus() end end)
            box:SetScript("OnEscapePressed",function(self)
                view.Refresh(true)
                self:ClearFocus()
                if o.reflow then o.reflow() end
            end)
            box:SetScript("OnTabPressed",function(self)
                if dirty and not view.Commit() then return end
                local nextIndex=i+(IsShiftKeyDown() and -1 or 1)
                self:ClearFocus()
                local nextBox=view.inputs[keys[nextIndex]]
                if nextBox then nextBox:SetFocus(); nextBox:HighlightText() end
            end)
        end
        if o.unit then view.unit=label(controls,"GameFontHighlightSmall",o.unit,0,0,48) end
    elseif kind=="check" then
        local function toggle()
            if not write(not o.get()) then view.control:SetChecked(not not o.get()) end
        end
        view.control=CreateFrame("CheckButton",nil,controls,"UICheckButtonTemplate")
        view.labelButton=CreateFrame("Button",nil,f)
        view.control:SetScript("OnClick",toggle)
        view.labelButton:SetScript("OnClick",toggle)
    elseif kind=="range" then
        local slider=CreateFrame("Slider",nil,controls)
        slider:SetOrientation("HORIZONTAL")
        slider:SetMinMaxValues(o.min,o.max)
        slider:SetValueStep(o.step or 1)
        slider:SetObeyStepOnDrag(true)
        slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        slider:GetThumbTexture():SetSize(22,22)
        local track=rule(slider,0,10,100,3)
        slider:SetScript("OnValueChanged",function(_,v)
            if not rendering and not busy then write(v) end
        end)
        view.slider,view.track=slider,track
        view.amount=label(controls,"GameFontHighlight","",0,0,56)
    else
        if kind=="choice" then view.menu=lib.NewActionMenu(f) end
        view.control=action(controls,"",function()
            if disabled(o) then return end
            if kind=="choice" then view.menu.Open(view.control,o.choices,function(id) write(id) end)
            else
                local owner=scope
                o.pick(o.get(),function(rgb)
                    if owner==scope and f:IsVisible() then write(rgb) end
                end)
            end
        end)
        if kind=="color" then view.swatch=color(view.control,0,0,0,1) end
    end
    if o.reset then
        view.reset=action(controls,tr("reset","Reset"),function() write(nil,true) end)
        view.reset.title:ClearAllPoints()
        view.reset.title:SetPoint("TOPLEFT",2,0)
        view.reset.title:SetPoint("BOTTOMRIGHT",-2,0)
        view.reset.title:SetJustifyH("CENTER")
    end
    function view.Layout(w)
        width=w
        local stacked,tw,x,inner,right=fieldColumns(w)
        if money then
            -- Three denominations need room for their own labels.
            inner=math.min(228,w-(view.reset and resetSlot or 0))
            stacked=w<inner+unitSlot+resetSlot+170
            x=stacked and 0 or right-inner
            tw=stacked and w or x-14
        end
        title:SetWidth(tw)
        local y=title:GetStringHeight()+9
        help:ClearAllPoints()
        help:SetPoint("TOPLEFT",0,-y)
        help:SetWidth(tw)
        y=y+(validText(help:GetText()) and help:GetStringHeight()+5 or 0)
        local cy=stacked and y+4 or 5
        local h=money and 48 or 30
        place(controls,f,x,cy,w-x,h)
        if view.reset then place(view.reset,controls,w-x-54,h-29,54,28) end
        if editable then
            if view.unit then place(view.unit,controls,inner+6,0,48,28) end
            local step=inner/#keys
            for i,key in ipairs(keys) do
                local x=(i-1)*step+6
                if money then place(captions[i],controls,x,0,step-6,18) end
                place(view.inputs[key],controls,x,h-28,step-(i==#keys and 6 or 10),26)
            end
        elseif view.slider then
            place(view.slider,controls,0,4,inner,22)
            view.track:SetWidth(inner)
            place(view.amount,controls,inner+6,0,48,28)
        elseif kind=="check" then
            place(view.control,controls,stacked and 0 or inner-28,0,28,28)
            place(view.labelButton,f,0,0,tw,y)
        elseif kind=="color" then
            place(view.control,controls,stacked and 0 or inner-36,0,36,28)
        else place(view.control,controls,0,0,inner,28) end
        local bottom=math.max(y,cy+h)+5
        err:ClearAllPoints()
        err:SetPoint("TOPLEFT",0,-bottom)
        err:SetWidth(w)
        if validText(err:GetText()) then bottom=bottom+err:GetStringHeight()+4 end
        f:SetSize(w,bottom)
        return bottom
    end
    function view.Refresh(discard)
        local reason=disabled(o)
        if discard or stale() or reason then
            dirty=nil
            if view.menu then view.menu.Close() end
        end
        scope=o.scope and o.scope()
        local value=o.get()
        rendering=true
        help:SetText(type(reason)=="string" and reason or o.help or "")
        if not dirty then err:SetText("") end
        if view.reset then view.reset:Update(false,reason) end
        if editable then
            local parts=money and {lib.MoneyParts(value)} or {value}
            if money and not parts[1] then parts={} end
            for i,key in ipairs(keys) do
                local box=view.inputs[key]
                box:EnableMouse(not reason)
                if reason then box:ClearFocus() end
                box:SetAlpha(reason and .48 or 1)
                if not dirty then box:SetText(tostring(parts[i] or "")) end
            end
        elseif kind=="check" then
            view.control:SetChecked(not not value)
            view.control:SetEnabled(not reason)
            view.labelButton:SetEnabled(not reason)
            title:SetAlpha(reason and .5 or 1)
        elseif view.slider then
            view.slider:SetEnabled(not reason)
            view.slider:SetValue(value)
            view.amount:SetText(tostring(value)..(o.unit or ""))
        else
            local text=""
            if kind=="choice" then
                for _,c in ipairs(o.choices) do if c.id==value then text=c.title end end
                if reason then view.menu.Close() end
            elseif kind=="color" then
                view.swatch:SetColorTexture(value[1],value[2],value[3],1)
            end
            view.control.title:SetText(text)
            view.control:Update(false,reason)
        end
        rendering=false
        if width then return view.Layout(width) end
    end
    f:SetScript("OnHide",function()
        if dirty then view.Refresh(true) end
        for _,box in pairs(view.inputs) do box:ClearFocus() end
        if view.menu then view.menu.Close() end
    end)
    view.Refresh()
    return view
end

-- One list produces the overview and exactly the same child IDs in every layout.
function lib.IntegrationPages(title,providers)
    if not validText(title) or type(providers)~="table" then return nil,"providers" end
    if #providers==0 then return {} end
    if not entriesValid(providers,"description") then return nil,"providers" end
    local pages,links={},{}
    for i,p in ipairs(providers) do
        local id="integrations/"..p.id
        links[i]={id=id,title=p.title,description=p.description,status=function()
            local state=p.status and p.status()
            local reason=disabled(p)
            if type(reason)=="string" then return state and state.." · "..reason or reason end
            return state
        end}
        pages[i+1]={id=id,title=p.title,group=title,sub=true,help=p.help,
            render=p.render,path=p.path or {"integrations",p.id},legacy=p.legacy}
    end
    pages[1]={id="integrations",title=title,group=title,render=lib.NewFeaturePage(links)}
    return pages
end

local function escapeFrame(f,close)
    f:EnableKeyboard(true)
    f:SetPropagateKeyboardInput(true)
    f:SetScript("OnKeyDown",function(_,key)
        if InCombatLockdown() then return end
        f:SetPropagateKeyboardInput(key~="ESCAPE")
        if key=="ESCAPE" then close() end
    end)
end

function lib.NewStatus(parent)
    if not parent then return nil,"parent" end
    local f=CreateFrame("Frame",nil,parent)
    local bar=stripe(f)
    local message=label(f,"GameFontHighlight","",12,7,100)
    local run
    local button=action(f,"",function() if run then run() end end)
    local tones={info=cream,warning=gold,error={1,.52,.42},success={.55,.9,.65}}
    local view={frame=f,message=message,button=button}
    function view.Render(w,kind,prefix,text,caption,callback)
        if not tones[kind] or not validText(prefix) or not validText(text)
            or (caption and type(callback)~="function") then return nil,"status" end
        local rgb=tones[kind]
        bar:SetColorTexture(rgb[1],rgb[2],rgb[3],1)
        message:SetWidth(w-24)
        message:SetText(prefix.." · "..text)
        local h=message:GetStringHeight()+14
        run=caption and callback
        button:SetShown(not not run)
        if run then
            button.title:SetText(caption)
            place(button,f,10,h,w-20,28)
            h=h+32
        end
        f:SetSize(w,h)
        return h
    end
    return view
end

function lib.NewWindow(host)
    if type(host)~="table" or not validText(host.title) or type(host.render)~="function" then return nil,"window" end
    if host.actions and type(host.actions)~="table" then return nil,"actions" end
    for _,item in ipairs(host.actions or {}) do
        if type(item)~="table" or not validText(item.title) or type(item.run)~="function" then
            return nil,"action"
        end
    end
    local view={buttons={}}
    local f,surface=windowFrame(host,view)
    local focus
    local title=label(f,"GameFontNormalLarge",host.title,14,13,200)
    title:SetTextColor(unpack(cream))
    surface.text=title
    surface.accent=rule(f,1,40,100,1)
    local scroll,body=viewport(f)
    local status=label(f,"GameFontHighlightSmall","",0,0,100)
    view.scroll,view.body,view.status=scroll,body,status
    function view.Close() f:Hide() end
    view.close=closeButton(f,view,4)
    escapeFrame(f,view.Close)
    for i,item in ipairs(host.actions or {}) do
        view.buttons[i]=action(f,item.title,function()
            if not disabled(item) then item.run(view) end
        end)
    end
    function view.Refresh()
        local w,h=f:GetWidth(),f:GetHeight()
        title:SetWidth(w-62)
        surface.accent:SetWidth(w-2)
        local bottom=h-12
        local count=#view.buttons
        if count>0 then
            local step=(w-36)/count
            bottom=bottom-34
            for i,b in ipairs(view.buttons) do
                b:Update(false,disabled(host.actions[i]))
                place(b,f,12+(i-1)*step,bottom,step-5,30)
            end
        end
        if host.status then
            status:SetText(host.status())
            status:SetWidth(w-44)
            local sh=math.min(status:GetStringHeight()+10,48)
            bottom=bottom-sh
            place(status,f,14,bottom,w-44,sh)
        end
        place(scroll,f,14,50,w-50,bottom-54)
        body:SetWidth(w-50)
        local extent=math.max(1,host.render(body,w-50,view))
        body:SetHeight(extent)
        setOffset(scroll,scroll:GetVerticalScroll(),extent)
    end
    f:SetScript("OnSizeChanged",function() if f:IsShown() then view.Refresh() end end)
    f:SetScript("OnHide",function()
        f:StopMovingOrSizing()
        if host.closed then host.closed(view) end
        if focus and focus:IsVisible() then focus:SetFocus() end
        focus=nil
    end)
    function view.Open(restoreFocus)
        if not f:IsShown() then focus=restoreFocus end
        view.Refresh()
        f:Show()
        f:Raise()
    end
    return view
end

function lib.NewConfirmation(parent)
    if not parent then return nil,"parent" end
    local f=lib.NewPanel(parent)
    f:Hide()
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetPoint("CENTER")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    local title=label(f,"GameFontNormalLarge","",16,16,100)
    local detail=label(f,"GameFontHighlight","",0,0,100)
    local status=lib.NewStatus(f)
    local view={frame=f,status=status}
    local pending
    function view.Close() f:Hide() end
    escapeFrame(f,view.Close)
    f:SetScript("OnHide",function()
        local request=pending
        pending=nil
        f:Hide()
        if request and request.cancel then request.cancel() end
    end)
    view.cancel=action(f,"",view.Close)
    function view.Refresh()
        local r=pending
        if not r then return end
        local ready,why=true
        if r.canConfirm then ready,why=r.canConfirm() end
        if pending~=r then return end
        if ready then why=nil end
        local w=math.min(420,UIParent:GetWidth()-56)
        title:SetWidth(w)
        title:SetText(r.title)
        local y=title:GetStringHeight()+28
        detail:ClearAllPoints()
        detail:SetPoint("TOPLEFT",16,-y)
        detail:SetWidth(w)
        detail:SetText(r.summary)
        y=y+detail:GetStringHeight()+12
        status.frame:SetPoint("TOPLEFT",16,-y)
        y=y+status.Render(w,ready and "warning" or "error",r.label,why or r.reason)+14
        view.cancel.title:SetText(r.cancelTitle or CANCEL)
        view.confirm.title:SetText(r.confirmTitle)
        view.confirm:Update(false,not ready)
        place(view.cancel,f,16,y,w/2-4,32)
        place(view.confirm,f,20+w/2,y,w/2-4,32)
        f:SetSize(w+32,y+48)
        return ready
    end
    view.confirm=action(f,"",function()
        local r=pending
        if not r or not view.Refresh() then return end
        pending=nil
        f:Hide()
        r.confirm()
    end)
    function view.Open(r)
        if pending then return nil,"busy" end
        if not parent:IsVisible() then return nil,"hidden" end
        if type(r)~="table" or type(r.confirm)~="function" then return nil,"request" end
        for _,k in ipairs({"title","summary","label","reason","confirmTitle"}) do
            if not validText(r[k]) then return nil,k end
        end
        pending=r
        f:Show()
        view.Refresh()
        f:Raise()
        return true
    end
    return view
end

-- A filtered snapshot never changes the host's selection or executes its action.
function lib.NewTracker(parent,o)
    if not parent or type(o)~="table" or type(o.items)~="function" then return nil,"tracker" end
    local f=CreateFrame("Frame",nil,parent)
    local scroll,body=viewport(f)
    local empty=label(body,"GameFontHighlight","",8,10,100)
    local view={frame=f,scroll=scroll,rows={},query="",filtered={}}
    local height=46
    local function paint()
        local w=body:GetWidth()
        local start=math.floor(scroll:GetVerticalScroll()/height)
        local count=math.min(#view.filtered-start,math.ceil(scroll:GetHeight()/height)+1)
        for i=1,count do
            local item=view.filtered[start+i]
            local b=view.rows[i] or collectionRow(body)
            view.rows[i]=b
            b:Bind(item.title,function()
                view.selected=item.id
                view.current=item
                paint()
                if o.select then o.select(item.id) end
            end,item.id==view.selected,item.disabledReason)
            place(b,body,0,(start+i-1)*height,w,height-2)
            b.tip=item.tip or item.title..(item.detail and ("\n"..item.detail) or "")
            local tw=w-20
            if item.trailing then
                b.info:SetText(item.trailing)
                b.info:ClearAllPoints()
                b.info:SetPoint("RIGHT",-8,0)
                b.info:SetWidth(w*.3)
                b.info:SetJustifyH("RIGHT")
                b.info:Show()
                tw=tw-w*.3
            end
            b.title:SetPoint("TOPLEFT",10,-6)
            b.title:SetWidth(tw)
            b.title:SetMaxLines(item.detail and 1 or 2)
            if not b.detail then b.detail=label(b,"GameFontHighlightSmall","",10,24,100) end
            b.detail:SetWidth(tw)
            b.detail:SetMaxLines(1)
            b.detail:SetText(item.detail or "")
        end
        for i=math.max(count,0)+1,#view.rows do
            view.rows[i].run=nil
            view.rows[i]:Hide()
        end
        if view.action then
            view.action:Update(false,not view.current or view.current.disabledReason)
        end
    end
    scroll:HookScript("OnVerticalScroll",paint)
    local function filter(offset)
        local matches={}
        view.current=nil
        for _,item in ipairs(view.items or {}) do
            local match
            if o.match then match=o.match(item,view.query)
            else match=(item.title.." "..(item.detail or "")):lower():find(view.query:lower(),1,true) end
            if match then
                matches[#matches+1]=item
                if item.id==view.selected then view.current=item end
            end
        end
        view.filtered=matches
        empty:SetShown(#matches==0)
        empty:SetText(o.empty or "No matches")
        local extent=math.max(1,#matches)*height
        body:SetHeight(extent)
        setOffset(scroll,offset,extent)
        paint()
    end
    if o.run then
        view.action=action(f,o.actionTitle or "Open",function()
            local item=view.current
            if item and not item.disabledReason then o.run(item.id) end
        end)
    end
    if o.search~=false then
        view.search=inputBox(f)
        view.search:SetScript("OnTextChanged",function(box)
            view.query=box:GetText()
            filter(0)
        end)
        view.search:SetScript("OnEscapePressed",function(box) box:SetText(""); box:ClearFocus() end)
    end
    function view.Refresh(w,h)
        local items=o.items()
        if type(items)~="table" or (#items>0 and not entriesValid(items)) then return nil,"items" end
        view.items=items
        if o.selected then view.selected=o.selected() end
        w,h=w or f:GetWidth(),h or f:GetHeight()
        if w<160 or h<120 then return nil,"size" end
        f:SetSize(w,h)
        local top,bottom=0,h
        if view.search then place(view.search,f,6,0,w-12,26); top=32 end
        if view.action then bottom=h-34; place(view.action,f,0,bottom+4,w,30) end
        place(scroll,f,0,top,w-28,bottom-top)
        body:SetWidth(w-28)
        empty:SetWidth(w-44)
        filter(scroll:GetVerticalScroll())
        return true
    end
    return view
end

function lib.NewItemCue(parent,o)
    if not parent or type(o)~="table" then return nil,"cue" end
    local f=action(parent,"",nil)
    local icon=f:CreateTexture(nil,"ARTWORK")
    place(icon,f,6,5,34,34)
    local badge=label(f,"GameFontNormalSmall","",48,24,100)
    local view={frame=f,badge=badge,menu=lib.NewActionMenu(f)}
    local item,shift
    local function tooltip()
        shift=IsShiftKeyDown()
        GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
        GameTooltip:SetText(item.title)
        GameTooltip:AddLine(item.badge,1,.8,.35,true)
        for _,line in ipairs(item.lines or {}) do
            if not line.shift or shift then
                GameTooltip:AddDoubleLine(line.label,line.value,1,.85,.55,1,1,1)
            end
        end
        if not shift and item.hint then GameTooltip:AddLine(item.hint,.8,.8,.8,true) end
        GameTooltip:Show()
    end
    local function leave()
        f:SetScript("OnUpdate",nil)
        if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
    end
    f:SetScript("OnEnter",function()
        if not item then return end
        tooltip()
        f:SetScript("OnUpdate",function()
            if GameTooltip:IsOwned(f) and shift~=IsShiftKeyDown() then tooltip() end
        end)
    end)
    f:SetScript("OnLeave",leave)
    f:SetScript("OnHide",leave)
    f:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f:SetScript("OnClick",function(_,button)
        if not item then return end
        local id=item.id
        if button=="RightButton" and item.actions and o.run then
            leave()
            view.menu.Open(f,item.actions,function(key) o.run(id,key) end)
        elseif button=="LeftButton" and o.select then o.select(id) end
    end)
    function view.Bind(data,w)
        if not entriesValid({data},"badge") or (data.actions and not entriesValid(data.actions)) then
            return nil,"item"
        end
        leave()
        view.menu.Close()
        item=data
        icon:SetTexture(item.icon)
        badge:SetText(item.badge)
        badge:SetTextColor(unpack(item.accent or gold))
        badge:SetWidth(w-54)
        f.title:SetText(item.title)
        place(f.title,f,48,4,w-54,18)
        f:SetSize(w,math.max(44,badge:GetStringHeight()+30))
        return f:GetHeight()
    end
    return view
end

local function form(parent,o)
    local f=CreateFrame("Frame",nil,parent)
    local view={frame=f,rows={}}
    local order={}
    local function add(key,title,kind,options)
        local row=options or {}
        row.title,row.kind,row.strings=collectionText(o,key,title),kind,o.strings
        row.scope=o.scope
        row.get=row.get or function() return o.get(key) end
        local set=row.set or function(v) return o.set(key,v) end
        row.set=function(v)
            local ok,why=set(v)
            if ok~=false then view.Refresh() end
            return ok,why
        end
        view.rows[key]=assert(lib.NewFieldRow(f,row))
        order[#order+1]=key
    end
    local function layout(w,y)
        for _,key in ipairs(order) do
            local row=view.rows[key]
            row.Refresh()
            row.frame:SetPoint("TOPLEFT",0,-y)
            y=y+row.Layout(w)+3
        end
        return y
    end
    return view,add,layout
end

function lib.NewAppearanceEditor(parent,o)
    if not widgetHost(parent,o) or type(o.pick)~="function" or type(o.preview)~="function"
        or type(o.resetPosition)~="function" then return nil,"appearance" end
    local move,why=lib.NewMove(o.move)
    if not move then return nil,why end
    local view,add,layout=form(parent,o)
    local f=view.frame
    local session,owner,width
    local function locked() return o.move.locked()~=false or not o.move.owner() end
    add("color","Background color","color",{pick=o.pick})
    for _,entry in ipairs({{"background","Background"},{"text","Text"},{"icon","Icon"},{"scale","Scale"}}) do
        local scale=entry[1]=="scale"
        add(entry[1],entry[2],"range",{min=scale and 75 or 0,max=scale and 125 or 100,unit="%"})
    end
    add("locked","Lock position","check",{get=o.move.locked})
    local function finish(confirm)
        if not session then return end
        local token=session
        session=nil
        local ok,reason
        if confirm then ok,reason=move.Done(token) else ok,reason=move.Cancel(token) end
        if not ok and o.onError then o.onError(reason) end
        view.Refresh()
    end
    view.move=action(f,collectionText(o,"move","Move preview"),function()
        if not session and not locked() then
            owner=o.move.owner()
            local reason
            session,reason=move.Begin()
            if not session and o.onError then o.onError(reason) end
            if session and not f:IsVisible() then finish(false) end
            view.Refresh()
        end
    end)
    view.reset=action(f,collectionText(o,"resetPosition","Reset position"),function()
        if not session and not locked() then o.resetPosition(); view.Refresh() end
    end)
    view.done=action(f,collectionText(o,"done","Done"),function() finish(true) end)
    view.cancel=action(f,collectionText(o,"cancel","Cancel"),function() finish(false) end)
    f:SetScript("OnHide",function() finish(false) end)
    function view.Refresh(w)
        width=w or width or 320
        if session and (locked() or owner~=o.move.owner()) then finish(false); return f:GetHeight() end
        local y=layout(width,o.preview(f,width)+6)
        for i,b in ipairs({view.reset,view.move,view.cancel,view.done}) do
            b:SetShown((i>2)==(session~=nil))
            b:Update(false,i<=2 and locked())
            place(b,f,(i-1)%2*width/2,y,width/2-4,30)
        end
        f:SetSize(width,y+32)
        return y+32
    end
    return view
end

function lib.NewNotificationPreview(parent,o)
    if not widgetHost(parent,o) or not entriesValid(o.samples,"text") or not entriesValid(o.sounds)
        or type(o.play)~="function" or type(o.preview)~="function" then return nil,"notifications" end
    local view,add,layout=form(parent,o)
    local f=view.frame
    local sample,width=o.samples[1]
    local function muted()
        if not o.get("enabled") then return collectionText(o,"muted","Enable sound to choose a cue.") end
    end
    add("sample","Example","choice",{choices=o.samples,get=function() return sample.id end,
        set=function(id) for _,s in ipairs(o.samples) do if s.id==id then sample=s end end end})
    add("enabled","Play a sound","check")
    add("sound","Sound cue","choice",{choices=o.sounds,disabled=muted})
    local function playable()
        if muted() then return end
        for _,s in ipairs(o.sounds) do
            if s.id==o.get("sound") and not s.disabledReason and not s.silent then return s.id end
        end
    end
    view.play=action(f,collectionText(o,"play","Play"),function()
        local id=playable()
        if id then o.play(id) end
    end)
    view.preview=action(f,collectionText(o,"preview","Preview toast"),function() o.preview(sample) end)
    view.stack=lib.NewToastStack(f,240,1)
    function view.Refresh(w)
        width=w or width or 320
        view.stack.SetWidth(width)
        assert(view.stack.Render({sample},1,1,1))
        local y=layout(width,view.stack.height+6)
        view.play:Update(false,not playable())
        place(view.play,f,0,y,width/2-4,30)
        place(view.preview,f,width/2,y,width/2,30)
        f:SetSize(width,y+32)
        return y+32
    end
    return view
end
