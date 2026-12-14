## MODIFIED Requirements

### Requirement: Shared helpers and diagnostics
KeepThat SHALL bundle verified LibThatThat minor 6, show current library versions on About and in reports and retain native fallbacks.

#### Scenario: Provider changes
- **WHEN** another provider upgrades the active minor
- **THEN** a reopened page and a new report distinguish active and packaged versions without claiming active provenance

#### Scenario: Copy or move
- **WHEN** a player presses Escape in a focused report or cancels a move
- **THEN** the window closes or the saved position remains unchanged

### Requirement: Standalone Ace3 settings
KeepThat SHALL open the seven registered pages and provider subpages in a shared settings window with live scope and independent category cards without changing saved values during rendering.

#### Scenario: Category edit
- **WHEN** a player selects either card
- **THEN** its existing toggle setter runs once and the other value is preserved

#### Scenario: Materials
- **WHEN** the registered tree changes
- **THEN** Materials uses the current profession and item groups and retains compatible search and selection state

#### Scenario: Original dialog
- **WHEN** the shared renderer is unavailable or fails
- **THEN** only the original dialog opens with the requested destination

#### Scenario: Keep decision
- **WHEN** an addon queries KeepThat_ShouldKeep
- **THEN** it receives the existing keep decision without requiring an optional setting or opening a merchant window
