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
KeepThat SHALL bundle verified LibThatThat minor 3, show current library versions on About and in reports and retain native fallbacks.

#### Scenario: Provider changes
- **WHEN** another provider upgrades the active minor
- **THEN** a reopened page and a new report distinguish active and packaged versions without claiming active provenance

#### Scenario: Copy or move
- **WHEN** a player presses Escape in a focused report or cancels a move
- **THEN** the window closes or the saved position remains unchanged
