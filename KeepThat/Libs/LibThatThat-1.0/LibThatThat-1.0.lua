local stub = _G.LibStub
if type(stub) ~= "table" or type(stub.minor) ~= "number" or not (stub.minor >= 2)
    or type(stub.GetLibrary) ~= "function" or type(stub.NewLibrary) ~= "function"
    or type(stub.libs) ~= "table" or type(stub.minors) ~= "table" then
    return nil, "LibStub 2 required"
end
local lib = stub:NewLibrary("LibThatThat-1.0", 5)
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

function lib.NewSettings(parent, width, pages)
    if not parent or not atLeast(width, 400) or not entriesValid(pages, "scope") then
        return nil, "settings"
    end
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
    view.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    view.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    view.close:SetScript("OnClick", view.Close)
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

local paneType = "LibThatThatSettingsPane"
local rows = "LibThatThatRowsV1"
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
            row.text = label(row,"GameFontHighlight","",8,0,100)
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
            local caption = widget.label
            local split = width >= 400 and (widget.type=="Dropdown" or widget.type=="EditBox"
                or widget.type=="Slider") and caption and caption:GetText()
            local w = split and math.floor(width*.46) or width-16
            if split or (caption and pane.restore[caption]) then
                if split and not pane.restore[caption] then pane.restore[caption]=caption:GetAlpha() end
                if pane.restore[caption] then caption:SetAlpha(split and 0 or pane.restore[caption]) end
            end
            row.text:SetShown(not not split)
            if split then
                row.text:SetWidth(width-w-28)
                row.text:SetText(split)
            end
            widget:SetWidth(w)
            h = math.max(frame:GetHeight()+12,split and row.text:GetStringHeight()+16 or 0)
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT",content,"TOPLEFT",width-w-8,-y-6)
            frame:Show()
            if split then
                row.text:ClearAllPoints()
                row.text:SetPoint("LEFT",8,0)
                row.text:SetAlpha(widget.disabled and .5 or 1)
            end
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
            lines={},restore={},cards={},decks={}}
        pane.content:SetAllPoints(frame)
        function pane:OnAcquire() self.frame:Show() end
        function pane:ReleaseChildren()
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

local function buildWindow(host, gui, registry, dialog, view)
    registerPane(gui)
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
    local exit = action(f,"X",function() view.Close() end)
    exit:SetPoint("TOPRIGHT",-12,-12)
    exit:SetSize(30,30)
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
    for i,page in ipairs(host.pages) do
        local id = page.id
        pages[id],order[i],names[id] = page,id,page.title
        local b = action(list,page.title,function() view.Select(id) end)
        if page.group and page.group~=lastGroup then
            b.group = label(list,"GameFontNormalSmall",page.group,0,0,150)
        end
        lastGroup = page.group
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
        if key=="ESCAPE" then view.Close()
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
            for _,p in ipairs(host.pages) do
                local b = links[p.id]
                if b.group then
                    b.group:ClearAllPoints()
                    b.group:SetPoint("TOPLEFT",10,-top-10)
                    top = top+18+b.group:GetStringHeight()
                end
                local indent = p.sub and 14 or 0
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
            local height = page.render(body,w-26,view)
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
    local ok,reason = pcall(buildWindow,host,gui,registry,dialog,view)
    if not ok then
        if view.frame then view.frame:Hide() end
        return nil,reason
    end
    return view
end
