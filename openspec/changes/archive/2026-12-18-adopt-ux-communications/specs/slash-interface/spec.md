## MODIFIED Requirements

### Requirement: Common command discovery
The addon SHALL provide the same commands under `/kt` and `/keepthat`, including settings, status, help, demo, preview, get, set, debug, log and log clear. Existing commands SHALL remain available. Bare status gives a short summary and status all retains full detail. Stock status identifies each missing source by character. Demo effects follow visual-preview. Help, About and README SHALL document demo.

#### Scenario: Legacy entry point
- **WHEN** `/kt` or an existing valid domain command is used
- **THEN** its existing behavior remains available

#### Scenario: Grouped help
- **WHEN** `/kt help appearance` is used
- **THEN** targeted examples, valid keys and preview kinds are shown instead of a monolithic command line

#### Scenario: Report clearing
- **WHEN** `/kt log clear` is requested then cancelled
- **THEN** no diagnostic entries or gameplay data are cleared

#### Scenario: Explicit pages
- **WHEN** settings is used with no page or a case-insensitive page slug
- **THEN** no page opens Home; valid slugs match settings-interaction; invalid pages list valid choices without writes

#### Scenario: Topic help and status
- **WHEN** help or status is requested
- **THEN** help groups appearance, diagnostics and domain topics and rejects unknown topics with valid choices; bare status reports scope, both category choices, stock coverage and directions in at most three messages. Status all retains the complete values and integration status

#### Scenario: Stock status
- **WHEN** `/kt status stock` is used while Bankmule's mailbox and Hunter's bank are not counted
- **THEN** chat names the realm and faction and the number of characters counted, then shows `Bankmule: mailbox not counted.` and `Hunter: bank not counted.`

#### Scenario: Log purpose
- **WHEN** log or log clear is used
- **THEN** log opens a copyable report; new log clear confirms irreversible diagnostic-only clearing and never clears gameplay data

#### Scenario: One local response path
- **WHEN** either alias produces a message
- **THEN** the addon uses one local bracketed title and escapes literal pipes once without sending chat

#### Scenario: Recording and scope changes
- **WHEN** the profile changes with a clear request pending
- **THEN** the request expires even if the original profile returns. Recording follows the active profile and retains up to 300 global strings. Session failures remain available while recording is off.
