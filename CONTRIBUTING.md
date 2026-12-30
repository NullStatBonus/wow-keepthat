# Contributing

Thanks for helping. KeepThat is a WoW Classic addon (Lua) that adds a short tooltip line to the materials worth keeping for endgame crafting or profession leveling. It supports WoW Forever and Classic Era.

## Ways to help

- **Report a bug.** Type `/kt debug on`, do the thing that went wrong, then type `/kt log`, copy the report (Ctrl+A, Ctrl+C) and attach it with a short description and your client (Classic Era or Forever).
- **Correct the data.** A material that is marked wrong, or a count that looks wrong, is a real bug. Open an issue or a pull request with a source: an expert guide or the game's own recipe data.
- **Fix or build something.** For anything bigger than a small fix, open an issue first so we agree on the approach before you write it.

## Setup

1. Clone the repository and link or copy `KeepThat/` into your AddOns folder (`_classic_era_` or `_forever_` for Forever).
2. Install [LuaJIT](https://luajit.org) and Python 3 plus Conftest or OPA 1.x. Choose the command for the check you need from the repository root.

   ```
   make test     # LuaJIT tests plus Python tests, and ct test when the CheckThat tools (ct) are found
   make check    # TOC, library policy and version checks; CI and the release workflow run the same
   make plan     # check the in-game test plans with the installed CheckThat tools (ct; see docs/test-plan.md)
   ```

   The CheckThat tools need Blizzard's UI code. Run `ct setup --ui-source` once for each game version. Never commit or upload that code.

3. In game, `/reload` after a change, and `/console scriptErrors 1` so errors show as popups.

### Raise the CheckThat pin

CI and the release workflow check out CheckThat at a commit pinned in `.github/workflows/ci.yml` and `release.yml` (`ref:`), using `CT="python3 .checkthat/tools/ct.py"`. The pin is a commit, not a tag, because CheckThat tags a release only when its addon code changes.

Raise it in both files, to the same commit, when this repository needs a newer `ct test` or fake-client feature, or when the contract in CheckThat's `docs/agent-integration.md` moves. Verify units, full client tests and plans with the proposed pin. Count passing results for the same inputs and pin once. For a standalone run, clone CheckThat at that commit outside this repository and use `make test-full CT="python3 <clone>/tools/ct.py"`. Confirm both clients ran.

## Test scope

During development use `make test-fast FOCUS=test_core.lua` for a single Lua file or `ct test KeepThat --tests tests/ct --client both --name "part of a case name"` for affected behavior.
`make ci` runs unit and static checks plus startup from staged tracked files on Era and Forever. GitHub uses the validated BigWigs ZIP for startup. Pushes to main and pull requests run these checks.

Once work is complete, record the tested commit and results in the PR. Keep required local checks. Count matching PR checks once. Run `make integration` for the full client suite and plans if both are missing, or just `make test-ct` or `make plan` for the gap. A matching manual CI run covers both. Reserve `make test-full` for standalone verification and `make verify-release` for release tags.

## How changes are made

Behavior is specified in `openspec/specs/`. A change to behavior goes through an OpenSpec change under `openspec/changes/` (proposal, design, spec deltas, tasks), is implemented against its tasks, and is archived when done. Archiving applies the deltas to the main specs and bumps the version. Bug fixes that restore specified behavior can skip the proposal; add a test that fails without the fix.

For a UI change, include the player task, an interactive example and evidence for the affected behavior. The [local UX guidance and test paths](AGENTS.md#addon-ux) are sufficient for contributing.

## Code

- **Match the surrounding code**: naming, comment density and idiom. Keep changes small and focused.
- **Keep the game out of the logic.** `KeepThat/Model/` and `KeepThat/Data/` are plain Lua with no client calls, so they can be tested. All client API reads go through `KeepThat/Core/Adapter*.lua`, wrapped in `pcall`, so a missing or changed function degrades to "no data" instead of an error.
- **Integrations are optional.** Each lives in its own file under `KeepThat/Integrations/` and turns itself off on any failure.
- **Write tests** for every behavior change in `tests/` (one `test_<module>.lua` per module).
- **New files** go in both TOC files (`KeepThat_Vanilla.toc` and `KeepThat_Camelot.toc`) in the same order. `make check` fails if they differ.
- **Plain language.** Player-facing text has no internal terms.

## Data

- Translations: see `docs/localization.md`. Player-facing text is written `L["English sentence"]`.
- Files in `KeepThat/Data/` are **generated** by the scripts in `tools/`. Change the inputs or the generator and regenerate instead of editing them. Credit every source in `THIRD_PARTY.md`.
- Treat downloaded data as untrusted: keep it out of the repository, and run Python that reads it with `python3 -I`.

## Versions and releases

- Bump `## Version:` in **both** TOC files to the same value when a change's specs are applied. Before 1.0.0 a new capability or user-visible feature raises the minor number and a fix to existing behavior raises the patch number.
- Add a `## X.Y.Z` section to `CHANGELOG.md`.
- Releases are tagged `vX.Y.Z` on the commit that carries the bump; see `docs/publishing.md`. Maintainers publish.

## Commits and pull requests

- One logical change per commit. Subject line in the imperative, under about 70 characters; name the new version in a release commit.
- In the pull request, say what changed, why, and how you tested it. Include screenshots for anything on a settings page.
- Before opening a PR, confirm focused tests and required local checks passed and you have not committed secrets, captures (`debug.txt`) or screenshots.
- Be kind in reviews. Disagree about the change, not the person.

## License

By contributing you agree that your contribution is licensed under the project's license (see `LICENSE`).
