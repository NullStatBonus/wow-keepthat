# presentation-library Specification

## Purpose
Keep settings choices, loot feedback and embedded dependency diagnostics consistent on both clients.

## Requirements

### Requirement: Scoped presentation
KeepThat SHALL show profile scope, help and selected choices in the settings tree and preserve search, marks and profile values.

#### Scenario: New profile
- **WHEN** a new profile displays a loot stack
- **THEN** panels use an 80 percent black background, inset stripe, 28 unit icon and 8 unit gaps
- **AND** enabled bag tints default to 15 percent

#### Scenario: Material review
- **WHEN** a player browses materials or holds Shift on a marked item
- **THEN** the tree identifies category colors and the tooltip shows the reason before expanded details

### Requirement: Shared helpers and diagnostics
KeepThat SHALL bundle verified LibThatThat minor 14, show current library versions on About and in reports and keep Ace ownership of registered options and profiles.

#### Scenario: Provider changes
- **WHEN** another provider upgrades the active minor
- **THEN** a reopened page and a new report distinguish active and packaged versions without claiming active provenance

#### Scenario: About
- **WHEN** the player opens About and expands Library versions
- **THEN** the shared diagnostics show active and embedded versions including the loaded Ace modules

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

### Requirement: Standalone Ace3 settings
KeepThat SHALL open the seven registered pages and provider subpages in a shared settings window with live scope and independent category cards without changing saved values during rendering.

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
- **THEN** LibThatThat ProfileOptions uses the existing AceDB store and retains confirmation and test-profile restrictions

#### Scenario: Item feedback
- **WHEN** a material is marked
- **THEN** shared overlays retain owner-specific depth, shared Shift sections preserve other providers and shared toast rows reflect merged counts

#### Scenario: Profile shortcut
- **WHEN** the player opens Profiles
- **THEN** a separate confirmed action switches between Default and this character, and the header identifies the active profile
- **AND** an unavailable AceDBOptions module leaves a notice and other pages accessible

#### Scenario: Color draft
- **WHEN** the player previews a color
- **THEN** the sample uses the temporary value and only acceptance changes the original profile

#### Scenario: Keep decision
- **WHEN** an addon queries KeepThat_ShouldKeep
- **THEN** it receives the existing keep decision without requiring an optional setting or opening a merchant window
