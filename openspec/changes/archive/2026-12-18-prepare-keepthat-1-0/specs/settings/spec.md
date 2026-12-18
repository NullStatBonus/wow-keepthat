## MODIFIED Requirements

### Requirement: Integrations page
On Forever the Integrations page SHALL list Baganator, Bagnon, EllesmereUI Bags, Auctionator and DFL Profession Journal, show for each whether it is detected and working, and give each a toggle, on by default.

#### Scenario: Addon not installed
- **WHEN** Bagnon is not installed on Forever
- **THEN** its row says it is not detected and its toggle has no effect

#### Scenario: Unavailable providers
- **WHEN** the player opens Integrations on Era
- **THEN** one notice replaces all provider controls and pages

### Requirement: Recipe order setting
When recipe status can be recorded, Home SHALL show a "Recipe order" choice under "Tooltip line", with Learned first, Not learned first, and Highest skill first. It SHALL be disabled while the tooltip line is off, and it SHALL keep its saved value. A change SHALL show on the next Shift tooltip without a reload.

#### Scenario: Change the order
- **WHEN** the player picks Not learned first and holds Shift over Runecloth
- **THEN** the Tailoring recipe lines list not-learned recipes first

#### Scenario: Tooltip line off
- **WHEN** the tooltip line is off on a supported client
- **THEN** "Recipe order" is shown but disabled, and its value stays the same

#### Scenario: No recipe recording
- **WHEN** the game cannot report learned recipes
- **THEN** the choice stays hidden and the saved order is preserved

### Requirement: Estimate leveling cost setting
On Forever the Integrations page SHALL give the Auctionator row a toggle, "Estimate leveling cost", in an inline "Auctionator options" box directly below it, off by default. It SHALL turn on both the profession-page estimate and the Shift tooltip cost line, and its help text, shown only while it is enabled, SHALL say so. It SHALL be disabled with a short reason when the estimate cannot work (integration off, Auctionator missing or without prices, or an earlier error). A change SHALL take effect without a reload. The debug report SHALL list its value.

#### Scenario: Default off
- **WHEN** a player installs the addon or updates from a version without this setting
- **THEN** the setting is off and no estimate shows

#### Scenario: Turned on
- **WHEN** Auctionator is available and the player turns the setting on
- **THEN** each profession page with leveling materials shows the estimate or stock warning beside the export actions without a reload

#### Scenario: Tooltip follows the setting
- **WHEN** the player turns the setting on and holds Shift over a direct purchase with complete stock and an outstanding need
- **THEN** its leveling block shows the cost line, and turning the setting off removes it

#### Scenario: Integration off
- **WHEN** the player turns the Auctionator integration off
- **THEN** the setting is disabled, says why, and no estimate shows

#### Scenario: Debug report
- **WHEN** the player types `/kt log`
- **THEN** the report lists the value of the setting

### Requirement: Shared Materials views
KeepThat SHALL offer Tree by default, Ledger and Gallery with the same profession paths, queries, item marks and inspection. Only deliberate view changes SHALL save the profile preference. Incomplete stock SHALL have no numeric shortage.

#### Scenario: Shared material
- **WHEN** the player changes a mark and switches view or profession
- **THEN** the same category and item keep the edit and other marks stay unchanged

#### Scenario: Older provider
- **WHEN** the active library lacks collection support
- **THEN** the Ace tree and original search remain available

#### Scenario: First Tree visit
- **WHEN** the player opens Tree without a selection or search
- **THEN** a learned visible profession opens first, falling back to the first visible group
