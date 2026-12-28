# slash-interface Specification

## Purpose
Defines the `/kt` commands: settings pages, help and status topics, the allowlisted get/set settings registry, previews, the demo, and the debug log.

## Requirements

### Requirement: Common command discovery
The addon SHALL provide the same commands under `/kt` and `/keepthat`, including settings, status, help, demo, preview, get, set, debug, log and log clear. Existing commands SHALL remain available. Bare status gives a short summary and status all retains full detail. Stock status identifies each missing source by character. Demo effects follow visual-preview. Help, About and README SHALL document demo. The commands, replies and the clear question SHALL follow the LibThatThat commands standard, and `/kt help` SHALL print the same rows as the CLI tab.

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
- **THEN** no page opens Home; valid slugs match settings-interaction; an unknown page answers `Unknown page. Pages:` with the valid choices, without writes

#### Scenario: Topic help and status
- **WHEN** help or status is requested
- **THEN** bare help lists every command of the CLI tab in order; topic help covers appearance, diagnostics, domain and stock and rejects unknown topics with valid choices; bare status reports scope, both category choices, stock coverage and directions in at most three messages. Status all retains the complete values and integration status

#### Scenario: Stock status
- **WHEN** `/kt status stock` is used while Bankmule's mailbox and Hunter's bank are not counted
- **THEN** chat names the realm and faction and the number of characters counted, then shows `Bankmule: mailbox not counted.` and `Hunter: bank not counted.`

#### Scenario: Log purpose
- **WHEN** log or log clear is used
- **THEN** log opens a copyable report; log clear asks `Clear the recording?`, also when nothing is recorded, and **Clear recording** removes only recorded lines and failures

#### Scenario: One local response path
- **WHEN** either alias produces a message
- **THEN** the addon uses one local bracketed title and escapes literal pipes once without sending chat

#### Scenario: Recording and scope changes
- **WHEN** the profile changes with a clear request pending
- **THEN** the request expires even if the original profile returns. Recording follows the active profile and retains up to 300 global strings. Session failures remain available while recording is off.

#### Scenario: Answers after the clear question
- **WHEN** the player selects **Clear recording**
- **THEN** chat says `Recording cleared.` once; after **Cancel** chat says nothing

#### Scenario: Unknown input
- **WHEN** a command or a setting key is unknown
- **THEN** chat says `Unknown command. Type /kt help.` or `Unknown setting. Type /kt get.` and nothing changes

#### Scenario: List the settings
- **WHEN** `/kt get` is used without a key
- **THEN** chat shows one `key = value` line for each public setting

### Requirement: Allowlisted setting registry
Public keys SHALL be stable identifiers independent of SavedVariables paths. Entries SHALL declare type, enum/bounds, scope, getter, setter and refresh callback. UI and CLI SHALL share validation and effects. Arbitrary Lua paths or executable input SHALL be rejected. Get SHALL be read-only; invalid, missing or surplus input SHALL not write. New setters SHALL give one concise acknowledgement; valid legacy commands SHALL remain compatible.

#### Scenario: Invalid mutation
- **WHEN** an unknown key, invalid enum, fractional integer, out-of-range number or trailing argument is supplied
- **THEN** no value changes and the reply states valid syntax and values

#### Scenario: Single acknowledgement
- **WHEN** one new setter succeeds
- **THEN** one concise acknowledgement names the effective value

#### Scenario: Preserve names
- **WHEN** an existing find or named-item command receives mixed-case text
- **THEN** only command words are normalized and name/search behavior remains intact

#### Scenario: Parsing names
- **WHEN** a name/search command contains mixed-case text
- **THEN** only command words and enums are normalized; user-entered names/search text are preserved

#### Scenario: Targeted validation
- **WHEN** invalid input is rejected
- **THEN** the reply gives exact syntax and allowed values/bounds and no setting changes

### Requirement: Initial public settings
The initial public registry SHALL provide the keys, types, bounds, defaults and scopes in the Public key registry scenario. Existing saved values SHALL override new-install defaults. Additional keys SHALL be documented with validation and scenarios.

#### Scenario: Read and write the primary key
- **WHEN** `/kt set toast on` is followed by get for that key
- **THEN** get returns the same effective value and existing UI reflects it

#### Scenario: Public key registry
- **WHEN** a supported public key is read or written
- **THEN** the following registry applies:

| Key | Type / bounds | New-install default | Scope |
| --- | --- | --- | --- |
| toast | boolean on/off | off | active profile |
| tooltip | boolean on/off | on | active profile |
| stock.reminder | boolean on/off | on | active profile |
| appearance.toast.background-opacity | integer 0–100 | 85 | the look that shows now |
| appearance.toast.text-opacity | integer 0–100 | 100 | the look that shows now |
| appearance.toast.icon-opacity | integer 0–100 | follows the text | the look that shows now |
| appearance.toast.scale | integer 25–250 | 100 | the look that shows now |
| appearance.toast.locked | boolean on/off | off | KeepThat's own group |

#### Scenario: A key changes all addons
- **WHEN** KeepThat is in the shared stack and a look key changes the look
- **THEN** the answer is `key = value` and a second line `All compatible addons use this value for their notices.`

#### Scenario: Reminder key
- **WHEN** `/kt set stock.reminder off` is used
- **THEN** the Home "Login reminder" checkbox is cleared and no reminder prints at the next login

### Requirement: Answers never fail silently
Command answers SHALL show in local chat even when the shared formatter is missing or fails. A command SHALL NOT report a sample that live loot notifications or a mute blocked.

#### Scenario: Damaged installation
- **WHEN** the shared library is missing and the player types `/kt`
- **THEN** chat shows one bracketed plain line that asks the player to check the installed libraries

#### Scenario: Live loot blocks a sample
- **WHEN** a live loot toast shows and the player uses `/kt test toast`, `/kt preview toast` or `/kt demo`
- **THEN** chat asks the player to wait for the current loot notifications to finish

#### Scenario: Muted sample
- **WHEN** KeepThat is muted on Notices and the player asks for a sample toast
- **THEN** chat says that KeepThat is muted there

### Requirement: Clear log recovers
Clear recording SHALL remain usable after another confirmation blocked it, and an accepted clear SHALL remove session failures even when no lines were recorded.

#### Scenario: Another confirmation is open
- **WHEN** another addon's confirmation is open and the player types `/kt log clear`
- **THEN** chat says that the recording was kept and what to do, and the command works after that confirmation closes

#### Scenario: Failures without recorded lines
- **WHEN** recording is off, a failure exists and the player accepts Clear recording
- **THEN** the failure is removed
