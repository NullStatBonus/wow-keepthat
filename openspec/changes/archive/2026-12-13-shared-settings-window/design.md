## Context

Slash commands and Blizzard launchers open six pages. AceConfigDialog owns validation, confirmation and the selected material path. Options.Tree rebuilds for journal changes.

## Goals / Non-Goals

Share layout without moving profile storage, settings or gameplay into the library. Preserve all existing entry points.

## Decisions

Register the existing factory once. Pass only page metadata and direct Home toggle keys to the shared controller. Keep Default, character and test scope callbacks, individual exceptions, appearance resets and move cancellation in KeepThat. Use the global Ace tree for links that expand multiple professions or select an item.

## Risks / Trade-offs

Providers at equal minor may lack features. Keep the original dialog callable independently. Restore the prior embed and opener together for rollback and reload without removing saved data. Pin the merged source and regenerate package metadata together.
