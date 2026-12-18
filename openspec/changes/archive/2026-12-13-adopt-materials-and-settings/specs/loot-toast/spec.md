## MODIFIED Requirements

### Requirement: Samples play the sound
Slash command samples (`/kt test toast`, `/kt demo`) SHALL play the chosen sound once per request, whether or not the loot toast is on and regardless of the cooldown, and SHALL not start the cooldown for real loot.

#### Scenario: Preview while off
- **WHEN** the loot toast is off, the toast sound is Murloc aggro, and the player selects Preview loot toast
- **THEN** one sample toast shows silently and live loot stays off

#### Scenario: Demo
- **WHEN** the player types `/kt demo`
- **THEN** three sample toasts show and the chosen sound plays once
