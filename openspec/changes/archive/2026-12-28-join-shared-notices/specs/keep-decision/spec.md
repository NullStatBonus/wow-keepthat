## ADDED Requirements

### Requirement: Keep decision over the message bus
KeepThat SHALL answer the LibThatThat topic `keep-item` with the same decision as KeepThat_ShouldKeep: true gives `{ keep = true, reason = text }`, false gives `{ keep = false }`, and no clear answer gives no answer. KeepThat_ShouldKeep SHALL stay unchanged for addons that call it directly.

#### Scenario: Another addon asks
- **WHEN** an addon asks `keep-item` for a marked, an unmarked and an unknown item
- **THEN** it gets keep with a reason, do not keep, and no answer, as KeepThat_ShouldKeep returns true, false and nil

#### Scenario: Library without messages
- **WHEN** the loaded LibThatThat has no message bus
- **THEN** KeepThat_ShouldKeep still works and KeepThat raises no Lua error
