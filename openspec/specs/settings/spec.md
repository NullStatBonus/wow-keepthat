# settings Specification

## Purpose

Defines KeepThat's settings pages, their defaults, the per-material review, and the slash and debug commands, so the player controls what is marked and how.

## Requirements

### Requirement: Settings pages
The addon SHALL register KeepThat under Options > AddOns with Home, Materials, Integrations, Appearance, Advanced, Profiles and About, in that order, using shared launchers. `/kt` and `/kt settings` SHALL open Home. Appearance SHALL own category colors, icon tint strength, toast sound and channel, window theme and look, and the size, color, opacity and position of notices, in the tabs Theme, Notices, Tooltip and tint, and Sound, in that order; Home SHALL retain what to mark and where to show it. Profiles SHALL manage the current AceDB database. Advanced SHALL contain diagnostics.

#### Scenario: Open settings
- **WHEN** the player types `/kt` or `/kt settings`
- **THEN** KeepThat opens on Home and Appearance is reachable

#### Scenario: Appearance relocation
- **WHEN** the player opens Appearance after upgrading
- **THEN** existing category colors and tint strength remain and are editable

#### Scenario: Named profiles
- **WHEN** the player opens Profiles
- **THEN** the player can create, choose, copy, reset and delete profiles with confirmation before destructive actions
- **AND** the temporary test profile is excluded and test mode prevents profile edits

#### Scenario: Preview from Appearance
- **WHEN** the player previews a toast, tooltip or tint
- **THEN** the sample appears without changing live loot

### Requirement: Defaults
A new install SHALL default to: endgame materials on, leveling materials off, tooltip line on, loot toast off, toast sound Auction open, toast sound channel Master, login reminder on, recipe order Learned first, icon mask off, endgame color purple, leveling color green, and "Show marks in" with bags, bank and merchant checked.

#### Scenario: First login
- **WHEN** the addon loads with no saved settings
- **THEN** every setting has the default listed above

#### Scenario: Upgrade
- **WHEN** a player with saved settings from an earlier version loads this version
- **THEN** the toast sound is Auction open, the channel is Master, the recipe order is Learned first, and every earlier setting keeps its saved value

### Requirement: Settings apply without reload
Every change on Home, Materials, Integrations and Appearance, and every corresponding slash setter, SHALL take effect immediately or on the next normal tooltip, toast or bag refresh without reload. Profile changes SHALL refresh all dependent presentation state.

#### Scenario: Turn on leveling materials
- **WHEN** leveling materials are enabled and the player hovers a leveling material
- **THEN** the tooltip shows its Leveling line without reload

#### Scenario: CLI presentation change
- **WHEN** a valid setter is used
- **THEN** the settings page reflects the same value without reload

### Requirement: Materials review
Materials SHALL default to Tree and list each material once per profession. The list SHALL follow the Home checkboxes (only the enabled categories, or all when neither is). Category swatches SHALL use the tint colors. A material page SHALL show the icon and name, a keep toggle per category it is in, its uses, counts, recipes, stock and one Wowhead copy button, and no data source.

#### Scenario: Review a material in both categories
- **WHEN** the player opens Materials > Blacksmithing > Thorium Bar, an endgame and leveling material
- **THEN** the page shows its icon, its name, "Keep for endgame" and "Keep for leveling", one Used for line per category, How many, the recipes, Your stock and one Copy Wowhead link button

#### Scenario: Copy a link
- **WHEN** the player clicks the item's Wowhead button
- **THEN** a box opens with the item's Wowhead link selected, ready to copy with Ctrl+C

#### Scenario: The list follows Home
- **WHEN** leveling materials are off and endgame materials are on
- **THEN** leveling-only materials and professions left empty are not listed

#### Scenario: Nothing marked
- **WHEN** both categories are off on Home
- **THEN** every material is listed with a note that none are marked

#### Scenario: Export per category
- **WHEN** the player opens a profession page with both endgame and leveling materials
- **THEN** it offers "Export endgame list" and "Export leveling list"

### Requirement: Loot toast position
The Notices tab on Appearance SHALL show the shared LibThatThat controls for size, color, opacity, position and lock, for KeepThat alone or for all compatible addons, between KeepThat's own rows (on/off and preview above, sound below). KeepThat SHALL offer no second control for them.

#### Scenario: Open Notices
- **WHEN** the player opens Appearance > Notices
- **THEN** the on/off switch, the preview, the shared controls and the sound picker show in that order

