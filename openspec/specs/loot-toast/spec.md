# loot-toast Specification

## Purpose

Defines the optional short pop-up shown when the player loots a marked material, and how repeated pickups are combined so it never becomes spam.

## Requirements

### Requirement: Toast off by default
The loot toast SHALL be off by default and SHALL appear only when the player has turned it on.

#### Scenario: Default settings
- **WHEN** settings are default and the player loots Arcanite Bar
- **THEN** no toast appears

### Requirement: Toast on looting a marked item
When enabled, marked loot SHALL send one LibThatThat shared notice with the item icon, neutral name and count, and secondary text coloring only category words. Name both categories when applicable and match the tooltip recommendation. The notice SHALL have the stable type `marked_loot`, category `loot` and normal urgency, so it also shows in combat. LibThatThat SHALL own its size, opacity, stripe, timing and fade.

#### Scenario: Loot a marked item
- **WHEN** enabled toasts receive one looted Arcanite Bar
- **THEN** a notice shows the icon, neutral Arcanite Bar x1 title and Endgame category in its configured color with Blacksmithing, then fades

#### Scenario: Loot in combat
- **WHEN** a marked item is looted in combat
- **THEN** its toast shows with its sound

#### Scenario: Loot an unmarked item
- **WHEN** an unmarked item is looted
- **THEN** no toast appears

#### Scenario: Gradual fade
- **WHEN** a toast's reading time ends
- **THEN** it fades out without input

#### Scenario: Long subtitle
- **WHEN** the localized subtitle does not fit the baseline geometry
- **THEN** the toast expands without hiding its category or recommendation

#### Scenario: Not a loot
- **WHEN** a marked item arrives by purchase, mail, trade or crafting
- **THEN** no toast appears

#### Scenario: Muted
- **WHEN** the player muted KeepThat or its category on Notices
- **THEN** no toast appears, no sound plays and KeepThat draws no toast of its own

#### Scenario: Library without shared notices
- **WHEN** the active library has no `RegisterNotices`
- **THEN** KeepThat draws its own toast at the saved place

### Requirement: One toast per item per session
Each item SHALL produce at most one toast per game session. Later pickups of the same item while its toast is showing SHALL add to its count; pickups after it faded SHALL show nothing.

#### Scenario: Second pickup while showing
- **WHEN** the player loots 2 Thorium Ore while the Thorium Ore toast still shows `x3`
- **THEN** the same toast shows `x5` and no second toast appears

#### Scenario: Pickup after fading
- **WHEN** the Thorium Ore toast has faded and the player loots more Thorium Ore in the same session
- **THEN** no toast appears

#### Scenario: New session
- **WHEN** the player logs in again or reloads the UI and loots Thorium Ore
- **THEN** a toast appears again

### Requirement: Toasts stay out of the way
Toasts SHALL not take mouse input away from the game world and SHALL share one stack with notices from other joined addons, at the place and with the number of rows chosen on Notices. Others SHALL wait and show as earlier ones fade. Each group, also KeepThat's own, SHALL show at most three at once until the player chooses another number.

#### Scenario: Many items at once
- **WHEN** the player loots five different marked items at once with default Notices settings
- **THEN** at most three notices show, and the others show as earlier ones fade

#### Scenario: Newer toast arrives
- **WHEN** a toast is showing and the player loots a different marked item
- **THEN** both toasts are readable without overlap

#### Scenario: Oldest toast fades
- **WHEN** three toasts show and one fades away
- **THEN** a waiting toast can take the free row

#### Scenario: Another addon's notice
- **WHEN** another joined addon shows a notice and the player loots a marked item
- **THEN** both show in one stack without overlap

#### Scenario: Toast turned off
- **WHEN** the player turns the loot toast off while a toast waits or shows
- **THEN** that toast goes away

### Requirement: Toast sound
When the loot toast is on and a newly looted marked item is accepted for a toast (shown now or waiting its turn), the addon SHALL play the chosen toast sound once on the chosen channel at that moment. Adding to an existing toast's count SHALL be silent. With the loot toast off, no sound SHALL play. The default SHALL be the game's auction house opening sound on the Master channel.

