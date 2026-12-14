## ADDED Requirements

### Requirement: Shared Materials views
KeepThat SHALL offer Tree by default, Ledger and Gallery with the same profession paths, queries, item marks and inspection. Only deliberate view changes SHALL save the profile preference. Incomplete stock SHALL have no numeric shortage.

#### Scenario: Shared material
- **WHEN** the player changes a mark and switches view or profession
- **THEN** the same category and item keep the edit and other marks stay unchanged

#### Scenario: Older provider
- **WHEN** the active library lacks collection support
- **THEN** the Ace tree and original search remain available

### Requirement: Shared settings controls
KeepThat SHALL align ordinary fields, group tint locations, offer integration pages and preserve saved settings. The toast SHALL have independent background, text and icon opacity. Only Done saves movement.

#### Scenario: Safe preview
- **WHEN** a player selects a sound or changes sample
- **THEN** audio stays silent until Play and no loot event is queued

#### Scenario: Position reset
- **WHEN** the player resets the position
- **THEN** only the anchor changes

## MODIFIED Requirements

### Requirement: Toast sound picker
Appearance > Loot toast SHALL offer a Sound picker listing None, then Auction open, Level up, Quest complete, Ready check, Raid warning, PvP queue ready, Murloc aggro, Bell toll (Alliance), Bell toll (Horde) and Battle.net toast, then any sounds registered with LibSharedMedia-3.0, labeled as sound packs, when another addon provides that library. Choosing a sound SHALL save it silently. Play SHALL audition an available sound once. The picker SHALL work without LibSharedMedia.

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

### Requirement: Materials professions start collapsed
The original Ace tree SHALL collapse professions when it opens. The shared browser SHALL preserve expanded groups for the session. A deep link SHALL expand the requested path.

#### Scenario: Professions start collapsed
- **WHEN** the player expands Blacksmithing and Tailoring, closes the fallback dialog and opens them again
- **THEN** Materials lists every profession collapsed

#### Scenario: Find opens one profession
- **WHEN** the player uses `/kt find` on a name that matches one material under one profession
- **THEN** that profession is expanded, with the material selected

### Requirement: Loot toast position
The player SHALL move, lock or reset the loot-toast anchor from Appearance using the transactional Move workflow in visual-preview. Done SHALL save the position, Cancel or Escape SHALL restore the starting position, and right-click SHALL NOT commit it. Later toasts SHALL stack below the first. Reset position SHALL affect only the anchor.

#### Scenario: Move the toasts
- **WHEN** Move is chosen on Appearance, the placeholder is dragged and Done is chosen
- **THEN** later toasts appear at the saved position, stacked below it

#### Scenario: Cancel move
- **WHEN** the placeholder is dragged then Escape is pressed
- **THEN** the original position returns and no tentative position is saved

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
