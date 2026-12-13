# Design

## Context

All KeepThat settings live in the active AceDB profile (`KeepThatDB.profiles[<name>]`); recorded data lives in `KeepThatDB.global` (log, stock, recipes). Profiles can be shared by characters (the default is the shared "Default" profile). CheckThat api 3 adds `OnRun(addon, fn)` and `ActiveRun(addon)`; runs are per character.

## Goals / Non-Goals

**Goals:** a hand toggle and a run-driven mode that meet the contract rule "Test settings never outlive a run".

**Non-Goals:** per-key swaps; swapping recorded data; a settings-page button.

## Decisions

- **D1 Swap by profile switch.** "On" creates the profile `KeepThat Test` from defaults plus `mask = true`, `leveling = true` and the player's `debug`, and switches this character to it. The character section stores the marker: `KeepThatDB.char[<key>].testSettings = { profile = <player's profile name>, runId = <run id or nil> }`. "Off" switches back to that profile and deletes `KeepThat Test`. The player's own profile is never written during test mode, so the "copy put aside" is the untouched profile itself and changes during the run fall into the deleted test profile. Other characters on a shared profile are unaffected. Alternative: deep-copy the profile into a backup and write it back; rejected as more code and it touches shared profiles.
- **D2 Swapped vs kept.** Swapped: every profile key (endgame, leveling, tooltip, mask, maskOpacity, colors, locations, disabled, toast*, toastPosition, integrations, stockReminder, estimateLevelingCost, recipeOrder). Kept: `debug` (carried in), `global.log`, `global.stock`, `global.recipes`, `profileKeys`, other profiles, Auctionator's own data.
- **D3 Module.** `Core/TestSettings.lua` holds `Enter(runId)`, `Leave(reason)`, `State()` and `LoginCleanup(runOpen)`, working on the AceDB object only (no game calls). AceDB's `OnProfileChanged` already makes settings consumers re-read the profile; after a swap TestSettings closes the options window, cancels toast move mode and previews, refreshes the overlay, tooltip context and toast anchor.
- **D4 Run hook.** `Integrations/CheckThat.lua` registers `OnRun` at PLAYER_LOGIN through the Gate, in pcall, and logs a `false` once. Start → `Enter(info.runId)`; end → `Leave(info.reason)` only when the marker has a runId. The login cleanup runs at PLAYER_LOGIN: when the marker has a runId and (`ActiveRun` is missing or returns nil), it calls `Leave("login")`. Without CheckThat (or with the integration off) the same cleanup runs from the module's own login hook.
- **D5 Hand toggle with a run.** `on` by hand sets no runId. A run start while hand test settings are on adopts the run id (so the run end gives the player's settings back). This follows the doc 6 row "Test settings that a run turned on but a hand toggle also controls follow the run marker".
- **D6 Log lines** (area `testsettings`): `test settings: on (run <id>|hand)`, `test settings: kept (run <id>)` for a second start, `test settings: off (<reason>)`, `test settings: already off`. Failures: `FAILED: test settings ...` through `Log.Failure`. Integration: `checkthat: run hook registered` / `checkthat: run hook refused`.

## Risks / Trade-offs

- The player switches profile during test mode → the switch overrides test mode; Leave still switches back to the saved name. Accepted.
- The saved profile was deleted during the run → Leave falls back to AceDB's default profile and logs a failure.
- AceDB char key renames on Forever (ProfileKey) → the marker moves with the char section only if renamed; accepted, as Rename runs before the cleanup.
