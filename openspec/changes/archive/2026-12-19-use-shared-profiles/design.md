## Context
The registered Ace group and a separate scope confirmation previously controlled the same store.

## Goals / Non-Goals
Keep raw names, defaults and settings. Preserve the approved Materials drawer and recovery. No migration.

## Decisions
Pass the unmodified shared descriptor to the settings window. Read saved names and assignments without writes. LTT confirms each change. Recheck permissions at commit and run one AceDB method. Invalidate pending work on profile callbacks, including a return to the same name.

## Risks / Trade-offs
A missing helper disables profile management. Other pages stay available. Roll back with the previous package and retain saved data.
