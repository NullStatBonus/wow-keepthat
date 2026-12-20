## Context

The owner chose layout C. LibThatThat 1.0.14 provides all required controls.

## Goals / Non-Goals

Keep browsing independent of exports. Preserve list names, prices, marks, stock rules and search.

## Decisions

Keep the collection mounted and use NewDrawer over its visible area. Reuse one NewForm per profession. Compute estimates on demand. Dispatch through the existing action handlers and check availability again at click time.

## Risks / Trade-offs

A short window needs a separate scroll range for the drawer. Restore page height on close. Discard stale actions when the profile changes. The existing item action menu remains available as a fallback for partial providers.
