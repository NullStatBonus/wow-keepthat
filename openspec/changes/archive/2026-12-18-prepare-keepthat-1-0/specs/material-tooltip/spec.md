## MODIFIED Requirements

### Requirement: Owned total on the line
The default line SHALL omit ownership and shortages.

#### Scenario: Owned across characters
- **WHEN** an alt holds a marked item
- **THEN** the default line retains only the classification and Shift hint

### Requirement: Stock block while Shift is held
While Shift is held the details SHALL start with stock, including a total or explicit uncertainty, with a grey `Stock` heading and one neutral line per holder (`This character: 20`, `Bankmule: 30`): the current character first, then by count, highest first, then by name. At most 5 lines SHALL show, then `+N more`.

#### Scenario: Stock across characters
- **WHEN** the player holds Shift over Runecloth, with 20 on this character, 30 on Bankmule and 5 on Hunter
- **THEN** a `Stock` block lists `This character: 20`, `Bankmule: 30`, `Hunter: 5` in that order

#### Scenario: More than five holders
- **WHEN** eight characters in scope hold the item
- **THEN** the Stock block shows five character lines and `+3 more`
