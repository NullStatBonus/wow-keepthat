# Proposal

## Why

KeepThat's feature plans start with setup steps that ask the player to reset or change settings by hand ("Use the default settings", "Turn on the icon mask", "Turn on leveling marks"). The player's own settings then leak into the run, and the run's changes leak out after it. CheckThat's integration contract (doc 6, api 3) gives a run hook so an addon can use known test settings during a run and give the player's settings back at its end (issue #36).

## What Changes

- New `/kt testsettings on|off` (bare `/kt testsettings` prints the state). On puts the player's settings and frame positions aside and uses test settings: fresh defaults with the icon mask and leveling marks on, and the debug log as the player had it. Off gives the player's settings back.
- KeepThat registers `CheckThat.OnRun` at login. A run start turns test settings on once per run; every run end (ended, replaced, deleted) gives the player's settings back and drops changes made during the run.
- At login, KeepThat gives back settings a run left behind when no run is open (`CheckThat.ActiveRun` is nil), when CheckThat is missing, or when CheckThat has no `OnRun`. Test settings turned on by hand stay on.
- One stable debug line for each swap and each restore; the debug report shows the state and the run marker.
- Recorded data stays: marks data, stock and Tally totals, the recipe and stock catalogs, Auctionator lists, the debug log.
- The three feature plans replace their settings setup text with one automatic step.

## Capabilities

### New Capabilities
- `test-settings`: a test-settings mode that puts the player's settings aside and gives them back, turned on by hand or by a CheckThat run.

### Modified Capabilities

## Impact

- `KeepThat/Core/TestSettings.lua` (new, both TOCs), `Core/Slash.lua`, `Integrations/CheckThat.lua`, `Debug/Log.lua` (report), `Locales/enUS.lua`, `UI/Toast.lua` (reapply position).
- Tests: `tests/ct/test_testsettings.lua`, `tests/ct/test_checkthat_old.lua` (api 2), a luajit test for the module.
- Plans: `plans/keepthat.display.yaml`, `keepthat.data.yaml`, `keepthat.settings.yaml`.
- Docs: settings, commands, features, faq, test-plan, contracts.
