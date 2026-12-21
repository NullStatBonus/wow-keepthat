## MODIFIED Requirements

### Requirement: Settings pages
The addon SHALL register KeepThat under Options > AddOns with Home, Materials, Integrations, Appearance, Advanced, Profiles and About, in that order, using shared launchers. `/kt` and `/kt settings` SHALL open Home. Appearance SHALL own category colors, icon tint strength, toast opacity/scale, toast sound and channel, and positioning; Home SHALL retain what to mark and where to show it. Profiles SHALL manage the current AceDB database. Advanced SHALL contain diagnostics.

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

### Requirement: Materials professions start collapsed
The shared browser SHALL preserve expanded groups for the session. A deep link SHALL expand the requested path.

#### Scenario: Professions start collapsed
- **WHEN** the player expands Blacksmithing and Tailoring, closes the inspector and returns to Tree
- **THEN** Materials preserves the session’s expanded professions

#### Scenario: Find opens one profession
- **WHEN** the player uses `/kt find` on a name that matches one material under one profession
- **THEN** that profession is expanded, with the material selected

### Requirement: Shared Materials views
KeepThat SHALL offer Tree by default, Ledger and Gallery with the same profession paths, queries, item marks and inspection. Only deliberate view changes SHALL save the profile preference. Incomplete stock SHALL have no numeric shortage.

#### Scenario: Shared material
- **WHEN** the player changes a mark and switches view or profession
- **THEN** the same category and item keep the edit and other marks stay unchanged

#### Scenario: Older provider
- **WHEN** the active library lacks collection support
- **THEN** the shared window explains the failure and allows Retry or another page

#### Scenario: First Tree visit
- **WHEN** the player opens Tree without a selection or search
- **THEN** a learned visible profession opens first, falling back to the first visible group

#### Scenario: Shopping return

- **WHEN** a player opens Shopping lists from a material and returns
- **THEN** the same browser restores its filter and item without exporting or stealing keyboard focus
