## MODIFIED Requirements

### Requirement: Test setting values
Test settings SHALL be the defaults with the icon mask on and leveling marks on. The debug log setting SHALL keep the player's value. Recorded data (debug log, stock and Tally totals, recipe records, Auctionator lists) SHALL NOT be swapped. Shared notices SHALL follow the active profile after each swap.

#### Scenario: Debug log stays on
- **WHEN** the debug log is on and test settings turn on
- **THEN** the debug log stays on

#### Scenario: Recorded data stays
- **WHEN** test settings turn on and later off
- **THEN** stock counts, recipe records and the debug log lines are unchanged by the swap
