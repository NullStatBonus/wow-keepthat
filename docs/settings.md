# KeepThat — Settings & Setup

![KeepThat — Know What to Hoard. Know What to Sell.](images/banner-hoard-vs-sell.jpg)

**[Overview](../README.md)** · **Settings & Setup** · **[Commands](commands.md)** · **[FAQ & Troubleshooting](faq.md)** · **[Changelog](../CHANGELOG.md)**

---

This guide covers every KeepThat feature, settings page, and optional addon integration. For slash commands and `/kt set` keys, see [Commands](commands.md). For client differences, caveats, and bug reporting, see [FAQ & Troubleshooting](faq.md).

## Features in detail

### Tooltip line

Leveling starts off. An unmarked item has no visible match. Check your category and per-item choices before selling.

Hover over a material and KeepThat adds one short line to its tooltip saying why it is worth keeping:

- `KeepThat: Endgame: Blacksmithing`, with "Endgame" in purple, for a material that endgame recipes use. Raw inputs that make them are marked too (for example, Thorium Ore because it makes Thorium Bar for Arcanite Bar).
- `KeepThat: Leveling: Tailoring`, with "Leveling" in green, for a material you need to level a profession (only when leveling marks are on).
- `KeepThat: Endgame + Leveling: Blacksmithing`, each category word in its color, for an item marked in both.

While Shift is not held, the line ends with a grey `(Shift)` hint.

An item used by several professions lists them in the same line: up to two by name, then `+N` for the rest (`Endgame: Alchemy, Blacksmithing +2`). Items that are not marked get no line.

Hold **Shift** for details.

- **Stock** appears first. The total covers recorded bags, banks and mail on your realm and faction. The first five holders appear below it, starting with your character when applicable. `12+` means at least 12. Unknown stock differs from a confirmed zero.

- **Endgame materials:** the recipes that use it, with the quantity each needs (`Storm Gauntlets x2`). For a material that is marked because it makes another one, it says so (`Blacksmithing: used to make Thorium Bar for Arcanite Bar`).
- **Recipe status (for professions you have):** each recipe line also says whether you know the recipe and how hard it is at your current skill: `Transmute: Arcanite - 1 per craft (Learned · Yellow)`, `(Not learned · Gray)`, `(Not learned)`, or only the color when KeepThat does not yet know your recipes. The color word is drawn in the profession window's own color (Orange, Yellow, Green, Gray), and the word is always there too. Learned recipes come first; **Recipe order** on Home, when recipe recording is available, can list not-learned recipes first or ignore learned status.
- **First-time profession scan:** if you have a profession but never opened its window on this character, its block ends with `Open Tailoring to see which recipes you know`. Open the profession window once and KeepThat remembers your recipes for this character. It updates when you learn a recipe or your skill rises.
- **Leveling materials** show skill ranges, estimated requirements and bag counts. Guides can disagree. Multiple professions and characters draw from the same stock.


Release Shift to return to the single line. If a tooltip cannot refresh in place, hover over the item again. The line shows on item tooltips everywhere the game shows them: bags, bank, merchant, auction house, loot, mail, trade, chat item links, and recipe reagents, and only once per tooltip. Colors can be changed in **Appearance**, and **Tooltip line** on **Home** turns the line off (on by default). Changes take effect on the next tooltip without a reload.

### Loot notices (optional)

Turn on **Show notices on screen** on **Home** (off by default) and KeepThat shows a small pop-up when you loot a marked material: the item icon, its name and count (for example, `Thorium Ore x5`), and the same colored line the tooltip shows.

- **Notices tab:** loot toasts share one stack with notices from other addons that use the same library, so they do not cover each other. On **Appearance → Notices**, choose the size, color, opacity and position, how many show at once, and **Mute**. Turn on KeepThat's own group there to change only KeepThat. A bar above the controls always says what you change: only this addon, or all compatible addons.
- **Behavior:** it shows near the top center of the screen, stays about three seconds, fades out and ignores the mouse.
- **After an update from 1.0.8 or older:** your toasts join the shared stack. If you changed the place, lock, size, opacity or background color of the toast before, turn on **Show in its own group** on **Notices** to get them back.
- **Deduplication & queue:** each item toasts once per session (login or reload). If a waiting alert loses its mark before it appears, a later eligible pickup can still alert you. More of the same item looted while its toast is showing are added to its count, and pickups after it faded show nothing. Three notices show at once unless you change that on **Notices**; others wait and show as earlier ones fade.
- **What triggers it:** only items you loot count. Purchases, mail, trades, and crafting or quest rewards do not toast.
- **Sound:** when a new toast appears it plays a sound (the auction house opening sound by default). On **Appearance → Sound**, pick **None**, one of ten game sounds (*Auction open*, *Level up*, *Quest complete*, *Ready check*, *Raid warning*, *PvP queue ready*, *Murloc aggro*, *Bell toll* for Alliance or Horde, *Battle.net toast*), or a sound pack registered with LibSharedMedia when another addon provides it. Choose a sound, then select **Play** to hear it. Selecting a sound is silent. Looting several items at once plays one sound, and adding to a toast's count is silent. The sound plays on the **Master** channel so you hear it with game sound effects off; choose **Sound effects** to follow that setting instead. KeepThat ships no sound files. If a chosen pack is missing, **Play** and live loot use **Auction open**. KeepThat remembers your choice and uses it again when the pack returns.
- **Show sample** on **Appearance → Notices** shows a silent sample. If loot notices are still showing, wait for them to finish and select **Retry**.