#### Scenario: Change only KeepThat
- **WHEN** KeepThat has its own group and the player changes its size
- **THEN** notices of other addons keep their size

#### Scenario: Move the toasts
- **WHEN** the player gives KeepThat its own place on Notices, moves it and selects Done
- **THEN** later toasts appear at the new place

#### Scenario: Cancel move
- **WHEN** the player cancels a move on Notices
- **THEN** the original place returns

### Requirement: Material toggles survive catalog updates
Toggles the player changed SHALL be kept across addon updates. Materials newly added to the catalog SHALL start on.

#### Scenario: Update adds a material
- **WHEN** an addon update adds a new endgame material and the player had turned off another one
- **THEN** the new material is on and the one the player turned off stays off

### Requirement: Integrations page
On Forever the Integrations page SHALL list Baganator, Bagnon, EllesmereUI Bags, Auctionator and DFL Profession Journal, show for each the status Available, Not installed or Turned off, or a short error, and give each a check box, on by default.

#### Scenario: Addon not installed
- **WHEN** Bagnon is not installed on Forever
- **THEN** its page says Not installed and its toggle has no effect

#### Scenario: Unavailable providers
- **WHEN** the player opens Integrations on Era
- **THEN** one notice replaces all provider controls and pages

### Requirement: Integrations on WoW Forever only in this version
On Classic Era, the addon SHALL not run any integration with another addon, except the CheckThat integration, which carries test evidence only and runs on both clients. The Integrations page SHALL say that integrations are not yet available on Classic Era. All other features SHALL work on Classic Era.

#### Scenario: Bag addon on Classic Era
- **WHEN** Baganator is installed on Classic Era and the icon mask is on
- **THEN** Baganator shows no overlay, Blizzard's own bags do, and the Integrations page says integrations are not yet available on Classic Era

#### Scenario: CheckThat on Classic Era
- **WHEN** CheckThat is installed on Classic Era
- **THEN** the CheckThat integration runs, and the Integrations page still says integrations are not yet available on Classic Era

### Requirement: Material stock on its page
Each material page SHALL show "Your stock" with the realm-and-faction total split between this character and others. List every holder on a separate line, this character first, then others by count. Show the age of each other holder's oldest counted source in grey. Do not ask players to open the bank or mailbox. With no holders, show none owned only for complete totals. Otherwise show none counted yet.

#### Scenario: Stock across characters
- **WHEN** a route still needs 40 Runecloth, this character has 12 in bags and 8 in the bank, Bankmule has 30 in the bank, Hunter has 5 in the mailbox, and every bank and mailbox is counted
- **THEN** the page shows `55 owned - 20 on this character, 35 on your other characters`, a line for each of the three characters, and "You have enough."

#### Scenario: Nobody holds it
- **WHEN** no character in scope holds the material and every bank and mailbox is counted
- **THEN** the section says the player has none, with no per-character lines

#### Scenario: Nobody holds it so far
- **WHEN** no counted source holds the material and some bank or mailbox in scope is not counted
- **THEN** the section says `None counted yet.`, with no per-character lines

### Requirement: Still to get across characters
A leveling page SHALL show how many are still to get: the count still needed minus the realm-and-faction total, as a range when the guides differ, or that the player has enough. While the total is incomplete, the still-to-get line SHALL be hidden. An endgame page SHALL show what each leveling route still needs of the item when it is also a leveling material.

#### Scenario: Leveling material with some in the bank
- **WHEN** a route still needs 40 Linen Cloth, the player has 10 in bags and 15 in the bank, no other character holds any, and every bank and mailbox is counted
- **THEN** the page shows `This character: 10 in bags, 15 in the bank` and "Still to get: 15"

#### Scenario: Enough on hand
- **WHEN** the total is at least the top of the range and every bank and mailbox is counted
- **THEN** the page says "You have enough."

#### Scenario: Incomplete total
- **WHEN** a route still needs 40 Linen Cloth and another character's mailbox has not been counted
- **THEN** the still-to-get line is hidden and no note explains why

### Requirement: Sample visuals on demand
`/kt demo` SHALL retain three sample loot toasts (endgame, leveling and both) where loot toasts show and a native tooltip at the mouse for a random real material with realistic sample profession skills and bag counts, whatever the real feature settings are, and SHALL include an isolated tint sample. It SHALL follow visual-preview safety and restoration rules. `/kt preview <kind>` SHALL target one surface; existing `/kt test toast`, `tooltip` and `copy` SHALL remain supported.

