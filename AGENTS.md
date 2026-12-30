# KeepThat

## Documentation

When player-visible behavior, a setting, or a command changes, update the supporting docs in the same change.

- Keep `README.md` as a concise user landing page; only update it when headline features, quick start, or top commands change.
- Route detailed user documentation to the focused guides in `docs/`: features, settings pages, and integrations in `docs/settings.md`; slash commands and `/kt set` keys in `docs/commands.md`; caveats, client notes, and troubleshooting in `docs/faq.md`.
- Keep the shared documentation style across the addon suite: `# <Addon> — <Page>` H1, banner image, bold `·`-separated nav bar (`Overview`, `Settings & Setup`, `Commands`, `FAQ & Troubleshooting`, `Changelog`, with the current page bold and unlinked), `---` divider, and sentence-case H2/H3 headings. Keep `docs/listing.md` in the `# Store listing` (`## Fields` table + `## Description`) format.
- Update the CurseForge/Wago text in `docs/listing.md`. Update its summary when the headline behavior changes.
- Update the in-game test plans, the plans under `plans/`, as the CheckThat section says. `docs/test-plan.md` only points to it. `tests/test_plan.lua` checks its step ids and every "test plan N.M" reference to them.
- Document every new setting in `docs/settings.md` (and `docs/commands.md` if it has a `/kt set` key) and include its value in the debug report.
- Check the report with `/kt log`.
- Update `docs/data.md` when a data format or generator changes.
- Record what a client or another addon provides in `docs/contracts.md` whenever a probe or source review measures it.
- `tests/test_readme.lua` checks the command lists in `README.md` and `docs/commands.md`.

## Addon UX

Before changing a screen, audit the current player task, failure states and cues worth keeping. Review an interactive HTML example with representative data and get owner approval before changing visuals. Use public LibThatThat controls for addon presentation. Keep data, decisions and protected actions in the host. Request missing reusable capabilities upstream.

Preserve the selected material across Tree, Ledger and Gallery. Keep sample notifications separate from live loot. Check a narrow Appearance page, a profile change and the return from an inspector without losing search or selection.

Keep Home first, then feature pages, optional Advanced, Profiles and About. Use the shared Profiles page. Match the active profile label to its header without changing stored keys. Group distinct tasks with quiet ruled headings. Fit controls to labels, place related actions left to right and wrap when needed. Keep icon actions unboxed unless explicitly requested. Test the affected flows at narrow and wide sizes on Era and Forever. Start with `tests/ct/test_native_settings.lua` and `tests/ct/test_settings_window.lua`.

Maintainers with a local `wow-addon-ux` checkout can consult **Other addons, Settings and Profiles** in `guide/index.html` and run `python3 "${WOW_ADDON_UX:-$HOME/projects/wow-addon-ux}/check.py" KeepThat` from this repository for Settings changes. This is optional. Keep all required guidance and tests here. Never require that checkout for builds, CI or review. Capture cross-addon decisions there when available and carry each approved rule into the affected host tests.

## Testing

