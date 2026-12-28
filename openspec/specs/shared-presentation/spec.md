# shared-presentation Specification

## Purpose
Keep presentation state consistent across settings, slash commands, previews and live notices.

## Requirements

### Requirement: Local visual contract
The addon SHALL use public LibThatThat presentation controls, use existing client font objects and guarded fallbacks, and preserve Blizzard-owned tooltip and game controls. It SHALL work independently of sibling addons. New controls SHALL use verified Blizzard and LibThatThat patterns before custom controls, recording the inspected source and fallback.

#### Scenario: Independent installation
- **WHEN** only this addon is installed
- **THEN** its UI loads and works with its own embedded library and no sibling addons

#### Scenario: Missing control API
- **WHEN** a preferred standard control or font object is unavailable
- **THEN** the supported fallback works or the unavailable action is explained without a dead control or Lua error

#### Scenario: Shared geometry
- **WHEN** an owned compact frame is laid out
- **THEN** spacing uses a 4-unit base, 8-unit compact padding, 12-unit content padding and 16-unit section gaps where applicable

#### Scenario: Font and ink roles
- **WHEN** owned text is drawn on black
- **THEN** compact supporting text uses GameFontHighlightSmall, body uses GameFontHighlight and headings use GameFontNormal with available fallbacks; primary/secondary ink approximate #DDDDDD/#AAAAAA while essential details remain readable

### Requirement: Meaningful color and readable content
The addon SHALL pair semantic color with visible text or a symbol, preserve configured colors and meanings, and use neutral titles except existing material item-quality names. Owned notices and explanations SHALL wrap or grow for long content, with complete action labels. It SHALL NOT globally reskin game or third-party frames.

#### Scenario: Long localized text
- **WHEN** a notice contains a long localized name and explanation
- **THEN** the essential recommendation and actions are fully readable without clipping

#### Scenario: Unavailable item icon
- **WHEN** item data or an icon is not cached
- **THEN** a safe fallback appears and the meaning remains readable

#### Scenario: Category distinction
- **WHEN** a KeepThat category or CV low state is displayed
- **THEN** its category or warning is named rather than inferred from an addon brand color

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

### Requirement: Consistent settings and window actions
KeepThat SHALL use the shared Close button for addon windows, explain Settings sections, and present Enable debug recording, Show debug report and Clear recording in order. Appearance SHALL separate related controls into tabs. About SHALL keep library details and put command reference on CLI.

#### Scenario: Review the controls
- **WHEN** a player opens Advanced and inspects Debug
- **THEN** the recording toggle precedes report and clear actions
- **AND** closing Settings leaves the selected profile intact

### Requirement: Popups match the settings window
Menus and confirmations inside settings SHALL use the colors of the selected theme. The Clear recording confirmation and the copy window SHALL also use the colors of the selected theme. With the Black theme, these surfaces SHALL use a pure black background.

#### Scenario: Clear log opens
- **WHEN** the player asks to clear the recording
- **THEN** the confirmation uses the same theme colors as the settings window
- **AND** with the Black theme it uses a pure black background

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
