## Context
LibStub keeps the first copy of an equal minor.
## Goals / Non-Goals
Keep existing interactions and verify the active provider separately from the packaged copy.
## Decisions
Regenerate metadata from loaded Ace files. Keep the current browser search timing. The eleven gallery examples are optional and add no required host calls.
## Risks / Trade-offs
An earlier copy can remain active. Preserve source uncertainty in diagnostics. Roll back by restoring the previous package and restarting the client.
