# keep-decision Specification

## Purpose
Let merchant addons check whether KeepThat protects a stack before selling it.

## Requirements

### Requirement: Live keep decision

On Classic Era and WoW Forever, KeepThat SHALL expose a read-only global KeepThat_ShouldKeep(itemID) that checks the active profile and profession progress without scanning bags, drawing UI, logging or changing saved data.

#### Scenario: Active protection
- **WHEN** a known item has an active leveling, endgame or explicit keep mark
- **THEN** the function returns true for the whole stack regardless of quality or quantity

#### Scenario: Last protection removed
- **WHEN** a profile change, material switch or rank change removes the final mark
- **THEN** the next completed lookup returns false, including for grey items

#### Scenario: No reliable answer
- **WHEN** the ID is not a positive integer, startup is incomplete, item data is missing or classification fails
- **THEN** the function returns nil without raising an error
