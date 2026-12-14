## MODIFIED Requirements

### Requirement: Standalone Ace3 settings
KeepThat SHALL open the seven registered pages in a shared settings window with live scope and independent category cards without changing saved values during rendering.

#### Scenario: Category edit
- **WHEN** a player selects either card
- **THEN** its existing toggle setter runs once and the other value is preserved

#### Scenario: Materials
- **WHEN** the registered tree changes
- **THEN** Materials uses the current profession and item groups and retains compatible search and selection state

#### Scenario: Original dialog
- **WHEN** a deep link requires global selection or the shared renderer is unavailable
- **THEN** only the original dialog opens with the requested destination

#### Scenario: Keep decision
- **WHEN** an addon queries KeepThat_ShouldKeep
- **THEN** it receives the existing keep decision without requiring an optional setting or opening a merchant window

## REMOVED Requirements

### Requirement: Replayable practice
**Reason**: Walkthroughs are deferred.
**Migration**: Use Appearance to preview displays.

### Requirement: Merchant companion
**Reason**: Merchant workflows belong to trading addons.
**Migration**: Query KeepThat_ShouldKeep directly.
