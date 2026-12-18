# release-readiness Specification

## Purpose
Keep material guidance, saved settings and distribution files reliable across Classic Era and WoW Forever updates.

## Requirements

### Requirement: Client data and presentation
The generator SHALL reject routes requiring skill gains after gray and retain preparation costs. The addon SHALL show relevant professions, accessible commands and only usable integration choices. A dropped queued toast SHALL remain eligible.

#### Scenario: Gray recipe
- **WHEN** a guide requires skill gains above the client's gray rank
- **THEN** generation fails with the recipe and range

#### Scenario: Discarded alert
- **WHEN** a queued item loses its mark before display and is later marked and looted again
- **THEN** it can display once

### Requirement: Release compatibility
The release SHALL preserve profiles, marks and the three outcomes of KeepThat_ShouldKeep. CI SHALL test both clients offline and validate the distribution ZIP before publication.

#### Scenario: Missing dependency
- **WHEN** the ZIP omits a bundled library
- **THEN** publication stops
