## MODIFIED Requirements

### Requirement: Estimate leveling cost setting
On Forever the Integrations page SHALL give the Auctionator row a toggle, "Estimate leveling cost", in an inline "Auctionator options" box directly below it, off by default. It SHALL turn on both the Shopping lists estimate and the Shift tooltip cost line, and its help text, shown only while it is enabled, SHALL say so. It SHALL be disabled with a short reason when the estimate cannot work (integration off, Auctionator missing or without prices, or an earlier error). A change SHALL take effect without a reload. The debug report SHALL list its value.

#### Scenario: Default off
- **WHEN** a player installs the addon or updates from a version without this setting
- **THEN** the setting is off and no estimate shows

#### Scenario: Turned on
- **WHEN** Auctionator is available and the player turns the setting on
- **THEN** each profession with leveling materials in Shopping lists shows the estimate or stock warning beside the export actions without a reload

#### Scenario: Tooltip follows the setting
- **WHEN** the player turns the setting on and holds Shift over a direct purchase with complete stock and an outstanding need
- **THEN** its leveling block shows the cost line, and turning the setting off removes it

#### Scenario: Integration off
- **WHEN** the player turns the Auctionator integration off
- **THEN** the setting is disabled, says why, and no estimate shows

#### Scenario: Debug report
- **WHEN** the player types `/kt log`
- **THEN** the report lists the value of the setting
