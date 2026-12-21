## MODIFIED Requirements

### Requirement: Local visual contract
The addon SHALL use public LibThatThat presentation controls, use existing client font objects and guarded fallbacks, and preserve Blizzard-owned tooltip and game controls. It SHALL work independently of sibling addons. New controls SHALL use verified Blizzard and LibThatThat patterns before custom controls, recording the inspected source and fallback.

#### Scenario: Independent installation
- **WHEN** only this addon is installed
- **THEN** its UI loads and works with its own embedded library and no sibling addons

#### Scenario: Missing control API
- **WHEN** a preferred standard control or font object is unavailable
- **THEN** the supported fallback works or the unavailable action is explained without a dead control or Lua error

#### Scenario: Shared geometry
- **WHEN** an owned compact frame is laid out
- **THEN** spacing uses a 4-unit base, 8-unit compact padding, 12-unit content padding and 16-unit section gaps where applicable

#### Scenario: Font and ink roles
- **WHEN** owned text is drawn on black
- **THEN** compact supporting text uses GameFontHighlightSmall, body uses GameFontHighlight and headings use GameFontNormal with available fallbacks; primary/secondary ink approximate #DDDDDD/#AAAAAA while essential details remain readable
