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

### Requirement: Keep decision over the message bus
KeepThat SHALL answer the LibThatThat topic `keep-item` with the same decision as KeepThat_ShouldKeep: true gives `{ keep = true, reason = text }`, false gives `{ keep = false }`, and no clear answer gives no answer. KeepThat_ShouldKeep SHALL stay unchanged for addons that call it directly.

#### Scenario: Another addon asks
- **WHEN** an addon asks `keep-item` for a marked, an unmarked and an unknown item
- **THEN** it gets keep with a reason, do not keep, and no answer, as KeepThat_ShouldKeep returns true, false and nil

#### Scenario: Library without messages
- **WHEN** the loaded LibThatThat has no message bus
- **THEN** KeepThat_ShouldKeep still works and KeepThat raises no Lua error
