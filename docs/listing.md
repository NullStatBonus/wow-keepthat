# Store listing

This page has the text and field values for the CurseForge and Wago projects. The project IDs go in both TOC files (`## X-Curse-Project-ID`, `## X-Wago-ID`) once the projects exist; see [publishing.md](publishing.md). The category names and field limits below come from memory of the site forms. Check them when you fill in the forms. If a name is different, choose the closest match.

## Fields

| Field | Value |
|---|---|
| Project name | KeepThat |
| Slug / URL name | keepthat (use whatever is free) |
| Summary (one line, keep under 250 characters) | Know at a glance which crafting materials to hoard for endgame or 1–300 profession leveling, how many you already own across alts, and what's safe to sell. For WoW Forever and Classic Era. |
| Main category | Professions |
| Additional categories | Bags & Inventory, Tooltip |
| Game versions | CurseForge calls Classic Era **Classic**: tick Classic (1.15.x) and Forever (1.60.x). The packager reads `## Interface` from each TOC: 11509 for `KeepThat_Vanilla.toc`, 16001 for `KeepThat_Camelot.toc`. |
| License | MIT |
| Source code URL | `https://github.com/NullStatBonus/wow-keepthat` |
| Issues URL | `https://github.com/NullStatBonus/wow-keepthat/issues` |
| Relations | Optional: Baganator, Bagnon, EllesmereUI, Auctionator, DFL Profession Journal. Nothing is required. The Ace3 libraries are bundled. |
| Tags | professions, crafting, materials, reagents, tooltip, bags, bank, inventory, vendor, sell, gold, alts, trade goods, leveling, endgame, auction house, quality of life, classic, forever |
| Release type | Release (use Beta for pre-release tags) |
| Changelog | Taken from `CHANGELOG.md` by the packager; nothing to type. |
| Donations | none |

## Description

Paste this into the description box (CurseForge and Wago both take Markdown or HTML; use the Markdown editor if offered). The image URLs point directly to the raw files on `main`, so they render as-is when pasted.

---

