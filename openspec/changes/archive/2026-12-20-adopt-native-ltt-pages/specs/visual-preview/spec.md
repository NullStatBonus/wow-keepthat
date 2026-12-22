## MODIFIED Requirements

### Requirement: Broad synthetic demo
`/kt demo` SHALL show clearly identified representative synthetic visuals even when real visuals are disabled, preserving existing sample coverage. Demo SHALL NOT buy, navigate, call production acceptance callbacks, change saved/gameplay data or consume real deduplication/cooldowns. When live loot is idle, repeating SHALL replace samples and restart the lifetime. Live loot SHALL interrupt the sample without changing navigation.

#### Scenario: No side effects
- **WHEN** any demo button is accepted or clicked
- **THEN** no purchase, waypoint, learned data, ledger or saved-setting change occurs

#### Scenario: Repeat and restore
- **WHEN** demo is run again before ending while real data changes
- **THEN** samples replace prior samples and ending restores current live state rather than a stale snapshot

#### Scenario: Disabled feature
- **WHEN** the feature is disabled and demo is run
- **THEN** samples appear without changing its enabled state or real-event cooldown/deduplication

#### Scenario: Representative coverage
- **WHEN** demo runs
- **THEN** three toasts covering endgame/leveling/both, a mouse-position sample tooltip and an isolated tint appear; normal toast fade timing applies and auxiliary samples close or expire predictably

#### Scenario: Live loot outranks a sample
- **WHEN** a live loot alert arrives during a sample or a sample is requested during an active alert
- **THEN** KeepThat shows the live alert immediately and keeps its sound and timing independent
