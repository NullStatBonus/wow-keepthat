## MODIFIED Requirements

### Requirement: Settings pages
The addon SHALL register KeepThat under Options > AddOns with Home, Materials, Integrations, Appearance, Profiles, Advanced and About, in that order, using AceConfig. `/kt` and `/kt settings` SHALL open Home. Appearance SHALL own category colors, icon tint strength, toast opacity/scale, toast sound and channel, and positioning; Home SHALL retain what to mark and where to show it. Profiles SHALL manage the current AceDB database. Advanced SHALL contain diagnostics.

#### Scenario: Open settings
- **WHEN** the player types `/kt` or `/kt settings`
- **THEN** KeepThat opens on Home and Appearance is reachable

#### Scenario: Appearance relocation
- **WHEN** the player opens Appearance after upgrading
- **THEN** existing configured category colors and opacity remain and are editable

#### Scenario: Named profiles
- **WHEN** the player opens Profiles
- **THEN** the player can create, choose, copy, reset and delete profiles with confirmation before destructive actions
- **AND** the temporary test profile is excluded and test mode prevents profile edits

#### Scenario: Preview from Appearance
- **WHEN** the player previews a toast, tooltip, tint or position
- **THEN** the sample appears above settings without changing the layer for live loot
