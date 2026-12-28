## Decisions

- **Join at PLAYER_LOGIN**, not at load, so the old place is measured with the final screen size.
- **Detect a moved toast by comparing with the default place.** AceDB fills defaults on first access and drops default values at logout, so this gives the same answer as the raw saved table and also handles a partly saved place such as `{ x = 50 }`.
- **Urgency is normal.** Low notices wait during combat, and loot toasts show in combat today.
- **Send the sound again with every count update.** A repeat replaces the notice, sound included, so a toast that still waits would lose it.
- **Muted is not a failure.** KeepThat draws nothing, does not use up the item's one toast and does not start the sound cooldown.
- **Samples are temporary** and give way to live loot.
- **Pass the sound pack value through unchanged**, also a numeric file ID.
- **Pass the old place together with a changed look.** Without a place, LibThatThat picks a free spot, and the toast would move for a player who only changed its size.
- **Build the Appearance tabs on first display.** The settings window is made before the toast joins shared notices.
- **Keep KeepThat's own look controls only for a library without the Notices tab.** The packaged library always has it.
