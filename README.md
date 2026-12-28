# KeepThat

![KeepThat — Know What to Hoard. Know What to Sell.](docs/images/banner-hoard-vs-sell.jpg)

**[Settings & Setup](docs/settings.md)** · **[Commands](docs/commands.md)** · **[FAQ & Troubleshooting](docs/faq.md)** · **[Changelog](CHANGELOG.md)**

---

Find crafting materials for level 60 endgame recipes and 1–300 profession leveling. Hold **Shift** to check stock across characters in **WoW Forever** and **Classic Era**.

## Hoard vs. sell at a glance


| What you see | What it means |
| --- | --- |
| **Purple (`Endgame`)** | Used in a selected endgame recipe or to make one of its ingredients. |
| **Green (`Leveling`)** | A leveling guide uses this material from your current skill onward. Counts are estimates. |
| **No KeepThat tag** | No visible match. Check your settings and other uses before selling. |

Leveling starts off. Turn on **Leveling materials** on Home to see those marks. A useful item such as Arcanite Bar can also lose its mark when you disable it. Several professions can use the same stock.

**Who it's for:** levelers with full bags, gatherers and AH sellers, profession levelers estimating what they still need, and altaholics tracking shared stock across bags, bank, and mailbox.

## Install & quick start

Install **KeepThat** from CurseForge or Wago using your addon manager (CurseForge App, WowUp, or Wago App).

<details>
<summary>Manual installation</summary>

1. Download the latest release zip from the Releases page (or clone this repository).
2. Copy the `KeepThat/` folder into your WoW AddOns directory:
   - **Classic Era:** `World of Warcraft/_classic_era_/Interface/AddOns/`
   - **WoW Forever:** `World of Warcraft/_forever_/Interface/AddOns/`
3. Restart WoW (or `/reload` if the addon was already enabled).

</details>

1. **Hover any material.** Endgame materials show a line such as `KeepThat: Endgame: Blacksmithing (Shift)`. Hold **Shift** to see which recipes use it, how many you need, and how many you own across your characters.
2. **Type `/kt` to open the standalone settings window.** Turn on **Leveling materials** for 1–300 guide tracking, **Icon tint** to tint keepers directly in your bags, bank, and merchant buyback tab, or **Show notices on screen** for pop-ups on loot.
3. **Open Materials** to browse by profession in Tree, sort shortages in Ledger or inspect items in Gallery.
4. **Type `/kt demo`** anytime to preview sample toasts, tooltips, and bag tints without changing your settings.

**Professions covered:** Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining (smelting).

## Core features

![Spot Keepers Instantly — Bags, Tooltips & Alt Stock](docs/images/showcase-bag-and-tooltip.jpg)

- **Tooltip tags & Shift details:** Adds one clean line everywhere tooltips appear (bags, bank, merchant, AH, loot, mail, trade, chat links). Hold **Shift** for recipes, learned/skill-color status (WoW Forever), needed leveling ranges, and a per-character stock breakdown.
- **Icon tint (optional):** Lightly tints marked materials in Blizzard's bags, bank, and merchant buyback tab—plus Baganator, Bagnon, and EllesmereUI Bags on WoW Forever.
- **Loot notices (optional):** Non-interactive pop-up with a sound of your choice when you loot a marked material. It shares one movable stack with notices from other addons.
- **Cross-character stock:** Tracks bags, bank, and mailbox across characters on the same realm and faction with zero setup—log in and open each alt's bank and mailbox once.
- **Optional integrations (WoW Forever):** Export missing materials straight to **Auctionator** shopping lists with optional gold cost estimates, and include **DFL Profession Journal** routes alongside built-in leveling guides. KeepThat works standalone; integrations only add to it.

See **[Settings & Setup](docs/settings.md)** for full feature behavior, every settings page, and data sources.

## Commands

| Command | What it does |
| --- | --- |
| `/kt` | Opens settings on the Home page. |
| `/kt find <name>` | Finds materials by client or English name and opens the matching page or filtered list. |
| `/kt demo` | Previews sample loot toasts, a tooltip, and an icon tint without changing your settings. |
| `/kt status stock` | Lists characters counted in your stock and any banks or mailboxes not yet scanned. |
| `/kt help [topic]` | Lists commands or targeted help for appearance, diagnostics, or stock. |
| `/kt log` | Opens a copyable debug report for bug reports. |

See **[Commands](docs/commands.md)** for all slash commands and `/kt get` / `/kt set` setting keys.

## Guides & help

- **[Settings & Setup](docs/settings.md)** — Detailed feature guide, every settings page, optional integrations, and data sources.
- **[Commands](docs/commands.md)** — Complete `/kt` command reference and public setting keys.
- **[FAQ & Troubleshooting](docs/faq.md)** — Client differences (WoW Forever vs. Classic Era), edge cases, and bug-reporting steps.
- **[Changelog](CHANGELOG.md)** — Release history.

## Contributing & license

Bug reports, data corrections, translations, and pull requests are welcome—see [CONTRIBUTING.md](CONTRIBUTING.md), [docs/data.md](docs/data.md), and [docs/localization.md](docs/localization.md). For architecture, UI conventions, and testing (`make test`, `make check`, `make plan`), see [AGENTS.md](AGENTS.md), [DESIGN.md](DESIGN.md), and [docs/test-plan.md](docs/test-plan.md).

MIT License. See [LICENSE](LICENSE) and [THIRD_PARTY.md](THIRD_PARTY.md).
