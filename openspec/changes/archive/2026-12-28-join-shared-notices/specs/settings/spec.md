## MODIFIED Requirements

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

### Requirement: Settings apply without reload
Every change on Home, Materials, Integrations and Appearance, and every corresponding slash setter, SHALL take effect immediately or on the next normal tooltip, toast or bag refresh without reload. Profile changes SHALL refresh all dependent presentation state.

#### Scenario: Turn on leveling materials
- **WHEN** leveling materials are enabled and the player hovers a leveling material
- **THEN** the tooltip shows its Leveling line without reload

#### Scenario: CLI presentation change
- **WHEN** a valid setter is used
- **THEN** the settings page reflects the same value without reload

### Requirement: Sample visuals on demand
`/kt demo` SHALL retain three sample loot toasts (endgame, leveling and both) where loot toasts show and a native tooltip at the mouse for a random real material with realistic sample profession skills and bag counts, whatever the real feature settings are, and SHALL include an isolated tint sample. It SHALL follow visual-preview safety and restoration rules. `/kt preview <kind>` SHALL target one surface; existing `/kt test toast`, `tooltip` and `copy` SHALL remain supported.

#### Scenario: One explicit test
- **WHEN** `/kt test toast`, `/kt test tooltip` or `/kt test copy` is used
- **THEN** only that element appears; `/kt test` without a kind lists kinds

#### Scenario: Toasts turned off
- **WHEN** loot toasts are off and `/kt demo` is run
- **THEN** three sample toasts appear and fade without enabling real toasts or consuming session deduplication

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

### Requirement: Shared settings controls
KeepThat SHALL align ordinary fields, group tint locations, offer integration pages and preserve saved settings.

#### Scenario: Safe preview
- **WHEN** a player selects a sound or previews a toast
- **THEN** audio stays silent until Play and no loot event is queued

#### Scenario: Position reset
- **WHEN** the player resets the position on Notices
- **THEN** no KeepThat setting changes

### Requirement: Integrations page
On Forever the Integrations page SHALL list Baganator, Bagnon, EllesmereUI Bags, Auctionator and DFL Profession Journal, show for each the status Available, Not installed or Turned off, or a short error, and give each a check box, on by default.

#### Scenario: Addon not installed
- **WHEN** Bagnon is not installed on Forever
- **THEN** its page says Not installed and its toggle has no effect

#### Scenario: Unavailable providers
- **WHEN** the player opens Integrations on Era
- **THEN** one notice replaces all provider controls and pages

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