- Add a test only where it guards a player-visible failure, saved data or an integration boundary. Extend an existing test first. For a bug fix, see the check fail once before the fix. Rely on the existing suite for regressions.
- See “Testing by development stage” for when to run each suite. Once behavior and output formats settle, run the affected callers together and each affected end-to-end workflow once. Reuse passing results until a relevant input changes or a failure needs investigation.
- For client comparisons, select the UI sources explicitly and confirm which providers loaded on Era and Forever. Check exit codes and fresh outputs. Keep timed benchmarks separate from competing workloads.
- If `make test` skips CheckThat, report the unit result and keep integration pending until `make test-ct` on both clients and `make plan` pass. Count those checks when supplied by `make integration`. Keep `make check` for packaging and versions.
- Defer a required local check to CI only when a push hook confirms a single non-release feature branch and the target requires a PR with that check on the current merge candidate. Keep local checks for direct pushes to `main`, releases, tags and any unconfirmed or mixed destination.
- For UI changes, check the affected flow on Classic Era and WoW Forever with CheckThat `--confidence`.
- Keep owner approval for new visual designs. Save live-only checks for the playtest. Follow Testing by development stage.
- Keep manual checks short and few. Give each player step one action (`action.text`), then an `expect` that states the result in words a player understands. Put the proof for the reviewer in `reviewer` and `assertions`. Never ask the player to read or interpret a log line.
- Give only essential setup before the action, but name everything the check depends on: a profession, an installed addon, and turning on debug logging followed by `/reload`. Avoid old versions, disabled addons, and staged characters or items.
- Verify the result from debug logs or saved variables wherever possible. Add missing evidence in the same change.
- Keep raw saved variables and debug output out of Git. Anonymize any fixture derived from them.
- Each module's tests live in `tests/test_<module>.lua`, or in the file of the feature the module serves. The area files are: `test_core` (`Core/Init`, `Core/Addon`, `Core/Defaults`), `test_integrations` (`Integrations/Gate`, `Blizzard`, `Baganator`, `Bagnon`, `EllesmereUI`), `test_merchant` (`Integrations/Merchant`, `Core/Adapter_Merchant`), `test_stock_recorder` (`Core/Stock`), and the feature file for each other `Core/Adapter_<Area>` (`test_tooltip`, `test_toast`, `test_adapter_stock`; `Adapter_Bags` with the bag integrations, `Adapter_Sound` in `test_adapter`). Generated `Data/` files are one module: `test_data` checks the catalogs, and `test_classify`, `test_leveling` and `test_auctionator` run on the shipped routes. A new module gets its own file unless it joins one of these areas.
- Reserve in-game checks for what unit tests cannot prove. Read the copied `/kt log` report or saved variables yourself. Ask for an on-screen observation only when neither captures the result.

## CheckThat

CheckThat integration: doc 9, api 5, plan 5, offline 9, ctx 8

- To update the integration, start at https://raw.githubusercontent.com/NullStatBonus/wow-checkthat/main/docs/agent-integration.md. Follow the contract from the same release tag or review commit as the toolkit.
- Before any change to the CheckThat integration file, a plan or a ct test, fetch that file and compare its ct-integration block with the stamp above. If any number there is higher, follow its Procedure first.
- Keep CI and release pinned to the same full CheckThat commit. Follow
  “Raise the CheckThat pin” in CONTRIBUTING.md. Complete the matching contract's
  verification steps before updating the stamp.
- All CheckThat calls live in `KeepThat/Integrations/CheckThat.lua` and are guarded; the addon works without CheckThat.
- Before handing a plan to a tester, run the Verify commands of that file on each plan.

CheckThat runs the in-game test plan. Write plans with the `/ct-test-plan` skill and read finished runs with `/ct-verify`. Install the skills once with `make install-skill BIN_DIR=$HOME/bin` in the CheckThat checkout, so `ct <command>` works from this repository. Never point KeepThat's files at a CheckThat checkout. CheckThat's docs are the contract: `docs/debug-logging.md`, `docs/features.md` ("Facts from other addons", "Entry points", "Automatic steps", "Unit-test checks") and `docs/authoring-plans.md`.

- **The plan lives here.** `plans/keepthat.yaml` (the foundation plan: the release gate, about 6 steps, one character of any class anywhere, automatic steps record within 10 seconds) and the feature plans `plans/keepthat.display.yaml`, `plans/keepthat.settings.yaml` and `plans/keepthat.data.yaml` (a plan set, 25 steps at most each, each run when its feature changes; `plans/keepthat.<role>.yaml` for checks that need several characters) are the plans of record. Change them in the same change as the log line, fact or entry it matches. Each plan starts with a version step (`op: ge`) and ends with a no-Lua-error step (`scope: run`). Raise the version value and the offline `version` entry value (major*10000 + minor*100 + patch) at every release. Step `kt.s<N>.<M>` is "test plan check N.M". Never renumber or rename a step id: add a new step at the end of its section, and never reuse the id of a removed step.
- **Prefer automatic steps.** A check proven by a log line, a fact or an entry is an `auto: true` step. Keep a player step only for what the log cannot show: drawing, sound, position, feel. Each player step follows the Testing rules above.
- Before requesting a manual result, identify what the existing assertion proves
  and what the player must still judge. For a mixed step, keep the player verdict
  and explain the remaining judgment in notes. Keep the step ID when revising evidence.
