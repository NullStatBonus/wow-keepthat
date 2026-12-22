## ADDED Requirements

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