#### Scenario: One explicit test
- **WHEN** `/kt test toast`, `/kt test tooltip` or `/kt test copy` is used
- **THEN** only that element appears; `/kt test` without a kind lists kinds

#### Scenario: Toasts turned off
- **WHEN** loot toasts are off and `/kt demo` is run
- **THEN** three sample toasts appear and fade without enabling real toasts or consuming session deduplication

### Requirement: Debug report
`/kt debug on` SHALL start recording diagnostics and `/kt log` SHALL show a copyable report with the client, version, build, scope category, test and recording state, relevant switches, stock coverage, integration states, last failure category and library versions. The report SHALL exclude identities, custom profile names, run IDs, arbitrary settings, raw errors and log history.

#### Scenario: Report after an integration failure
- **WHEN** an integration was disabled after a failure and the player types `/kt log`
- **THEN** the report names that integration and gives a safe failure category

#### Scenario: Report with CheckThat loaded
- **WHEN** CheckThat is loaded and the player types `/kt log`
- **THEN** the report lists the CheckThat integration and its state with the other integrations

#### Scenario: Same summary on either copy path
- **WHEN** diagnostics contain names, old log entries and private fields
- **THEN** Settings and both slash aliases present identical reviewed text on either renderer and leave the originals unchanged

#### Scenario: Bank and mailbox coverage
- **WHEN** a bank or mailbox is missing or unavailable
- **THEN** the report separates each source and its availability from measured zero, and local stock status keeps character details

### Requirement: Settings saved per account with profiles
Settings SHALL be saved for the whole account by default, with the option to use a per-character profile. A character's profile choice SHALL survive a change in how the settings library names characters (WoW Forever drops the realm and adds the surname): the choice saved under the earlier name SHALL apply once, and SHALL NOT replace a choice already made under the new name.

#### Scenario: Second character
- **WHEN** the player logs into another character on the same account with default profile settings
- **THEN** that character uses the same KeepThat settings

#### Scenario: Forever character keeps its own profile after the library update
- **WHEN** a WoW Forever character that used its own profile under the earlier character name logs in with a library that uses the new name
- **THEN** that character still uses its own profile with the same values, and the other characters still use the shared settings

#### Scenario: Restored only once
- **WHEN** that character has been restored, then the player switches it to the shared settings and logs in again
- **THEN** it stays on the shared settings

#### Scenario: Choice under the new name is kept
- **WHEN** the character already has its own profile chosen under the new name and an earlier choice under the old name
- **THEN** the choice under the new name stays

#### Scenario: Classic Era unchanged
- **WHEN** a Classic Era character logs in and the character name did not change
- **THEN** its profile choice and all saved settings are left exactly as they were

### Requirement: Material search
The Materials page SHALL have a session-only search input that filters materials and professions by literal, case-insensitive client or English item names, reports no matches, and can be cleared from the Materials page or any profession page. `/kt find <name>` SHALL open a single matching path, open Materials filtered to the query for several, report none, or say which Home checkbox shows a hidden match.

#### Scenario: Filter materials
- **WHEN** the player enters part of an item name and presses Enter on the Materials page
- **THEN** only matching materials and nonempty professions remain, or a neutral no-match sentence appears

#### Scenario: Clear a search
- **WHEN** the player clicks Clear search on the Materials page or a profession page
- **THEN** all materials return

#### Scenario: Find one material path
- **WHEN** the player types `/kt find <name>` and exactly one path matches
- **THEN** settings open on that material page

#### Scenario: Find several material paths
- **WHEN** several paths match `/kt find <name>`, for example Arcanite Bar under Blacksmithing and Engineering
- **THEN** the KeepThat window opens on Materials with the search set to the name, only the professions with a match are expanded, and nothing is listed in chat

#### Scenario: Find only hidden materials
- **WHEN** several paths match `/kt find <name>` and the Home checkboxes hide all of them
- **THEN** chat says which Home checkbox shows them, and settings do not open

#### Scenario: Find no material
- **WHEN** no paths match `/kt find <name>`
- **THEN** chat reports that no material matches

#### Scenario: Find without a name
- **WHEN** the player types `/kt find` without a name
- **THEN** chat shows usage

### Requirement: Materials launcher in the game's Settings window
In the game's Settings window, the Materials entry under KeepThat SHALL be a short launcher page with an explanation and an "Open KeepThat" button, not the Materials tree. The button SHALL close the game's Settings window and open the standalone KeepThat window on Materials. The other five KeepThat entries SHALL show their full pages there.

