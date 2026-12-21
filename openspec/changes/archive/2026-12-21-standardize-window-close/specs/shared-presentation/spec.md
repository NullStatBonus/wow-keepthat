## ADDED Requirements

### Requirement: Consistent settings and window actions
KeepThat SHALL use the shared Close button for addon windows, explain Settings sections, and present Enable debug recording, Show debug report and Clear recording in order. Appearance SHALL separate related controls into tabs. About SHALL keep library details and put command reference on CLI.

#### Scenario: Review the controls
- **WHEN** a player opens Advanced and inspects Debug
- **THEN** the recording toggle precedes report and clear actions
- **AND** closing Settings leaves the selected profile intact
