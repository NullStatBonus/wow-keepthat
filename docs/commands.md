# KeepThat — Commands

![KeepThat — Know What to Hoard. Know What to Sell.](images/banner-hoard-vs-sell.jpg)

**[Overview](../README.md)** · **[Settings & Setup](settings.md)** · **Commands** · **[FAQ & Troubleshooting](faq.md)** · **[Changelog](../CHANGELOG.md)**

---

This page lists every `/kt` slash command and every public setting key supported by `/kt get` and `/kt set`.

## Slash commands

### Everyday commands

| Command | What it does |
| --- | --- |
| `/kt` | Opens the settings on the Home page. |
| `/kt settings [page]` | Opens Home, Materials, Integrations, Appearance, Profiles, Advanced or About; page names are case insensitive. |
| `/kt find <name>` | Finds materials by client or English name; one match opens its page, several open Materials filtered to the name. |
| `/kt demo` | Previews three sample loot toasts, a sample tooltip and a tint sample even with features off. Repeating replaces samples; real loot state stays separate. If live loot toasts are showing, it asks you to wait. |
| `/kt preview [kind]` | Lists preview kinds, or shows one sample toast, tooltip, tint or copy box. |
| `/kt status [topic]` | Show scope, Endgame, Leveling and stock. Use `/kt status all` for all settings keys and integrations. Use `appearance` for toast controls, `diagnostics` for debug recording and log size, `domain` for category marks or `stock` for counts. |
| `/kt status all` | Show the full status list. All commands also accept `/keepthat` in place of `/kt`. |
| `/kt status stock` | Lists the characters counted in your stock and which banks or mailboxes are not counted yet. |
| `/kt help [topic]` | Lists commands or targeted appearance, diagnostics or domain help. |
| `/kt help stock` | Explains the stock commands and settings. |
| `/kt get <key>` | Reads a supported setting without changing it. |
| `/kt set <key> <value>` | Validates and updates one setting, with a short confirmation. |

### Debug & bug-report commands

| Command | What it does |
| --- | --- |
| `/kt debug on` | Starts recording diagnostics. |
| `/kt debug off` | Stops recording. |
| `/kt log` | Review a support summary. If the window fails, use **Retry** on **Advanced**. Names, raw errors and history stay local. Press Escape while the shared report has focus to close it. |
| `/kt log clear` | Confirms before clearing recorded diagnostics and failures; keeps your gameplay data and settings. |

See [Reporting a problem](faq.md#reporting-a-problem) for step-by-step bug-report instructions.

### Tester & developer commands

| Command | What it does |
| --- | --- |
| `/kt test toast` | Shows one sample loot toast, or asks you to wait while live loot toasts are showing. |
| `/kt test tooltip` | Shows a random real material tooltip with sample profession skills and bag counts; hold Shift for details. |
| `/kt test copy` | Shows the copy-link box. |
| `/kt testsettings` | Says whether test settings are on. |
| `/kt testsettings on` | Puts your settings aside and uses test settings: defaults with the icon tint and leveling marks on. See [Test settings](settings.md#test-settings-for-testers). |
| `/kt testsettings off` | Gives your own settings back and drops changes made with test settings. |
| `/kt probe` | Opens a window with a report on the game's API (for bug reports). |
| `/kt probe hover` | The same for the item under the mouse. |
| `/kt probe path <name>` | Describes one global table, e.g. `DFLProfessionJournalNS.API`. |

Use `/kt settings integrations/auctionator`. Other IDs are `baganator`, `bagnon`, `ellesmereui` and `professionjournal`. In Classic Era or the Ace fallback, a valid provider opens the Integrations overview.

## Settings keys (`/kt get` & `/kt set`)

Public keys read and update the active profile (shared or per-character):

| Key | Valid values | Default |
| --- | --- | --- |
| `toast` | `on` or `off` | `off` |
| `tooltip` | `on` or `off` | `on` |
| `stock.reminder` | `on` or `off` | `on` |
| `appearance.toast.locked` | `on` or `off` | `off` |
| `appearance.toast.background-opacity` | Whole numbers `0`–`100` | `80` |
| `appearance.toast.text-opacity` | Whole numbers `0`–`100` | `100` |
| `appearance.toast.icon-opacity` | Whole numbers `0`–`100` | Inherits text opacity until edited |
| `appearance.toast.scale` | Whole numbers `50`–`200` | `100` |

Example:

```text
/kt set appearance.toast.text-opacity 80
```

### Command & preview rules

- Existing saved values take precedence over defaults.
- No SavedVariables paths, executable input, or trailing arguments are accepted.
- Existing command names remain; no new aliases are introduced.
- Preview samples do not consume real loot deduplication or trigger integrations. Sample toasts fade after four seconds, the tooltip sample expires after fifteen seconds, and the tint sample expires after four seconds.
