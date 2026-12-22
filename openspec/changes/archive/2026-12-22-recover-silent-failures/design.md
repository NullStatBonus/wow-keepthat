## Context

LibThatThat 1.0.17 stays pinned. It clears an icon overlay when its frame hides, draws item sections only on attached tooltips, and reports no change when an empty log is cleared.

## Decisions

- Fall back to a plain `[KeepThat]` line with doubled pipes. This replaces the earlier choice to stay silent without the formatter, which also hid the message that reports the missing library.
- Treat a busy confirmation as not opened. Leave the other dialog alone.
- Reset failures in KeepThat after an accepted clear instead of relying on the logger's change callback.
- Attach an unlisted tooltip from the game's item event. KeepThat registers its hook before the library's. When another addon made the library hook first, fill that tooltip once more on the next frame.
- Repaint a tinted button from one OnShow hook per frame. Combat still defers to the existing retry.

## Risks

The second fill of a tooltip can run other addons' item hooks once more. It happens once per tooltip per session.