- **Log lines.** Each behavior a plan checks writes one line at its decision point with the values that prove it. Log refusals and skips too, mark failures `FAILED:`, log toggles in both directions, and keep the wording stable: a reworded line is a plan change. Never log character names or chat text.
- **Facts.** Report a value with `CheckThat.Report("KeepThat", key, value)` once, where the code decides it, never in a loop or an update handler. Report numbers as numbers. Add a changing value (a counter) where a plan checks "exactly n" or "absent".
- **Entries.** Expose pure functions a plan should call (classification, needed counts, export contents, settings state) with `CheckThat.Entry`, registered at `PLAYER_LOGIN`, never at file scope. The only entries that act are `demo` and `window` (they draw): they run only while a CheckThat run of KeepThat is open and return `refused: no run` otherwise. Cover the pure ones in the plan's `offline:` block and all of them in `tests/ct`.
- **One integration file.** All CheckThat calls sit in `Integrations/CheckThat.lua`, each guarded (`if CheckThat and CheckThat.Report then ... end`), so KeepThat works when CheckThat is missing or old. Registering at `PLAYER_LOGIN` works with any CheckThat, so `OptionalDeps: CheckThat` stays out: add it only if the addon needs the `CheckThat` global while its files load, and only when testers meet the `OptionalDeps` minimum in the matching CheckThat integration contract. `make test` runs `make test-ct` only when the CheckThat tools are found and prints a skip line otherwise; `make check` never needs CheckThat. CI and the release workflow check out CheckThat at a pinned commit (CONTRIBUTING.md, "Raise the CheckThat pin") and use it for startup checks. Manual CI and release jobs run the full tests.
- **Before a tester runs a plan:** `make plan` runs `ct validate`, `ct compile` (to `build/<plan>.ct`), `ct replay-flow` and `ct lines --addon-src KeepThat --strict` on each plan, and `ct offline --client both` on `plans/keepthat.yaml`. `make test-ct` runs the `ct test` files in `tests/ct` (whole-addon tests in CheckThat's fake client). Then review each plan against what the card shows. Fix every finding. `ct coverage <plan> --addon-src KeepThat` lists what is still uncovered. Read runs back with `ct collect --plan <plan>` (into `evidence/`, kept out of Git) before asking for more in-game steps.
- **Contracts.** A new log format, saved variable or fact key goes in `docs/contracts.md` and in the plan's `logs:` block.
- **Stay in this repository.** Run the tools; do not edit, create or leave files in CheckThat's. Write temporary copies only to the session scratchpad and delete them. When CheckThat lacks something, file an issue in the CheckThat repository (`gh issue create -R NullStatBonus/wow-checkthat`) and note it in the change, instead of patching locally.

## Completion summary

- Start the final message of a finished change, review or investigation with a summary of at most five sentences, in ASD-STE100 Simplified Technical English.
- Give the result, how you verified it, the main risk, what stays open and what the author must decide. Skip what does not apply.
- Put any full report or draft after the summary, uncut.

## Jev judgments

- When the evidence leaves a cause unclear (plan or addon fault, addon or fake client drift), ask a Jev tool if one is available, at any point in the work.
- Report the answer with its probability. Below 0.8, the cause is unknown: look for more evidence or say so. For a "no", use 1 minus the "yes" probability.
- Tests, log lines and `ct.py` results outrank Jev.
- Send only the excerpt the question needs, without character names. Never send API keys, whole saved variables files or evidence folders.
- Never call Jev from an addon's code, tests, tools or build scripts. Their results stay deterministic.

## Conventions

- **Game calls live in `Core/Adapter*.lua` only** (`Core/Adapter.lua` plus one `Core/Adapter_<Area>.lua` per feature area, each adding functions to `ns.Adapter`). Every function the game provides is read there, guarded and in `pcall`, returning nil when missing; feature modules never call `C_*`, container, unit, item or tooltip functions directly. Unknown data is nil, never 0 or false.
- **Logic is plain Lua.** `Model/` and `Data/` have no game globals, so they run under `luajit tests/run.lua`. UI and integration modules take the adapter as input so tests can pass a fake.
- **Integrations are optional and contained.** Each one lives in its own file under `Integrations/`, detects its addon, runs inside `pcall`, and on any failure turns itself off for the session and records why in the debug report. A missing or changed addon never raises a Lua error.
- **Every player-facing sentence is `L["The whole English sentence"]`.** No concatenation, no variable keys. `tests/test_locale.lua` enforces this. See `docs/localization.md`.
- **New files go in both TOC files in the same order** (`make check` fails otherwise). The `Locales` files load first; `Libs/` is loaded by `embeds.xml`.
- **Generated data is never edited by hand.** Files in `Data/` come from `tools/`; change the inputs or the generator and regenerate. Credit every data source in `THIRD_PARTY.md`.
- **Chat text** never contains a raw `|`; double it.
- Choose game API code paths by checking whether the function exists, never by the client's name.
- Persistent visuals default to a pure black background, with a user-selectable color. Draw no fill, border, or texture at zero opacity. Keep text and icons dimmable and avoid bright fixed-position fills.
- For each new UI control or screen, check Blizzard UI source and popular addons for an established pattern. Use a standard control when available. If a custom control is necessary, keep the standard fallback where the custom control is unavailable.

## OpenSpec, Git, and releases

- Follow the matching workflow under `.claude/skills/`. The archive procedure is in `.claude/skills/openspec-archive-change/SKILL.md` (`/opsx:archive` in Claude Code).
- Bump the version once per OpenSpec change when its specs are applied to `openspec/specs/` during sync or archive. If `/opsx:sync` already set the version, keep it at archive.
- Set the same `## Version:` in `KeepThat/KeepThat_Vanilla.toc` and `KeepThat/KeepThat_Camelot.toc`. These are the only files that hard-code the addon version.
- Before 1.0, bump minor for a new capability or player-visible feature and patch for a fix or modification to existing behavior. From 1.0 onward, follow semantic versioning. Breaking saved settings or data requires a major bump from 1.0 onward.
- Archive before committing, pushing, or opening a PR for the change. Keep the code, synced specs, archive, version bump, and matching `## X.Y.Z` changelog section in the same commit. Name the new version in the commit message. A change still active in `openspec/changes/` is ineligible for commit.
- Write `CHANGELOG.md` at archive. Order entries by `New:`, `Changed:`, `Fixed:`, and `Removed:`. Bold the main item. For each fix, say what players saw before. Write one short line per entry in ASD-STE100 Simplified Technical English. Use active voice, simple tenses, common words, one fact per sentence, and at most 20 words per sentence. Describe what players see. Put settings-page, debug-report, and implementation details in the `docs/` guides.
- To publish, tag the archive commit `vX.Y.Z`, matching the TOC version, and push the tag as described in `docs/publishing.md`.

## Testing by development stage

- **During development, run FOCUSED tests only.** Use `make test-fast FOCUS=...` or the smallest relevant test command. Exercise affected player flows on both simulated clients. Do not run exhaustive suites on intermediate edits, saves, pushes or playtest installs.
- When the code is complete, use CT Visual in a browser to test the affected settings or item flow on Era and Forever.
  Verify the changed state, clipping, overlap and expected interaction. HIGH confidence never waives this.
  Fix defects and recheck affected cases. Missing, failed or incomplete browser checks block playtesting.
- After direct and visual checks pass, prepare the final build for an authorized install on both clients.
- `make ci` checks units, packaging and startup. PR CI also builds the candidate ZIP. Neither covers the full client suite.
- After owner playtest approval, open the PR. Account for the full suite once per piece of work.
  PR CI runs `make ci`. After required local checks, run only missing integration work
  on the test host over SSH. Use `make integration` when both `make test-ct` and `make plan`
  are missing, or just the missing target. Manual CI covers both. Never mirror an active run.
  Reserve `make test-full` for a required standalone run without equivalent coverage or an explicit request.
- Record the commit, results and any skips in the PR. Before a broad run, name the missing
  gate or explicit request. Rejoin pending jobs. Reuse passing results only for matching
  inputs and pins where allowed. Keep independent local requirements and push safeguards.
- Do not repeat the full suite for pushes, merges or fixes. Confirm the selected cases ran,
  preserve the exit status and recheck only failed or affected cases before returning to CI.
  Profile a timeout at the original limit. Preserve assertions, coverage and timeouts unless approved.
  Get fresh playtest approval for player-facing fixes.
  When the full result and required CI are green, ask for separate merge approval.
- For work with no playable changes, keep the applicable checks and approvals. Skip the game install and playtest.
- Before a release tag, require a passing `make verify-release` record for the exact clean commit.
  Reuse a valid record. Join an active run. Otherwise run it once. A missing or failed result blocks the tag.
  A playtest, PR or merge alone never requires release verification.