![KeepThat — Know What to Hoard. Know What to Sell.](https://raw.githubusercontent.com/NullStatBonus/wow-keepthat/main/docs/images/banner-hoard-vs-sell.jpg)

**Stop guessing which crafting materials to hoard and which to sell.**

When your bags and bank fill up with ore, herbs, leather, cloth, and elemental drops, KeepThat tells you at a glance what is worth keeping for level 60 endgame crafting or 1–300 profession leveling, how much you already own across your alts, and what is safe to offload. Works on **WoW Forever** and **Classic Era**, with no other addon required.

### Hoard vs. sell at a glance

![KeepThat — Hoard vs. Sell at a Glance](https://raw.githubusercontent.com/NullStatBonus/wow-keepthat/main/docs/images/guide-hoard-vs-sell.jpg)

| What you see | What it means |
| --- | --- |
| **Purple (`Endgame`)** | Used for level 60 raid consumables, BiS crafted gear, or their raw inputs (such as ore for bars). **Hoard it—or list it on the AH, not at a vendor.** |
| **Green (`Leveling`)** | Needed by 1–300 profession guides from your current skill. **Hoard until your `owned` count across alts hits the range, then sell the surplus.** |
| **No KeepThat tag** | Not on any active endgame or leveling list. **Safe to vendor or sell.** |

### Who it's for

- **Levelers with full bags:** Instantly see whether a random drop is worth bank space or safe to vendor.
- **Gatherers & AH sellers:** Even if you don't craft, spot high-demand materials that crafters and raiders buy so you list them on the AH instead of vendoring them.
- **Profession levelers:** Track how many mats you still need from your current skill to 300, estimate the gold cost with Auctionator, and export a one-click shopping list for only what you're missing.
- **Altaholics & bank-alt managers:** See your combined stock across bags, bank, and mailbox on the same realm and faction so you stop over-hoarding.

### Quick start

1. **Install and hover any material** to see endgame tags right away. Hold **Shift** for recipes, quantities, and your alt stock.
2. **Type `/kt`** if you are leveling professions or clearing bags often:
   - Select **Start guide** on Home to practice marking and finding materials and preview a loot notification.
   - Turn on **Merchant companion** for a read-only list of marked stacks in your bags and the merchant’s buyback list.
   - Turn on **Leveling materials** to mark 1–300 guide materials.
   - Turn on **Icon tint** to highlight keepers right in your bags, bank, and vendor buyback tab.

### Features

![Spot Keepers Instantly — Bags, Tooltips & Alt Stock](https://raw.githubusercontent.com/NullStatBonus/wow-keepthat/main/docs/images/showcase-bag-and-tooltip.jpg)

- **Endgame materials (on by default):** Tooltips show `KeepThat: Endgame: Blacksmithing`, with "Endgame" in purple. Hold **Shift** to see which recipes use the item and how many each needs.
- **Raw inputs included:** If a bar is made from ore, the ore is marked too, and Shift tells you what it builds into.
- **Recipes you know:** Hold **Shift** to see whether you know each recipe and its skill color, such as `(Learned · Yellow)` (learned status on WoW Forever; Classic Era shows the skill color). Open a profession window once and KeepThat remembers your recipes.
- **Leveling materials (off by default):** Turn them on to see `KeepThat: Leveling: Tailoring` in green, with counts tailored from your current skill to 300. When guides disagree, you see a range such as `40-55`.
- **Stock across characters:** Tooltips show your combined total across bags, bank, and mailbox on the same realm and faction (`55 owned`), and Shift breaks it down per character—so you know when you have enough and can sell the rest. Auctionator lists only buy what your total doesn't cover. The guild bank is never counted.
- **SellThat support** lets SellThat check which whole stacks KeepThat marks before a vendor sale on either client.
- **Icon tint (off by default):** Lightly tints marked items in your bags, bank, and merchant window—including the **buyback tab**, so you can catch a valuable mat you sold by mistake.
- **Settings:** See which profile you are editing. Choose endgame and leveling materials separately and use the color key to browse them.
- **Loot toast (off by default):** A compact pop-up with a category stripe when you loot a marked material, showing the item icon, count, and whether it's for endgame or leveling. Plays a customizable game sound (auction house opening by default, or None). Adjust background and text opacity separately, scale it, preview it, and drag it anywhere on your screen before locking it in place.
- **Your choice, item by item:** Browse all materials by profession on the Materials page, turn any item on or off, search by name (or `/kt find <name>`), and copy Wowhead links with one click.

**Professions covered:** Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining (smelting).

**Where the lists come from:** Classic Era uses wow-professions.com and Wowhead. WoW Forever uses Metabot and RankedBoost. If you have DFL Profession Journal installed, its route counts as one more guide.

**Optional addon integrations (WoW Forever):**
- **Baganator, Bagnon, and EllesmereUI Bags:** Show the icon tint directly in your bag addon.
- **Auctionator:** Export a shopping list of only the materials you still need for a profession, and optionally show a gold cost estimate for leveling materials (from Auctionator's last scan) on profession pages and in the Shift tooltip.
- **DFL Profession Journal:** Adds its leveling route and counts alongside the built-in guides.

If any optional addon is missing or changes, KeepThat turns off only that integration and keeps working with no errors. (Integrations are not yet available on Classic Era; Blizzard bags and bank tinting still work there.)

**Try it out:** Type `/kt` to open the resizable settings window with your active profile in the title, `/kt demo` to preview sample toasts, tooltips, and bag tints without touching your real settings, or `/kt help` to see all commands.

**Good to know**

- Counts follow the free guides above. Your own route may need more or less, so a range shows how much the guides agree.
- WoW Forever uses the Classic Era endgame lists for now. They will update as Forever's new content and guides settle.
- Cross-character stock counts a character after it logs in once and you open its bank and mailbox there. Only characters on the same realm and faction are counted. `/kt status stock` lists any missing banks or mailboxes.
- Settings are shared across your whole account by default. You can switch any character to its own settings on the Advanced page.

**Documentation:** [Settings & Setup](https://github.com/NullStatBonus/wow-keepthat/blob/main/docs/settings.md) · [Commands](https://github.com/NullStatBonus/wow-keepthat/blob/main/docs/commands.md) · [FAQ & Troubleshooting](https://github.com/NullStatBonus/wow-keepthat/blob/main/docs/faq.md)

**Problems?** Type `/kt debug on`, repeat what went wrong, then type `/kt log`. Copy the report and send it with your client (Classic Era or Forever).

Free and open source (MIT). The Ace3 libraries in the addon keep their own license.

---

## Store images

Ready-to-upload promotional graphics in `docs/images/`:

1. **Hero banner** — [`images/banner-hoard-vs-sell.jpg`](images/banner-hoard-vs-sell.jpg) (CurseForge/Wago header and gallery lead)
2. **Hoard vs. sell visual guide** — [`images/guide-hoard-vs-sell.jpg`](images/guide-hoard-vs-sell.jpg) (3-panel Endgame / Leveling / No Tag overview)
3. **Bag & Shift tooltip showcase** — [`images/showcase-bag-and-tooltip.jpg`](images/showcase-bag-and-tooltip.jpg) (tinted bag grid + recipes and cross-character stock)

## Screenshots to capture

1. Bags or vendor window with **Icon tint** on, showing keepers highlighted next to unmarked vendor trash.
2. An endgame tooltip line, and the same item with **Shift** held (recipes + alt stock).
3. A leveling tooltip with a count, range, and `owned` total showing when you have enough.
4. A material page (`Materials > Blacksmithing > Thorium Bar`).
5. A loot toast pop-up.

## After creating the projects

Put both IDs in both TOC files (`## X-Curse-Project-ID`, `## X-Wago-ID`). With the repository secrets `CF_API_TOKEN` and `WAGO_API_TOKEN` set, every `vX.Y.Z` tag publishes to both sites (see [publishing.md](publishing.md)). Update the pasted description and summary on each site whenever this file changes; the sites do not read it.

## Before each release

1. Check the Game versions row still matches the `## Interface` values in both TOCs.
2. Skim the description against `README.md`, the user guides in `docs/` (`settings.md`, `commands.md`, `faq.md`), and the specs; update them if the features changed.
