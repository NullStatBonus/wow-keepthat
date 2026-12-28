# Store listing

This page has the text and field values for the CurseForge and Wago projects. The project IDs go in both TOC files (`## X-Curse-Project-ID`, `## X-Wago-ID`) once the projects exist; see [publishing.md](publishing.md). The category names and field limits below come from memory of the site forms. Check them when you fill in the forms. If a name is different, choose the closest match.

## Fields

| Field | Value |
|---|---|
| Project name | KeepThat |
| Slug / URL name | keepthat (use whatever is free) |
| Summary (one line, keep under 250 characters) | Find crafting materials to keep for endgame and leveling. Browse by profession, compare shortages and check stock across characters in WoW Forever and Classic Era. |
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

**See why a crafting material matters.**

Choose which materials to keep and where to tint icons. Set Bags, Bank and Merchant separately on Home.

KeepThat marks materials for endgame crafting and profession leveling. Hold **Shift** over a marked item to see stock, recipes and guide estimates.

### Hoard vs. sell at a glance


| What you see | What it means |
| --- | --- |
| **Purple (`Endgame`)** | Used in a selected endgame recipe or to make one of its ingredients. |
| **Green (`Leveling`)** | A leveling guide uses this material from your current skill onward. Counts are estimates. |
| **No KeepThat tag** | No visible match. Check your settings and other uses before selling. |

Leveling starts off. Turn on **Leveling materials** on Home to see those marks. A useful item such as Arcanite Bar can also lose its mark when you disable it. Several professions can use the same stock.

### Who it's for

- **Levelers with full bags:** Check which materials your active guides use.
- **Gatherers & AH sellers:** Even if you don't craft, spot high-demand materials that crafters and raiders buy so you list them on the AH instead of vendoring them.
- **Profession levelers:** Track how many mats you still need from your current skill to 300, estimate the gold cost with Auctionator, and export a shopping list for only what you're missing.
- **Altaholics & bank-alt managers:** See your combined stock across bags, bank, and mailbox on the same realm and faction so you stop over-hoarding.

### Quick start

1. **Install and hover any material** to see endgame tags right away. Hold **Shift** for recipes, quantities, and your alt stock.
2. **Type `/kt`** if you are leveling professions or clearing bags often:
   - Open **Profiles** to switch between Default, character and named settings.
   - Turn on **Leveling materials** to mark 1–300 guide materials.
   - Turn on **Icon tint** to highlight keepers right in your bags, bank, and vendor buyback tab.

### Features

