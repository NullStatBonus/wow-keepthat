## MODIFIED Requirements

### Requirement: Transactional Move mode
Appearance SHALL offer clamped placeholder Move mode with visible Done and Cancel. Move SHALL snapshot the start, commit only on Done and restore on Cancel/Escape. Lock position SHALL block all movement until explicitly unlocked. Reset position SHALL change only position. Positions SHALL use existing profile/character scope.

#### Scenario: Done
- **WHEN** a placeholder is moved and Done is chosen
- **THEN** the clamped position is saved and later visuals use it

#### Scenario: Cancel or Escape
- **WHEN** a placeholder is moved and Cancel or Escape is used
- **THEN** the starting position returns and persisted position is unchanged

#### Scenario: Locked
- **WHEN** the position is locked and Move or drag is attempted
- **THEN** the position does not change and the UI explains how to unlock

#### Scenario: Profile change while moving
- **WHEN** the active scope changes during Move mode
- **THEN** the old move is cancelled without writing its tentative position into either scope

#### Scenario: Move targets
- **WHEN** Move is chosen
- **THEN** the player can move the loot-toast anchor; only Done saves the change

#### Scenario: Normal input
- **WHEN** Move mode is not active
- **THEN** real toasts remain mouse-transparent
