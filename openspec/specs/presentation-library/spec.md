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
KeepThat SHALL bundle verified LibThatThat minor 5, show current library versions on About and in reports and retain native fallbacks.

#### Scenario: Provider changes
- **WHEN** another provider upgrades the active minor
- **THEN** a reopened page and a new report distinguish active and packaged versions without claiming active provenance

#### Scenario: Copy or move
- **WHEN** a player presses Escape in a focused report or cancels a move
- **THEN** the window closes or the saved position remains unchanged

### Requirement: Replayable practice
KeepThat SHALL offer an anchored guide through independent material choices, material search and a successful sample toast without changing the active profile.

#### Scenario: Navigation and replay
- **WHEN** the player uses Back, Next or a highlighted control
- **THEN** the guide follows the corresponding step and waits for a successful preview before Finish

#### Scenario: Early exit
- **WHEN** a target disappears or the player skips
- **THEN** the guide dismisses without recording completion or changing material selections

### Requirement: Merchant companion
KeepThat SHALL optionally show protected stacks and buyback reminders on MerchantFrame without performing transactions.

#### Scenario: Contents change
- **WHEN** a list refreshes
- **THEN** the scroll offset is retained or clamped and switching tabs resets it

#### Scenario: Docking
- **WHEN** another companion shares the host or available space changes
- **THEN** panels share available edges or cycle, and the merchant remains usable without space for a panel

### Requirement: Standalone Ace3 settings
KeepThat SHALL open the six registered pages in a shared settings window with live scope and independent category cards without changing saved values during rendering.

#### Scenario: Category edit
- **WHEN** a player selects either card
- **THEN** its existing toggle setter runs once and the other value is preserved

#### Scenario: Materials
- **WHEN** the registered tree changes
- **THEN** Materials uses the current profession and item groups and retains compatible search and selection state

#### Scenario: Original dialog
- **WHEN** a deep link requires global selection or the shared renderer is unavailable
- **THEN** only the original dialog opens with the requested destination
