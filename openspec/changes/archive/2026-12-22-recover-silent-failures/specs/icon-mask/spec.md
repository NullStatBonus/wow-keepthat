## ADDED Requirements

### Requirement: Tint survives hiding
A tinted icon SHALL show its tint again when its button or bag shows again, without waiting for the bag addon to update it.

#### Scenario: Interface hidden and shown
- **WHEN** an open bag has tinted items and the player hides and shows the interface
- **THEN** the same items are tinted
