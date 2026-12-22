## MODIFIED Requirements

### Requirement: Debug lines for plan checks
While debug recording is on, each behavior the test plan checks SHALL write one debug line at its decision point with the values that prove it. Refusals and skips SHALL write a line, failure messages after the area SHALL start with `FAILED:`, a toggle SHALL write a line in both directions, and no line SHALL contain a character name or chat text.

#### Scenario: Toast shown and skipped
- **WHEN** a marked item is looted twice in one session with the loot toast on
- **THEN** the log has one line that the toast for that item ID showed and one line that the second toast was skipped

#### Scenario: Settings window opened
- **WHEN** the player types `/kt`
- **THEN** the log has one line naming the page the window opened on

#### Scenario: Estimate setting toggled
- **WHEN** the player turns "Estimate leveling cost" off and then on
- **THEN** the log has one line for each direction, and the next estimate shown writes its estimate line again

#### Scenario: Repeated tooltip refresh
- **WHEN** the player keeps the mouse over a marked item while its tooltip refreshes many times
- **THEN** the log has at most one line for that item on that tooltip path in the session

#### Scenario: Shared error recording
- **WHEN** a test profile swap fails while recording is on
- **THEN** the stored line includes `[ERROR] [testsettings] FAILED: ` before the reason and exactly one session failure retains the original reason