#### Scenario: Materials from the game's Settings window
- **WHEN** the player opens Options > AddOns > KeepThat > Materials
- **THEN** the page explains that materials are reviewed in the KeepThat window and offers "Open KeepThat", and no material tree is shown there

#### Scenario: Open KeepThat from the launcher
- **WHEN** the player clicks "Open KeepThat" on that page
- **THEN** the game's Settings window closes and the standalone KeepThat window opens on Materials

#### Scenario: Leaving the launcher is instant
- **WHEN** the player moves from the Materials entry to another KeepThat entry in the game's Settings window
- **THEN** the other page opens without a noticeable pause

### Requirement: Materials professions start collapsed
The shared browser SHALL preserve expanded groups for the session. A deep link SHALL expand the requested path.

#### Scenario: Professions start collapsed
- **WHEN** the player expands Blacksmithing and Tailoring, closes the inspector and returns to Tree
- **THEN** Materials preserves the session’s expanded professions

#### Scenario: Find opens one profession
- **WHEN** the player uses `/kt find` on a name that matches one material under one profession
- **THEN** that profession is expanded, with the material selected

### Requirement: AddOns list icon
Both TOC files SHALL name the same KeepThat icon with `## IconTexture:`, and the named file SHALL ship inside the addon folder as a square, power-of-two TGA with an alpha channel.

#### Scenario: Icon in the AddOns list
- **WHEN** the player opens the game's AddOns list on Classic Era or WoW Forever
- **THEN** KeepThat shows its badge icon next to its name

### Requirement: Login reminder setting
Home SHALL have a "Login reminder" checkbox under "Notices", after "Show notices on screen" and before "Icon tint". Its hover text SHALL be "Remind you at login when a character's bank or mailbox is not counted." It SHALL control the character-stock login reminder and SHALL be the same setting as `/kt set stock.reminder`. The "displays are off" note on Home SHALL NOT consider it.

#### Scenario: Turn the reminder off
- **WHEN** the player clears "Login reminder" on Home
- **THEN** `/kt get stock.reminder` returns `off` and no reminder prints at the next login

### Requirement: Toast sound picker
Appearance > Sound SHALL offer a Sound cue picker listing None, then Auction open, Level up, Quest complete, Ready check, Raid warning, PvP queue ready, Murloc aggro, Bell toll (Alliance), Bell toll (Horde) and Battle.net toast, then any sounds registered with LibSharedMedia-3.0, labeled as sound packs, when another addon provides that library. Choosing a sound SHALL save it silently. Play SHALL audition an available sound once. The picker SHALL work without LibSharedMedia.

#### Scenario: No library
- **WHEN** no installed addon provides LibSharedMedia-3.0 and the player opens the Sound picker
- **THEN** it lists None and the ten built-in sounds, and no error appears

#### Scenario: Sound packs present
- **WHEN** another addon registers a sound named "Air Horn" with LibSharedMedia-3.0
- **THEN** the picker also lists "Air Horn (sound pack)" after the built-in sounds

#### Scenario: Audition
- **WHEN** the player chooses Level up in the picker
- **THEN** Level up is saved and the sound plays only when the player presses Play

#### Scenario: Saved pack missing
- **WHEN** the saved sound is a sound pack that is no longer installed and the player opens the picker
- **THEN** the shared picker identifies the unavailable pack, live loot falls back to Auction open and the saved choice remains unchanged

### Requirement: Toast sound channel
Appearance > Sound SHALL offer a Volume channel picker with Master and Sound effects. Master SHALL play even when the game's sound effects are turned off.

#### Scenario: Sound effects off
- **WHEN** the channel is Master, the game's sound effects are off, and a new toast appears
- **THEN** the toast sound is heard

#### Scenario: Sound effects channel
- **WHEN** the player chooses Sound effects and turns off the game's sound effects
- **THEN** new toasts are silent

### Requirement: Character profile follows the new character name
When WoW Forever changes the character name used by the settings library, the addon SHALL move the personal profile once at load. Preserve its values and active choice. Move only when the new name has no profile and no other character references the old one. Never overwrite an existing profile. Turning "This character" off and on SHALL restore the same values.

#### Scenario: Character using its own profile
- **WHEN** a WoW Forever character uses its own profile saved under the earlier name and logs in
- **THEN** it uses a profile under its new name with the same values, and the earlier-named profile is gone

#### Scenario: Toggle off and on keeps the settings
- **WHEN** that character turns "This character" off and then on again
- **THEN** it gets its own settings back, not defaults

