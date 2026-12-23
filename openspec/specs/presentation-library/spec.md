# presentation-library Specification

## Purpose
Keep settings choices, loot feedback and embedded dependency diagnostics consistent on both clients.

## Requirements

### Requirement: Scoped presentation
KeepThat SHALL show profile scope, help and selected choices in the settings tree and preserve search, marks and profile values.

#### Scenario: New profile
- **WHEN** a new profile displays a loot stack
- **THEN** panels use an 80 percent black background, inset stripe, 28 unit icon and 8 unit gaps
- **AND** enabled bag tints default to 50 percent

#### Scenario: Material review
- **WHEN** a player browses materials or holds Shift on a marked item
- **THEN** the tree identifies category colors and the tooltip shows the reason before expanded details

### Requirement: Shared helpers and diagnostics
KeepThat SHALL bundle verified LibThatThat minor 20 and show current library versions on About and in reports. KeepThat SHALL keep AceDB storage and use the shared Profiles page exclusively. Shared settings SHALL avoid repeating the page title in compact mode. The copy area SHALL fill available space and scroll longer reports.

#### Scenario: Provider changes
- **WHEN** another provider upgrades the active minor
- **THEN** a reopened page and a new report distinguish active and packaged versions without claiming active provenance

#### Scenario: About
- **WHEN** the player opens About
- **THEN** the version, purpose and Getting started guide appear above a visible library comparison
- **AND** the shared diagnostics show active and embedded versions including the loaded Ace modules

#### Scenario: Copy or move
- **WHEN** a player presses Escape in a focused report or cancels a move
- **THEN** the window closes or the saved position remains unchanged

#### Scenario: Retry a sample
- **WHEN** the selected loot sample fails to display
- **THEN** Appearance shows a localized error and Retry repeats that sample silently without changing the profile

#### Scenario: Blocked action
- **WHEN** a sound is unavailable, the channel is muted or the toast position is locked
- **THEN** a visible explanation identifies the corrective action and the blocked button has no effect

#### Scenario: Quick link
- **WHEN** a player presses Enter in a single-line link and opens a report
- **THEN** the link closes and only the report text is selected

#### Scenario: Compact page title
- **WHEN** the page menu replaces the sidebar
- **THEN** the menu names the page once and the separate heading returns with the sidebar

#### Scenario: Report height
- **WHEN** a player enlarges a short report or opens a longer one
- **THEN** the selectable area fills the available height and the entire report remains accessible

### Requirement: Standalone Ace3 settings
KeepThat SHALL open the seven pages and provider subpages in a shared settings window with live scope and independent category cards without changing saved values during rendering.

#### Scenario: Category edit
- **WHEN** a player selects either card
- **THEN** its existing toggle setter runs once and the other value is preserved

#### Scenario: Materials
- **WHEN** the registered tree changes
- **THEN** Materials uses the current profession and item groups and retains compatible search and selection state

#### Scenario: Original dialog
- **WHEN** the shared settings library is unavailable
- **THEN** KeepThat explains the missing dependency and does not open a second dialog

#### Scenario: Page recovery
- **WHEN** a page fails to render
- **THEN** the same window offers navigation and retry, records the reason and never opens a standalone Ace dialog

#### Scenario: Appearance controls
- **WHEN** the player opens Appearance
- **THEN** shared fields read numeric opacity and scale without writes, use exact input and display the saved toast style
- **AND** invalid, stale and cancelled drafts leave the profile unchanged

#### Scenario: Saved profiles
- **WHEN** a player opens Profiles
- **THEN** every route uses the unchanged NewProfilesPage descriptor with the existing AceDB store and no Ace dialog

#### Scenario: Item feedback
- **WHEN** a material is marked
- **THEN** shared overlays retain owner-specific depth, shared Shift sections preserve other providers and shared toast rows reflect merged counts

#### Scenario: Profile shortcut
- **WHEN** the player opens Profiles
- **THEN** the shared confirmed action switches between Default and this character, and the header identifies the active profile
- **AND** a missing NewProfilesPage helper leaves an explanation and other pages accessible

#### Scenario: Profile permissions
- **WHEN** a player switches, copies, resets or deletes a profile
- **THEN** LTT asks once and KeepThat rechecks the action before one authorized database operation
- **AND** cancellation, stale context and test mode leave settings unchanged
- **AND** shared, personal, assigned, active, reserved and restore profiles cannot be deleted

#### Scenario: Color draft
- **WHEN** the player previews a color
- **THEN** the sample uses the temporary value and only acceptance changes the original profile

#### Scenario: Keep decision
- **WHEN** an addon queries KeepThat_ShouldKeep
- **THEN** it receives the existing keep decision without requiring an optional setting or opening a merchant window

#### Scenario: Shared settings and export

- **WHEN** the player opens any registered category or requests a report
- **THEN** the addon uses only shared presentation, with no AceGUI or AceConfigDialog dependency
- **AND** a missing copy helper leaves a safe local response with no private output to chat

#### Scenario: Independent marks

- **WHEN** the player toggles a location then disables icon tint
- **THEN** one write changes only the chosen location and all saved locations remain while disabled

### Requirement: Shared settings header
KeepThat SHALL show the addon name above a localized active profile label on the shared settings window.

#### Scenario: Active profile changes
- **WHEN** the settings window opens or refreshes after a profile switch
- **THEN** the title is KeepThat and the English subtitle reads `Profile: <active name>`
- **AND** profile names are literal and their stored values are unchanged
- **AND** test mode continues to identify test settings instead of a player profile

### Requirement: Sound and preview feedback

KeepThat SHALL preserve saved cues, give live loot priority over previews and explain unavailable previews. Settings SHALL use compact LTT commands and choices.

#### Scenario: A sound pack is temporarily missing
- **WHEN** the player auditions a cue whose pack is missing
- **THEN** the picker explains and plays the live fallback without overwriting the saved cue
- **AND** restoring the pack restores the original selection

#### Scenario: A preview cannot run
- **WHEN** live loot occupies the toast area
- **THEN** the preview explains the conflict and offers Retry without interrupting live loot
- **AND** tooltip and tint failures identify which preview failed

#### Scenario: View About
- **WHEN** the player reads the version and help
- **THEN** static information has no navigation target and Show debug report opens the report
