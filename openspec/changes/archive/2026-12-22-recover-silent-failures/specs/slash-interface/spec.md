## ADDED Requirements

### Requirement: Answers never fail silently
Command answers SHALL show in local chat even when the shared formatter is missing or fails. A command SHALL NOT report a sample that live loot notifications blocked.

#### Scenario: Damaged installation
- **WHEN** the shared library is missing and the player types `/kt`
- **THEN** chat shows one bracketed plain line that asks the player to check the installed libraries

#### Scenario: Live loot blocks a sample
- **WHEN** a live loot toast shows and the player uses `/kt test toast`, `/kt preview toast` or `/kt demo`
- **THEN** chat asks the player to wait for the current loot notifications to finish

### Requirement: Clear log recovers
Clear log SHALL remain usable after another confirmation blocked it, and an accepted clear SHALL remove session failures even when no lines were recorded.

#### Scenario: Another confirmation is open
- **WHEN** another addon's confirmation is open and the player types `/kt log clear`
- **THEN** chat says the diagnostics were retained, and the command works after that confirmation closes

#### Scenario: Failures without recorded lines
- **WHEN** recording is off, a failure exists and the player accepts Clear log
- **THEN** the failure is removed