#### Scenario: Character on the shared settings
- **WHEN** a WoW Forever character is on the shared settings and a profile saved under its earlier name exists
- **THEN** it stays on the shared settings, and turning "This character" on brings back that profile's values

#### Scenario: Profile under the new name already exists
- **WHEN** profiles exist under both the earlier and the new name
- **THEN** both are left unchanged and the character keeps the profile it was using

#### Scenario: Another character still uses the earlier-named profile
- **WHEN** two WoW Forever characters share a first name on one realm, one of them uses the earlier-named profile, and the other logs in first
- **THEN** the profile is not moved, the other character keeps its own choice, and the first character still has its settings at its next login

#### Scenario: Classic Era
- **WHEN** a Classic Era character logs in
- **THEN** its profiles and profile choice are unchanged

### Requirement: Recipe order setting
When recipe status can be recorded, Home SHALL show a "Recipe order" choice under "Tooltip line", with Learned first, Not learned first, and Highest skill first. It SHALL be disabled while the tooltip line is off, and it SHALL keep its saved value. A change SHALL show on the next Shift tooltip without a reload.

#### Scenario: Change the order
- **WHEN** the player picks Not learned first and holds Shift over Runecloth
- **THEN** the Tailoring recipe lines list not-learned recipes first

#### Scenario: Tooltip line off
- **WHEN** the tooltip line is off on a supported client
- **THEN** "Recipe order" is shown but disabled, and its value stays the same

#### Scenario: No recipe recording
- **WHEN** the game cannot report learned recipes
- **THEN** the choice stays hidden and the saved order is preserved

### Requirement: Estimate leveling cost setting
On Forever, Integrations SHALL show "Estimate leveling cost" under "Auctionator options" immediately below Auctionator. It starts off. Changes apply immediately to Shopping lists and Shift tooltips. Show help about both while enabled. Disable it and explain why when the integration is off, Auctionator or prices are missing, or an earlier error prevents estimation. Include the value in the debug report.

#### Scenario: Default off
- **WHEN** a player installs the addon or updates from a version without this setting
- **THEN** the setting is off and no estimate shows

#### Scenario: Turned on
- **WHEN** Auctionator is available and the player turns the setting on
- **THEN** each profession with leveling materials in Shopping lists shows the estimate or stock warning beside the export actions without a reload

#### Scenario: Tooltip follows the setting
- **WHEN** the player turns the setting on and holds Shift over a direct purchase with complete stock and an outstanding need
- **THEN** its leveling block shows the cost line, and turning the setting off removes it

#### Scenario: Integration off
- **WHEN** the player turns the Auctionator integration off
- **THEN** the setting is disabled, says why, and no estimate shows

#### Scenario: Debug report
- **WHEN** the player types `/kt log`
- **THEN** the report lists the value of the setting

### Requirement: Shared Materials views
KeepThat SHALL offer Tree by default, Ledger and Gallery with the same profession paths, queries, item marks and inspection. Only deliberate view changes SHALL save the profile preference. Incomplete stock SHALL have no numeric shortage.

#### Scenario: Shared material
- **WHEN** the player changes a mark and switches view or profession
- **THEN** the same category and item keep the edit and other marks stay unchanged

#### Scenario: Older provider
- **WHEN** the active library lacks collection support
- **THEN** the shared window explains the failure and allows Retry or another page

#### Scenario: First Tree visit
- **WHEN** the player opens Tree without a selection or search
- **THEN** a learned visible profession opens first, falling back to the first visible group

#### Scenario: Shopping return

- **WHEN** a player opens Shopping lists from a material and returns
- **THEN** the same browser restores its filter and item without exporting or stealing keyboard focus

### Requirement: Shared settings controls
KeepThat SHALL align ordinary fields, group tint locations, offer integration pages and preserve saved settings.

#### Scenario: Safe preview
- **WHEN** a player selects a sound or previews a toast
- **THEN** audio stays silent until Play and no loot event is queued

#### Scenario: Position reset
- **WHEN** the player resets the position on Notices
- **THEN** no KeepThat setting changes

### Requirement: Integrations launcher routing
The Integrations launcher SHALL keep its label and position on both clients. On Forever it SHALL use the same provider selection as opening Integrations directly.

#### Scenario: Provider detected after login
- **WHEN** only Auctionator is detected after the game has registered KeepThat and the player opens Integrations
- **THEN** Forever opens Auctionator and Era opens its Integrations information page
