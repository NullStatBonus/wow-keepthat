## MODIFIED Requirements

### Requirement: Settings landmarks
The addon SHALL expose Home, Materials, Integrations, Appearance, Advanced, Profiles and About in that order with the embedded LibThatThat renderer. Home SHALL emphasize feature choices, Appearance SHALL own visuals/positioning, Advanced SHALL show diagnostics/scope, and About SHALL show version/purpose/commands. Existing feature controls SHALL remain reachable.

#### Scenario: Common landmarks
- **WHEN** the settings UI opens
- **THEN** Home, Appearance, Advanced and About are reachable alongside feature-specific pages

#### Scenario: Feature retention
- **WHEN** a player uses an existing feature page after upgrading
- **THEN** its settings remain reachable and retain their gameplay effect

#### Scenario: Existing renderer and domain content
- **WHEN** settings are reorganized
- **THEN** the registered data remains available and Materials retains search/stock/recipes/export/copy behavior and Integrations retains optional detection and Classic Era limits
