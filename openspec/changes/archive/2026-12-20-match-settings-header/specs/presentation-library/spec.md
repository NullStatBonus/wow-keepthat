## ADDED Requirements

### Requirement: Shared settings header
KeepThat SHALL show the addon name above a localized active profile label on the shared settings window.

#### Scenario: Active profile changes
- **WHEN** the settings window opens or refreshes after a profile switch
- **THEN** the title is KeepThat and the English subtitle reads `Profile: <active name>`
- **AND** profile names are literal and their stored values are unchanged
- **AND** test mode continues to identify test settings instead of a player profile
