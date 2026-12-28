-- Saved settings and their defaults (spec settings, "Defaults"; design D8). AceDB fills in missing keys,
-- so a setting added later starts at its default. Material toggles store only what the player turned
-- off, so materials added in an update start on.
local _, ns = ...

ns.defaults = {
    profile = {
        endgame = true,          -- mark endgame materials
        leveling = false,        -- mark leveling materials
        tooltip = true,          -- the tooltip line (the main feature)
        toast = false,           -- loot toast
        toastPosition = { point = "TOP", x = 0, y = -140 }, -- where the newest toast shows; older ones stack above
        toastScale = 1,
        toastLocked = false,
        toastSound = "auction",  -- Model/Sounds.lua key; "none" is silent
        toastSoundChannel = "Master", -- or "SFX"
        maskOpacity = 0.5,        -- icon tint strength (OLED: dimmable)
        mask = false,            -- icon tint
        colors = {
            background = { r = 0, g = 0, b = 0 },
            endgame = { r = 0.64, g = 0.21, b = 0.93 },   -- purple (epic quality color)
            leveling = { r = 0.12, g = 1.00, b = 0.00 },  -- green (uncommon quality color)
        },
        -- Where the icon tint shows ("Show marks in"); all on by default. The merchant covers its buyback tab.
        locations = { bags = true, bank = true, merchant = true },
        disabled = { endgame = {}, leveling = {} },       -- [itemID] = true for materials turned off
        integrations = { baganator = true, bagnon = true, ellesmereui = true, auctionator = true, professionjournal = true },
        stockReminder = true,    -- login reminder when a bank or mailbox is not counted
        estimateLevelingCost = false, -- Auctionator: leveling cost estimate on profession pages and in the Shift tooltip
        recipeOrder = "learned", -- Shift recipe lines: "learned", "unlearned" or "skill" first (Model/RecipeKnowledge.lua)
        theme = "classic",       -- window colors: "classic", "black" or a LibThatThat theme id
        look = {},               -- size, opacity and colors of the windows, and whether they share a theme (LibThatThat)
        debug = false,
    },
    global = {
        log = {},                -- debug log lines (Debug/Log.lua)
        -- stock: per-character stock (Model/Stock.lua), created by Core/Stock.lua at login, not here
        -- recipes: [realm][name][profession] = { complete, known, at } (Core/Recipes.lua), created on first read
    },
}
