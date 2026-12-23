## Why

KeepThat windows used one fixed pure black look. Players could not choose another window theme per profile. LibThatThat minor 20 provides `NewThemes`.

## What Changes

- Update embedded LibThatThat from 1.0.19 (minor 19) to 1.0.20 (minor 20).
- Add a **Theme** tab with one **Theme** dropdown in **Appearance** (`Black` default, `Classic`, `Hearthforge`, `Frostguard`, `Wildgrove`, `Arcane Spire`, `Tidecaller`).
- Apply the chosen theme to the settings window, menus, confirmations, and copy window at once, with a short "Applying theme" popup and no reload.
- Save the choice in `profile.theme` (default `"black"`). Keep loot toasts, item marks, and other addons unchanged.

## Impact

- Profiles add `profile.theme` with default `"black"`. Existing profiles keep the Black look.
- An unknown saved theme shows Classic and keeps the saved value.
