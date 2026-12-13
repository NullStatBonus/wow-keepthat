local stub = _G.LibStub
if type(stub) ~= "table" or type(stub.minor) ~= "number" or not (stub.minor >= 2)
    or type(stub.GetLibrary) ~= "function" or type(stub.NewLibrary) ~= "function"
    or type(stub.libs) ~= "table" or type(stub.minors) ~= "table" then
    return nil, "LibStub 2 required"
end
local lib = stub:NewLibrary("LibThatThat-1.0", 3)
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
            or not validText(item.title) or not validText(item[field]) then return false end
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
function lib.NewActions(parent, width, actions)
    if not parent or not atLeast(width, 96) or type(actions) ~= "table" or #actions < 1
        or width < 96*#actions-8 then return nil, "actions" end
    local seen = {}
    for i = 1, #actions do
        local action = actions[i]
        if type(action) ~= "table" or not validText(action.id) or seen[action.id]
            or not validText(action.title) or type(action.run) ~= "function" then return nil, "action" end
        seen[action.id] = true
    end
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
