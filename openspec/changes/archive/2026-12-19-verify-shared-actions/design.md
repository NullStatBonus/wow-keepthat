## Context

The owner approved the shared action and copy treatment in issues #82 and #89.

## Goals / Non-Goals

Keep the default style and existing Ace profile ownership. No new settings, bindings or footer commands.

## Decisions

Construct controls through the existing generated provider lookup. The default treatment requires no new host method. Keep the existing method floors for older providers. Use NewStatus for lock and playback reasons. Retry keeps the selected sample only for the active profile. Keep Export.Show as the single entry for links and reports.

## Risks / Trade-offs

Another addon can upgrade LibStub while a window is open. Close existing controls through their original owners. Resolve new controls at construction. Native clients must confirm keyboard focus and clipboard behavior.