### Icon tint (optional)

Turn on **Icon tint** on **Home** (off by default) to tint the icons of marked materials:

- Endgame materials are tinted purple, and leveling materials green. Both colors can be changed in **Appearance**.
- An item that is both uses the endgame color.
- Tint strength starts at 50%. Adjust it in **Appearance**.

**Show marks in** picks where the tint appears: bags, bank, and the merchant window (including its buyback tab, so you can spot a material you sold by mistake). All three are on by default. The auction house, mail, loot, and trade windows are not tinted in this version; the tooltip line still shows there.

Changing a color or setting updates icons already on screen without a reload. When a marked item leaves a slot, the slot loses its tint.

The tint works in:

- Blizzard's default bags and bank, on both WoW Forever and Classic Era.
- Baganator, Bagnon, and EllesmereUI Bags, on WoW Forever.

### Stock across characters

KeepThat remembers what each of your characters has in bags, bank, and mailbox and adds it up for tooltips, the Materials page, and Auctionator shopping lists. Nothing needs setting up: log in on a character, open its bank and mailbox once, and it counts from then on. The guild bank and the account bank are never counted.

- `/kt status stock` shows `Stock: 3 characters on <Realm> (<Faction>).`, then one line per character whose bank or mailbox is not counted (`<Name>: bank not counted.`, `mailbox not counted.`, or `bank and mailbox not counted.`), or `Every bank and mailbox is counted.`
- While any bank or mailbox is not counted, the item page hides "Still to get" because the total could be too low.
- **Login reminder** (on **Home**, on by default; `/kt set stock.reminder off` turns it off): once per session, at login and after a `/reload`, prints a chat line such as `[KeepThat] 2 characters have a bank or mailbox not counted. /kt status stock lists them.` It stays silent when every bank and mailbox is counted.

