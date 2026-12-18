# KeepThat

![KeepThat — Know What to Hoard. Know What to Sell.](docs/images/banner-hoard-vs-sell.jpg)

**[Settings & Setup](docs/settings.md)** · **[Commands](docs/commands.md)** · **[FAQ & Troubleshooting](docs/faq.md)** · **[Changelog](CHANGELOG.md)**

---

Know at a glance which crafting materials to **hoard** for level 60 endgame crafting or 1–300 profession leveling, how many you already own across your alts, and what is **safe to sell**. For **WoW Forever** and **Classic Era**.

## Hoard vs. sell at a glance

![KeepThat — Hoard vs. Sell at a Glance](docs/images/guide-hoard-vs-sell.jpg)

| What you see | What it means |
| --- | --- |
| **Purple (`Endgame`)** | Used for level 60 raid consumables, BiS crafted gear, or their raw inputs (like Thorium Ore for Arcanite Bar). **Hoard it—or sell it on the AH, not to a vendor.** |
| **Green (`Leveling`)** | Needed by 1–300 profession guides from your current skill. **Hoard until your `owned` count across alts hits the range, then sell the surplus.** |
| **No KeepThat tag** | Not on any active endgame or leveling list. **Safe to vendor or sell.** |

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
2. **Type `/kt` to open the standalone settings window.** Turn on **Leveling materials** for 1–300 guide tracking, **Icon mask** to tint keepers directly in your bags, bank, and merchant buyback tab, or **Loot toast** for pop-ups on loot.
3. **Open Materials** to browse by profession in Tree, sort shortages in Ledger or inspect items in Gallery.
4. **Type `/kt demo`** anytime to preview sample toasts, tooltips, and bag tints without changing your settings.

**Professions covered:** Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining (smelting).

## Core features

![Spot Keepers Instantly — Bags, Tooltips & Alt Stock](docs/images/showcase-bag-and-tooltip.jpg)

- **Tooltip tags & Shift details:** Adds one clean line everywhere tooltips appear (bags, bank, merchant, AH, loot, mail, trade, chat links). Hold **Shift** for recipes, learned/skill-color status (WoW Forever), needed leveling ranges, and a per-character stock breakdown.
- **Icon mask (optional):** Lightly tints marked materials in Blizzard's bags, bank, and merchant buyback tab—plus Baganator, Bagnon, and EllesmereUI Bags on WoW Forever.
- **Loot toast (optional):** Non-interactive fade-in pop-up with customizable sound, opacity, scale, and position when you loot a marked material.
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

See **[Commands](docs/commands.md)** for all 21 slash commands and `/kt get` / `/kt set` setting keys.

## Guides & help

- **[Settings & Setup](docs/settings.md)** — Detailed feature guide, every settings page, optional integrations, and data sources.
- **[Commands](docs/commands.md)** — Complete `/kt` command reference and public setting keys.
- **[FAQ & Troubleshooting](docs/faq.md)** — Client differences (WoW Forever vs. Classic Era), edge cases, and bug-reporting steps.
- **[Changelog](CHANGELOG.md)** — Release history.

## Contributing & license

Bug reports, data corrections, translations, and pull requests are welcome—see [CONTRIBUTING.md](CONTRIBUTING.md), [docs/data.md](docs/data.md), and [docs/localization.md](docs/localization.md). For architecture, UI conventions, and testing (`make test`, `make check`, `make plan`), see [AGENTS.md](AGENTS.md), [DESIGN.md](DESIGN.md), and [docs/test-plan.md](docs/test-plan.md).

MIT License. See [LICENSE](LICENSE) and [THIRD_PARTY.md](THIRD_PARTY.md).
