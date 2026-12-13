# Tasks

## 1. Test settings module

- [x] 1.1 Write `tests/ct/test_testsettings.lua` from the contract tests (each end reason with reload and a change, login with no run, missing CheckThat, api 2, hand toggle) plus `/kt testsettings on|off` through ctx.slash; verify they fail before the code
- [x] 1.2 Add `Core/TestSettings.lua` (both TOCs) with Enter, Leave, State, LoginCleanup and the swap refreshes; verify the ct tests pass (the module works on the AceDB object, so `ct test` covers it with the real AceDB; no separate luajit test)
- [x] 1.3 Add `/kt testsettings on|off` to `Core/Slash.lua` with L[] strings and add it to help; verify test_locale and test_readme pass

## 2. CheckThat run hook

- [x] 2.1 Register `OnRun` and the `ActiveRun` login cleanup in `Integrations/CheckThat.lua` through the Gate, in pcall, log false once; verify the ct tests pass
- [x] 2.2 Raise `tests/ct/test_checkthat_old.lua` to `{ api = 2 }`; verify it passes
- [x] 2.3 Break each behavior once and see its test fail, then restore; mutate the changed files (no `make mutate` target exists: a scripted pass of 16 mutants) and add tests for real survivors

## 3. Report, docs and plans

- [x] 3.1 Add the state and run marker to the debug report; add log lines to docs/contracts.md; verify with test_core/test log tests
- [x] 3.2 Update docs/settings.md, commands.md, features.md, faq.md, test-plan.md; verify test_readme
- [x] 3.3 Replace settings setup text in the display, data and settings plans with one auto step asserting the run-hook and test-settings lines; verify `make plan` and replay; Opus review, fix findings

## 4. Integration checks

- [x] 4.1 `make test`, `make check`, `make plan` pass

## Workflow follow-up

- Archive (minor version bump, CHANGELOG), commit, open a PR closing #36 with the CT plan link and in-game checkboxes.
