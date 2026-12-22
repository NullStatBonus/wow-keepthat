## MODIFIED Requirements

### Requirement: Export a shopping list for a profession
In Materials → Shopping lists, when Auctionator export is available, the player SHALL be able to export the enabled materials of one profession and category (endgame or leveling) as an Auctionator shopping list named `KeepThat: <Profession> <Category>`.

#### Scenario: Browse during a shopping trip
- **WHEN** the player opens Shopping lists from Tree, Ledger or Gallery
- **THEN** a shared drawer groups exports by profession independently of search and filters
- **AND** Back or Escape restores the material selection, search, mode and scroll position

#### Scenario: Export leveling materials
- **WHEN** Auctionator is loaded and the player exports Tailoring leveling materials
- **THEN** Auctionator has a shopping list `KeepThat: Tailoring Leveling` with one search per enabled Tailoring leveling material that is still needed

#### Scenario: Export endgame materials
- **WHEN** the player exports Blacksmithing endgame materials
- **THEN** the list has one search per enabled Blacksmithing endgame material

### Requirement: Unavailable without Auctionator
The browser SHALL hide Shopping lists when Auctionator is missing, disabled or unavailable. It SHALL keep exports and estimates out of the material rows.

#### Scenario: Auctionator missing
- **WHEN** Auctionator is not installed
- **THEN** Materials shows no shopping list button and no disabled export rows

### Requirement: Estimated cost of the leveling materials
While Auctionator is available and the leveling cost estimate setting is on, the Shopping lists drawer SHALL show under each applicable profession an estimated cost for the leveling list: the sum of price times quantity still needed over its materials, with prices from Auctionator's last scan.

#### Scenario: All prices known
- **WHEN** the leveling list needs 20 Runecloth priced 50 silver and 10 Mageweave Cloth priced 1 gold, and the setting is on
- **THEN** the drawer shows an estimate of 20 gold
