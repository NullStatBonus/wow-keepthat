## Decisions

- Build one theme list from LibThatThat `NewThemes`.
- Define `Black` as a KeepThat theme that sets only the panel color.
- Read colors for every KeepThat window (settings window, menus, confirmations, and copy window) from that theme list.
- Save the selected theme key in `profile.theme` (default `"black"`). Fall back to `Classic` for display when a saved key is unknown, without overwriting the saved key.
- Keep loot toasts, item marks, and other addons outside the window theme.