#### Scenario: First pickup
- **WHEN** toasts are on with default settings and the player loots Thorium Ore for the first time this session
- **THEN** the Thorium Ore toast appears and the auction house opening sound plays once on the Master channel

#### Scenario: Count added
- **WHEN** the Thorium Ore toast is showing and the player loots 2 more Thorium Ore
- **THEN** the toast count rises and no sound plays

#### Scenario: Toast off
- **WHEN** the loot toast is off and the player loots Arcanite Bar
- **THEN** no toast appears and no sound plays

### Requirement: No bundled sound files
KeepThat SHALL play only sounds the game client or another installed addon already provides, and SHALL ship no sound files.

#### Scenario: Fresh install
- **WHEN** the addon is installed with no other addons
- **THEN** every built-in sound choice plays from the game client's own data

### Requirement: One sound per loot burst
After the toast sound plays, further new toasts accepted within 2 seconds SHALL be silent, so looting several marked items at once plays one sound, including toasts that wait and appear later.

#### Scenario: Five items at once
- **WHEN** toasts are on and the player loots five different marked items within a second
- **THEN** the sound plays once, and no sound plays when the fourth and fifth toasts appear later

#### Scenario: After the cooldown
- **WHEN** a toast sound played and the player loots a different marked item ten seconds later
- **THEN** the sound plays again

### Requirement: No sound
Choosing None SHALL keep the toast and play nothing.

#### Scenario: None chosen
- **WHEN** the toast sound is None and the player loots a new marked item
- **THEN** the toast appears and no sound plays

### Requirement: Unavailable sound falls back
When the chosen sound pack is missing, the addon SHALL play the default sound instead, keep the player's saved choice unchanged, and raise no Lua error. If the default also cannot play, the toast SHALL still appear silently.

#### Scenario: Sound pack removed
- **WHEN** the saved toast sound came from a sound pack that is no longer installed and a new toast appears
- **THEN** the auction house opening sound plays, no error appears, and the saved choice is unchanged

#### Scenario: No sound function
- **WHEN** the client provides no way to play sounds and a new toast appears
- **THEN** the toast appears without sound and no error appears

### Requirement: Samples play the sound
Slash command samples (`/kt test toast`, `/kt demo`) SHALL play the chosen sound once per request, whether or not the loot toast is on and regardless of the cooldown, and SHALL not start the cooldown for real loot.

#### Scenario: Preview while off
- **WHEN** the loot toast is off, the toast sound is Murloc aggro, and the player selects Preview loot toast
- **THEN** one sample toast shows silently and live loot stays off

#### Scenario: Demo
- **WHEN** the player types `/kt demo`
- **THEN** three sample toasts show and the chosen sound plays once

### Requirement: Old toast place and look move to shared notices
At login and after a profile switch, KeepThat SHALL hand each profile's old toast place, lock, size, opacity and background color to shared notices once, and SHALL keep the old saved values. Every profile SHALL join the shared stack. The old place and look SHALL show when the player turns on **Show in its own group**. A choice the player already made in Shared notices SHALL win.

#### Scenario: Never moved
- **WHEN** a profile has the default place and no lock
- **THEN** its toasts join the shared stack

#### Scenario: Moved or locked
- **WHEN** a profile has a moved or locked toast
- **THEN** its toasts join the shared stack, and that screen place and lock return when the player turns on **Show in its own group**

#### Scenario: Changed look
- **WHEN** a profile has a changed size, opacity or background color
- **THEN** its toasts use the shared look, and the old look and place return when the player turns on **Show in its own group**, also after a reload and a profile switch

#### Scenario: Reset look
- **WHEN** the player clears the look on Notices and reloads
- **THEN** the old look does not return

#### Scenario: Profile copied, reset or deleted
- **WHEN** the player copies, resets or deletes a profile
- **THEN** its toast place and look are copied, reset or deleted with it

#### Scenario: Later choice
- **WHEN** the player joins the shared stack on Notices and reloads
- **THEN** the old place does not return
