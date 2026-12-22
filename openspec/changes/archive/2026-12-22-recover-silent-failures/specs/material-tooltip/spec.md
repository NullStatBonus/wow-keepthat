## ADDED Requirements

### Requirement: Item tooltips from other addons
On a client with a shared item tooltip event, the line SHALL also appear once on item tooltips that other addons create, from the first item shown. A forbidden tooltip SHALL be left alone.

#### Scenario: Another addon's tooltip
- **WHEN** an addon shows a marked item in its own tooltip frame on WoW Forever
- **THEN** that tooltip shows the line once
