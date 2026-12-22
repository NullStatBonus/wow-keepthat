## MODIFIED Requirements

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
