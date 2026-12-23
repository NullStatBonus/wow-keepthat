## MODIFIED Requirements

### Requirement: Popups match the settings window
Menus and confirmations inside settings SHALL use the colors of the selected theme. The Clear log confirmation and the copy window SHALL also use the colors of the selected theme. With the default Black theme, these surfaces SHALL use a pure black background.

#### Scenario: Clear log opens
- **WHEN** the player asks to clear the debug log
- **THEN** the confirmation uses the same theme colors as the settings window
- **AND** with the default Black theme it uses a pure black background

## ADDED Requirements

### Requirement: Window themes
Appearance SHALL provide a Theme tab with a Theme dropdown built from one LibThatThat `NewThemes` list that includes Black (default), Classic, Hearthforge, Frostguard, Wildgrove, Arcane Spire, and Tidecaller. Selecting a theme SHALL update the settings window, menus, confirmations, and copy window at once with a short "Applying theme" popup and no reload, and SHALL save the key in `profile.theme` (default `"black"`). Window themes SHALL NOT change loot toasts, item marks, or other addons.

#### Scenario: Choosing a theme
- **WHEN** the player selects a theme from the Theme dropdown in Appearance
- **THEN** KeepThat saves the choice to `profile.theme` and shows a short "Applying theme" popup
- **AND** the settings window, menus, confirmations, and copy window update to the selected theme without a reload
- **AND** loot toasts, item marks, and other addons keep their own colors

#### Scenario: Changing profile
- **WHEN** the player switches to another profile with a different saved `profile.theme`
- **THEN** KeepThat windows update to that profile's theme without a reload

#### Scenario: Unknown saved theme
- **WHEN** the active profile contains a `profile.theme` value that is no longer available
- **THEN** KeepThat displays the Classic theme
- **AND** the saved `profile.theme` value remains unchanged
