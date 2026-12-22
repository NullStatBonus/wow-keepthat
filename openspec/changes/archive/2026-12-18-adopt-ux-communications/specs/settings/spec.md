## MODIFIED Requirements

### Requirement: Debug report
`/kt debug on` SHALL start recording diagnostics and `/kt log` SHALL show a copyable report with the client, version, build, scope category, test and recording state, relevant switches, stock coverage, integration states, last failure category and library versions. The report SHALL exclude identities, custom profile names, run IDs, arbitrary settings, raw errors and log history.

#### Scenario: Report after an integration failure
- **WHEN** an integration was disabled after a failure and the player types `/kt log`
- **THEN** the report names that integration and gives a safe failure category

#### Scenario: Report with CheckThat loaded
- **WHEN** CheckThat is loaded and the player types `/kt log`
- **THEN** the report lists the CheckThat integration and its state with the other integrations

#### Scenario: Same summary on either copy path
- **WHEN** diagnostics contain names, old log entries and private fields
- **THEN** Settings and both slash aliases present identical reviewed text on either renderer and leave the originals unchanged

#### Scenario: Bank and mailbox coverage
- **WHEN** a bank or mailbox is missing or unavailable
- **THEN** the report separates each source and its availability from measured zero, and local stock status keeps character details
