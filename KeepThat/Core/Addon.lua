local addonName, ns = ...

local addon = LibStub("AceAddon-3.0"):NewAddon(addonName, "AceEvent-3.0", "AceConsole-3.0")
ns.addon = addon

function addon:OnInitialize()
    ns.Presentation.KeepBlack(_G.KeepThatDB)
    self.db = LibStub("AceDB-3.0"):New("KeepThatDB", ns.defaults, true)
    self.db.global.classicStart = true
    -- First, so the restored profile is the one the presentation upgrade runs on (SetProfile replaces it).
    local oldKey = ns.Adapter.LegacyCharacterKey()
    ns.ProfileKey.Migrate(self.db, oldKey)
    ns.ProfileKey.Rename(self.db, oldKey)
    ns.Presentation.Migrate(self.db.profile)
    -- Profession names in KeepThat's own text come from the client, so they match the game's language
    -- with no translation file needed.
    ns.Wording.UseClientNames(ns.Adapter.ProfessionDisplayNames())
    ns.Slash.Register(self)
    -- Feature modules register a starter in ns.starters (UI/Tooltip.lua, UI/Toast.lua, Integrations/...).
    for _, start in ipairs(ns.starters or {}) do
        local ok, err = pcall(start, self)
        if not ok and ns.Log then ns.Log.Failure("start", err) end
    end
end

-- Registers only events the client has: registering a removed event raises a Lua error.
-- When the client cannot say, try it and drop the error.
function ns.Listen(target, event, fn)
    if ns.Adapter.EventKnown(event) == false then return false end
    return (pcall(target.RegisterEvent, target, event, fn))
end

-- A profession rank changed: counts and leveling marks depend on it. SKILL_LINES_CHANGED checks the
-- visible ranks and a skill chat message ("Your skill in Tailoring has increased") every rank
-- (Context.SkillsChanged); a learned spell always refreshes. Newer clients renamed LEARNED_SPELL_IN_TAB to
-- LEARNED_SPELL_IN_SKILL_LINE.
function addon:OnEnable()
    -- The last line of a login burst, and unlike the others it differs on every login: CheckThat finds where a
    -- step began by matching the log's last lines, and two identical login blocks looked like "nothing new".
    if ns.Log then ns.Log.Record("core", ("login %s %s session=%s"):format(tostring(ns.version), tostring(ns.client), tostring(ns.Adapter.ServerTime() or 0))) end
    ns.Listen(self, "SKILL_LINES_CHANGED", function() ns.Context.SkillsChanged() end)
    ns.Listen(self, "CHAT_MSG_SKILL", function() ns.Context.SkillsChanged(true) end)
    local invalidate = function() ns.Context.Invalidate() end
    for _, event in ipairs({ "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE" }) do
        ns.Listen(self, event, invalidate)
    end
    if ns.Tooltip and ns.Tooltip.Attach then ns.Tooltip.Attach() end
    if ns.Toast and ns.Toast.Join then
        local ok, err = pcall(ns.Toast.Join)
        if not ok and ns.Log then ns.Log.Failure("toast", err) end
    end
    if ns.Context.AnswerMessages then ns.Context.AnswerMessages() end
    ns.Context.ready = true
end

function addon:OnDisable()
    if ns.Tooltip and ns.Tooltip.Detach then ns.Tooltip.Detach() end
end

-- Feature files call ns.Start(fn) at load; fn(addon) runs once saved settings are ready.
function ns.Start(fn)
    ns.starters = ns.starters or {}
    ns.starters[#ns.starters + 1] = fn
end
