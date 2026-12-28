## MODIFIED Requirements

### Requirement: Independent visual dimming
Loot notices SHALL follow the look chosen on the Notices tab. KeepThat's own toast, used only without shared notices, SHALL keep its saved look. Persistent custom surfaces SHALL default to pure black and support independent background and text/icon opacity. Background opacity zero SHALL draw no background, border, texture or accent fill. Text and icons SHALL follow their own opacity, including newly created elements. Native tooltip chrome is outside these custom-surface settings. Existing saved whole-toast opacity SHALL be migrated so effective brightness is preserved, without enabling a disabled feature.

#### Scenario: Background off
- **WHEN** background opacity is zero with any chosen color
- **THEN** no fill, border, texture or accent is drawn and text/icons retain their own opacity

#### Scenario: New elements
- **WHEN** text/icon opacity is reduced before a new row or toast is created
- **THEN** new and existing text/icons use the same configured opacity

#### Scenario: Upgrade
- **WHEN** an old saved appearance is loaded
- **THEN** configured colors, enabled states and effective opacity are preserved

### Requirement: Window themes
Appearance SHALL provide the LibThatThat Theme tab with Classic (default), Black, Hearthforge, Frostguard, Wildgrove, Arcane Spire, and Tidecaller, and with the size, background color and opacity of KeepThat windows. Selecting a theme SHALL update the settings window, menus, confirmations, and copy window at once with a short "Applying theme" popup and no reload, and SHALL save the key in `profile.theme` (default `"classic"`). KeepThat SHALL start with its own theme and share one with other addons only when the player chooses it. Window themes SHALL NOT change loot toasts, item marks, or addons that do not share the theme.

#### Scenario: Choosing a theme
- **WHEN** the player selects a theme on the Theme tab of Appearance
- **THEN** KeepThat saves the choice to `profile.theme` and shows a short "Applying theme" popup
- **AND** the settings window, menus, confirmations, and copy window update to the selected theme without a reload
- **AND** loot toasts, item marks, and other addons keep their own colors

#### Scenario: Start look
- **WHEN** a new player logs in, or a player makes or resets a profile
- **THEN** KeepThat windows use the Classic theme

#### Scenario: Black windows from before the change
- **WHEN** a player updates and a saved profile has no theme
- **THEN** that profile keeps black windows

#### Scenario: Changing profile
- **WHEN** the player switches to another profile with a different saved `profile.theme`
- **THEN** KeepThat windows update to that profile's theme without a reload

#### Scenario: Unknown saved theme
- **WHEN** the active profile contains a `profile.theme` value that is no longer available
- **THEN** KeepThat displays the Classic theme
- **AND** the saved `profile.theme` value remains unchanged

### Requirement: Popups match the settings window
Menus and confirmations inside settings SHALL use the colors of the selected theme. The Clear recording confirmation and the copy window SHALL also use the colors of the selected theme. With the Black theme, these surfaces SHALL use a pure black background.

#### Scenario: Clear log opens
- **WHEN** the player asks to clear the recording
- **THEN** the confirmation uses the same theme colors as the settings window
- **AND** with the Black theme it uses a pure black background
