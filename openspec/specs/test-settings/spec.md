# test-settings Specification

## Purpose

Lets a tester run KeepThat with known settings, turned on by hand or by a CheckThat run, and always gives the player's own settings back when the run ends.

## Requirements

### Requirement: Test settings command
`/kt testsettings on` SHALL put the player's settings and frame positions aside and use test settings. `/kt testsettings off` SHALL give the player's settings back. `/kt testsettings` with no argument SHALL print whether test settings are on. Each command SHALL print one chat line.

#### Scenario: Turn on by hand
- **WHEN** the player types `/kt testsettings on`
- **THEN** chat says test settings are on, the icon mask and leveling marks are on, and every other setting is at its default

#### Scenario: Turn off by hand
- **WHEN** test settings are on and the player types `/kt testsettings off`
- **THEN** chat says the player's settings are back, and every setting equals its value before `on`

#### Scenario: Already on
- **WHEN** test settings are on and the player types `/kt testsettings on`
- **THEN** chat says test settings are already on, and the copy put aside does not change

### Requirement: Test setting values
Test settings SHALL be the defaults with the icon mask on and leveling marks on. The debug log setting SHALL keep the player's value. Recorded data (debug log, stock and Tally totals, recipe records, Auctionator lists) SHALL NOT be swapped. Shared notices SHALL follow the active profile after each swap.

#### Scenario: Debug log stays on
- **WHEN** the debug log is on and test settings turn on
- **THEN** the debug log stays on

#### Scenario: Recorded data stays
- **WHEN** test settings turn on and later off
- **THEN** stock counts, recipe records and the debug log lines are unchanged by the swap

### Requirement: A CheckThat run turns test settings on
When CheckThat starts a run of a KeepThat plan, KeepThat SHALL turn test settings on and mark them with the run's id. A second start for the same run (after `/reload`) SHALL keep the copy already put aside.

#### Scenario: Start after reload
- **WHEN** a run starts, the player changes a setting, reloads, and the run starts again
- **THEN** the copy put aside is still the player's settings from before the run

### Requirement: Test settings never outlive a run
KeepThat SHALL give back exactly the copy put aside, dropping changes made during the run, on every run end (ended, replaced, deleted), and at login when test settings carry a run marker and no run is open, CheckThat is missing, or CheckThat has no run hook. Test settings turned on by hand SHALL stay on until `/kt testsettings off`.

#### Scenario: Run ends
- **WHEN** a run that turned test settings on ends for any reason
- **THEN** every setting equals the player's own value and no run marker remains

#### Scenario: Run ended while KeepThat was off
- **WHEN** the player logs in with test settings from a run and no run is open
- **THEN** the player's own settings are back

#### Scenario: CheckThat removed
- **WHEN** the player logs in with test settings from a run and CheckThat is missing or has no run hook
- **THEN** the player's own settings are back

#### Scenario: Turned on by hand
- **WHEN** the player turned test settings on by hand and logs in with no run open
- **THEN** test settings stay on

### Requirement: Test settings are logged
Each swap and each restore SHALL write one stable debug line with the reason. A failed swap or restore SHALL be recorded as a failure even with the debug log off. The debug report SHALL show whether test settings are on and the run marker.

#### Scenario: Report state
- **WHEN** test settings are on from a run and the player types `/kt log`
- **THEN** the report shows test settings on and the run id