See [FAQ & Troubleshooting](faq.md#stock-across-characters) for ruleset details, mail limits, and 90-day expiry.

### Test settings (for testers)

Test settings give a test run known settings and keep yours safe. `/kt testsettings on` puts your settings aside and uses test settings; `/kt testsettings off` gives yours back. A [CheckThat](https://github.com/NullStatBonus/wow-checkthat) test run of a KeepThat plan turns them on when it starts and off when it ends, even after a `/reload` or a run that ended while KeepThat was off.

- **Test settings:** every setting at its default, with **Icon tint** and **Leveling materials** on. **Debug recording** stays as you had it.
- **Swapped:** every setting on Home, Materials, Integrations and Appearance. During a test, KeepThat's own group has a separate place and look. A change you make for **All compatible addons** during a test stays. The settings live in a profile named `KeepThat Test`, which is deleted when test settings turn off. The profile switch is disabled while test settings are on. Your own profile is unchanged, so a change made during a run does not stay.
- **Kept:** your stock counts, recipe records, the debug log and Auctionator's shopping lists. Your profile choice comes back with your settings.
- Test settings you turn on by hand stay on, across logins, until `/kt testsettings off`. A run that starts while they are on takes them over and turns them off at its end.
- `/kt log` shows whether test settings are on. Run IDs stay local. See [docs/contracts.md](contracts.md) for the log lines.

## Optional integrations

KeepThat works on its own; other addons only add to it. On Classic Era, third-party integrations are not yet available (the icon tint still works in Blizzard's bags and bank).

### Integrations page

On Classic Era, Integrations explains why third-party support is unavailable. On Forever, choose a provider directly under **Integrations** for its status and controls. The general shortcut opens the first detected provider, or Baganator when none is detected. Opening a page leaves permissions unchanged.

### Merchant checks

KeepThat always provides its keep decision. There is no switch or separate merchant window. SellThat and other vendor addons can ask KeepThat which stacks to protect on Classic Era and WoW Forever. Any enabled endgame or leveling mark protects the whole stack, even for grey items. Re-enable a material on its Materials page to include it again when its category applies. Changes take effect on the next check. Tooltip and icon settings only affect display.

If KeepThat cannot check an item yet, SellThat can defer the sale. KeepThat works without SellThat.

### Auctionator shopping lists & cost estimates (WoW Forever)

With Auctionator installed, KeepThat can turn the materials you still need into an Auctionator shopping list, so buying them takes one search instead of many. Open **Materials → Shopping lists** and select **Export endgame list** or **Export leveling list** under a profession. Auctionator gets a list named `KeepThat: <Profession> <Category>` (for example, `KeepThat: Tailoring Leveling`) with one exact search per material you have left turned on.

- Leveling lists prefer direct purchases. If a recipe requires 18 bolts, the list omits the cloth used only to make those bolts. KeepThat still marks that cloth for crafters. With complete stock, the quantity is the difference between the guide target and your supply. With incomplete stock, affected searches have no quantity or cost. A counted supply that covers the target prevents a search even when other counts are missing. Endgame lists are searches without quantities.
- Exporting the same profession and category again replaces that KeepThat list. Your own Auctionator lists are never touched.
- Shopping lists appears only on WoW Forever with a working, enabled Auctionator integration. A category without marked materials cannot replace a list. If you selected a material, its profession appears first. **Back** or **Escape** returns to the same material, search and scroll position.
- **Estimate leveling cost** (**Integrations** page, in the "Auctionator options" box under Auctionator, off by default) adds a gold estimate for the leveling materials you still need. It appears under each profession in **Shopping lists**, and while you hold Shift over a leveling material its leveling details also show the cost of the quantity you still need. One setting turns on both.
- The estimate uses prices from Auctionator's last scan. It is a guide, not a promised price or quantity. A price Auctionator does not have, or that is older than about 21 days, counts as unknown, never as zero. With any unknown price the page says "At least" (rounded down) and how many materials could not be priced; if no price is known it shows no amount. Materials with no count are unknown too. In the tooltip, the cost line sits directly below the count.
- If an Auctionator price function is missing or fails, only the estimate stops for the session and `/kt log` shows the integration state. The export keeps working.

### DFL Profession Journal (WoW Forever)

When DFL Profession Journal is installed, its leveling route counts as one more source for leveling materials alongside the built-in guides:

- Materials its route uses become leveling materials, and its counts take part in the range shown. If it needs more of a material from your current skill than any built-in guide, the top of the range is its count, and the Shift details name "DFL Profession Journal".
- KeepThat reads Profession Journal's own route each session and never copies or saves it.
- If Profession Journal's data cannot be read or has an unexpected shape (for example after one of its updates), KeepThat quietly uses only the built-in guides, shows no error, and `/kt log` shows the integration state.
- It can be turned off on the **Integrations** page without a reload.

## Settings pages

For reusable layout and interaction decisions, see [DESIGN.md](../DESIGN.md).

Type `/kt` or choose **Open KeepThat** under **Options > AddOns > KeepThat**. Each Blizzard page opens its matching page in the standalone window. The line below **KeepThat** shows **Profile: Default**, your active profile name, or **Test settings**. Changes apply without a reload. Open **Profiles** and select **Switch profile** to switch between Default and this character. Use the profile list for named settings.

Drag the title area to move the window or the lower corner to resize it. Press **Alt+Up** or **Alt+Down** to change pages. In narrow or short windows, the page menu replaces the sidebar and the separate page heading. Press **Escape** outside combat to close the window.

On **Home**, choose either or both material categories. Turn on **Icon tint** to select **Bags**, **Bank** and **Merchant** independently. Turning it off keeps those choices. **Appearance** previews the tint on a separate item. Real loot interrupts a sample toast.

If a page fails, choose **Retry** in that window. If a report cannot open, **Advanced** offers Retry for the same local snapshot. Select its text and press Ctrl+C to copy it.

### Materials views

Open **Materials** or use `/kt find <name>`. Search by part of a name and press Enter to select a result. Clear search to see all matching categories. Search and selection last for this session. Switch between the **Tree**, **Ledger** and **Gallery** tabs to keep your query, selected material and marks. Only your view choice is saved with the profile.

- **Tree** opens by default. Expand a profession and select a material. In a narrow window, select **Back** to return to the list.
- On first opening Tree, KeepThat expands a learned profession when available. Otherwise the first visible group opens. Explicit selections and searches take priority.
- **Ledger** shows required, owned and remaining quantities. Use the column heading to sort by shortage. Unknown amounts come last. Expand a row to change marks or select **Recipes & stock**.
- **Gallery** groups icons by profession. Select a tile to open a movable inspector. Select another tile to reuse it. Escape closes the inspector first.

A plus sign after a quantity means the count is incomplete. A question mark means the quantity is unknown. A dash means there is no target. Right-click the item summary for actions. Hold Shift over it for more details. A category change applies to this item across professions in the current profile. Shopping lists use the whole profession, independent of search.

If a page fails to load, select **Retry** or choose another page. The settings window stays open.

### Page reference

- **Home:** the selected cards have a checked box and a gold edge. Choose what to mark and where to show it. Endgame and tooltips start on; leveling, loot toasts, and icon tint start off. Choose bags, bank, and merchant for icon tint. **Login reminder** (on by default) tells you at login when a character's bank or mailbox is not counted in your stock. **Recipe order**, under Tooltip line, sorts the recipe lines in Shift details: **Learned first** (default), **Not learned first**, or **Highest skill first** (greyed out while the tooltip line is off).
- **Materials:** organized by profession, then material, following what you mark on Home. A small square in each tint color shows whether a material is for endgame, leveling, or both. Each material page shows its icon and name (in quality color), **Keep for endgame** / **Keep for leveling** toggles, what it is used for, how many you still need, every recipe that uses it, your stock (`Your stock`: `55 owned - 20 on this character, 35 on your other characters`, then a line per character such as `Bankmule: 30 in the bank (3 days ago)`), and a button that copies its Wowhead link. Search by part of an item name at the top and press Enter; **Clear search** works from any profession page, and search lasts only for the session. Open **Shopping lists** above the browser to export a profession’s endgame or leveling list to Auctionator. The drawer also shows the leveling estimate when enabled. Refreshing the list keeps your selected item if it still matches. Materials added by an update start on; ones you turned off stay off.
- **Integrations:** Baganator, Bagnon, EllesmereUI Bags, Auctionator, and Profession Journal (DFL Profession Journal), each with its status (**Available**, **Not installed** or **Turned off**), a check box and what it adds. Under Auctionator, **Estimate leveling cost** (off by default) shows the leveling cost estimate on profession pages and in the Shift tooltip (greyed out with a reason when Auctionator cannot be used). Integrations are not yet available on Classic Era.
- **Appearance:** four tabs.
  - **Theme:** choose the colors of KeepThat windows: **Classic** (default), **Black**, **Hearthforge**, **Frostguard**, **Wildgrove**, **Arcane Spire**, or **Tidecaller**. You can also change their size, background color, and opacity. KeepThat starts with its own theme. Turn off **Use its own theme** to share one theme with all compatible addons. Changes show at once, without a reload. Loot toasts and item marks keep their own colors. Each profile saves its own choice. If you used KeepThat before 1.1.0, your profiles keep **Black**. New profiles and a reset start with **Classic**. If a saved theme is no longer available, KeepThat shows **Classic** and keeps the saved value.
  - **Notices:** select **Show sample** to see a silent sample, even with loot notices off. If the sample fails, select **Retry**. Below that, change the size, colors, opacity, and position of notices, or mute them.
  - **Tooltip and tint:** choose an **Example** and select **Show sample** to see an item tooltip or an icon tint. Below that, choose the category colors and the icon tint strength. Cancel to keep the saved color. Enter a percentage and press Enter to apply or Escape to discard.
  - **Sound:** choose a sound cue and a volume channel. Select **Play** to hear it. A warning explains why **Play** is unavailable.
- **Profiles:** open `/kt settings profiles`. **Switch profile** changes between shared and character settings. **New** and **Okay** create a profile with defaults. **Existing Profiles** switches without copying. **Copy From** replaces the active settings. **Reset Profile** restores the active profile to defaults. These changes affect everyone using that profile. **Delete a Profile** lists only unused named profiles. Check the names before confirming. During a test, use `/kt testsettings off` to restore your own settings. If Profiles is unavailable, reinstall the complete addon and reload. Other settings remain available.
- **Advanced:** Turn on recording to keep up to 300 lines locally. **Show debug report** opens a support summary. Resize the window to see more text or scroll to the end. Review it before copying. **Clear recording** asks first, also when nothing is recorded, and removes only the recorded lines and failures. Changing profiles cancels the request.
- **About:** see the addon version, getting started tips and a comparison of embedded and active libraries. Open **CLI** for commands. A newer active version can come from another addon. The source shown belongs to the packaged file. Use **Advanced → Show debug report** for full revisions and file hashes. Press Ctrl+C to copy the selected report or Escape to close it. For a single link, press Ctrl+C to copy, then Enter to close.

## Where the data comes from

- **Professions covered:** Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining (smelting).
- **Recipes and reagents:** each client's own game data (see [THIRD_PARTY.md](../THIRD_PARTY.md) for the builds).
- **Leveling routes:** wow-professions.com and Wowhead for Classic Era; Metabot and RankedBoost for WoW Forever; DFL Profession Journal when installed (read in game, never copied).
- **Endgame lists** include shared Era reagents and selected Forever additions such as Death Lotus and Fel Leather. An absent mark does not rule out other uses.