![Spot Keepers Instantly — Bags, Tooltips & Alt Stock](https://raw.githubusercontent.com/NullStatBonus/wow-keepthat/main/docs/images/showcase-bag-and-tooltip.jpg)

- **Endgame materials (on by default):** Tooltips show `KeepThat: Endgame: Blacksmithing`, with "Endgame" in purple. Hold **Shift** to see which recipes use the item and how many each needs.
- **Raw inputs included:** If a bar is made from ore, the ore is marked too, and Shift tells you what it builds into.
- **Recipes you know:** Hold **Shift** to see whether you know each recipe and its skill color, such as `(Learned · Yellow)` (learned status on WoW Forever; Classic Era shows the skill color). Open a profession window once and KeepThat remembers your recipes.
- **Leveling materials (off by default):** Turn them on to see `KeepThat: Leveling: Tailoring` in green, with counts tailored from your current skill to 300. When guides disagree, you see a range such as `40-55`.
- **Stock across characters:** Hold Shift for the combined count and each character’s share. A plus sign means the count is incomplete.
- **SellThat support** lets SellThat check which whole stacks KeepThat marks before a vendor sale on either client.
- **Icon tint (off by default):** Lightly tints marked items in your bags, bank, and merchant window—including the **buyback tab**, so you can catch a valuable mat you sold by mistake.
- **Settings:** Show samples of notices and play sounds. Retry a failed sample from the same page. See which profile you are editing. Choose endgame and leveling materials separately and use the color key to browse them.
- **Loot notices (off by default):** A compact pop-up when you loot a marked material, showing the item icon, count, and whether it's for endgame or leveling. Plays a customizable game sound (auction house opening by default, or None). It shares one stack with notices from other addons that use the same library, so they do not cover each other. Change its size, colors, opacity and position for KeepThat alone or for all compatible addons.
- **Your choice, item by item:** Browse materials in Tree, compare shortages in Ledger or inspect icons in Gallery, turn any item on or off, search by name (or `/kt find <name>`), and copy Wowhead links with one click.

**Professions covered:** Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining (smelting).

**Where the lists come from:** Classic Era uses wow-professions.com and Wowhead. WoW Forever uses Metabot and RankedBoost. If you have DFL Profession Journal installed, its route counts as one more guide.

**Optional addon integrations (WoW Forever):**
- **Baganator, Bagnon, and EllesmereUI Bags:** Show the icon tint directly in your bag addon.
- **Auctionator:** Open **Materials → Shopping lists** to export a list of only the materials you still need for a profession, and optionally show a gold cost estimate for leveling materials (from Auctionator's last scan) in the drawer and in the Shift tooltip.
- **DFL Profession Journal:** Adds its leveling route and counts alongside the built-in guides.

If any optional addon is missing or changes, KeepThat turns off only that integration and keeps working with no errors. (Integrations are not yet available on Classic Era; Blizzard bags and bank tinting still work there.)

**Try it out:** Type `/kt` to open the resizable settings window with your active profile in the title, `/kt demo` to preview sample toasts, tooltips, and bag tints without touching your real settings, or `/kt help` to see all commands.

**Good to know**

- Counts follow the free guides above. Your own route may need more or less, so a range shows how much the guides agree.
- Forever includes shared Era reagents and selected Forever recipes. The lists do not cover every endgame use.
- Cross-character stock counts a character after it logs in once and you open its bank and mailbox there. Only characters on the same realm and faction are counted. `/kt status stock` lists any missing banks or mailboxes.
- **Profiles** lets you switch, create, copy or reset settings and delete unused named profiles. New characters start with the shared Default profile.

**Documentation:** [Settings & Setup](https://github.com/NullStatBonus/wow-keepthat/blob/main/docs/settings.md) · [Commands](https://github.com/NullStatBonus/wow-keepthat/blob/main/docs/commands.md) · [FAQ & Troubleshooting](https://github.com/NullStatBonus/wow-keepthat/blob/main/docs/faq.md)

**Problems?** Type `/kt debug on`, repeat what went wrong, then type `/kt log`. Resize the report window to review the summary before copying it. Names and log lines stay local. Use `/kt status stock` to see which characters need a bank or mailbox visit.

Free and open source (MIT). The Ace3 libraries in the addon keep their own license.

---

## Store images

Ready-to-upload promotional graphics in `docs/images/`:

1. **Hero banner** — [`images/banner-hoard-vs-sell.jpg`](images/banner-hoard-vs-sell.jpg) (CurseForge/Wago header and gallery lead)
2. Capture the current mark table with the explanation of unmarked items.
3. **Bag & Shift tooltip showcase** — [`images/showcase-bag-and-tooltip.jpg`](images/showcase-bag-and-tooltip.jpg) (tinted bag grid + recipes and cross-character stock)

## Screenshots to capture

1. Bags or vendor window with **Icon tint** on, showing keepers highlighted next to unmarked vendor trash.
2. An endgame tooltip line, and the same item with **Shift** held (recipes + alt stock).
3. A Shift tooltip with stock first and a leveling estimate below it.
4. A material page (`Materials > Blacksmithing > Thorium Bar`).
5. A loot toast pop-up.

## After creating the projects

Put both IDs in both TOC files (`## X-Curse-Project-ID`, `## X-Wago-ID`). With the repository secrets `CF_API_TOKEN` and `WAGO_API_TOKEN` set, every `vX.Y.Z` tag publishes to both sites (see [publishing.md](publishing.md)). Update the pasted description and summary on each site whenever this file changes; the sites do not read it.

## Before each release

1. Check the Game versions row still matches the `## Interface` values in both TOCs.
2. Skim the description against `README.md`, the user guides in `docs/` (`settings.md`, `commands.md`, `faq.md`), and the specs; update them if the features changed.
