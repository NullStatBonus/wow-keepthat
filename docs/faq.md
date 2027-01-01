# KeepThat — FAQ & Troubleshooting

![KeepThat — Know What to Hoard. Know What to Sell.](images/banner-hoard-vs-sell.jpg)

**[Overview](../README.md)** · **[Settings & Setup](settings.md)** · **[Commands](commands.md)** · **FAQ & Troubleshooting** · **[Changelog](../CHANGELOG.md)**

---

Edge cases, client differences between **WoW Forever** and **Classic Era**, and how to report a bug.

## Tooltip line & recipe status

- **Errors never spam Lua popups:** if something goes wrong while drawing the tooltip line (for example after a game patch), KeepThat turns the tooltip line off until the next reload instead of showing a Lua error, and `/kt log` shows the last failure category.
- **Classic Era vs. WoW Forever:** `Learned` and `Not learned` show on WoW Forever only in this version. On Classic Era, recipe lines show their skill color only, and there is no `Open …` hint.
- **Why does a recipe show only a color instead of "Not learned"?** Open each profession window once per character so KeepThat can learn which recipes you know. Until then a recipe shows only its color, never `Not learned`.
- **Why does an unlearned recipe have no color?** The skill needed to learn a recipe is not in the game data. Below its yellow rank, a recipe you have not learned shows no color because it could be orange or not learnable yet.
- **How is green rank calculated?** Green starts halfway between the yellow and gray ranks.
- **Dropped professions & linked windows:** dropping a profession forgets its recipes. Another player's linked profession window is never recorded as yours.

## Bags & icon tint

- **Settings or report unavailable.** Retry the current page or open **Advanced** to retry a report. If the category is missing, type `/kt`.
- **Bag addon updates:** if a bag addon changes in a way KeepThat does not expect, KeepThat turns that integration off for the session. The bag addon keeps working, and you see no error. `/kt log` shows the integration state.
- **Buttons built before KeepThat started:** Bagnon and Baganator buttons that were built before KeepThat started show no tint until a `/reload`. This normally does not happen because KeepThat starts at login, before any bag is opened.
- **Classic Era bags:** third-party bag integrations are not yet available on Classic Era. The icon tint still works in Blizzard's default bags and bank.

## Integrations

- **Missing Shopping lists button:** On WoW Forever, check that Auctionator is installed and enabled under **Integrations**. The button stays hidden on Classic Era and when export is unavailable.
- **Auctionator cost estimate scope:** the cost estimate covers leveling materials only. Endgame lists have no quantities yet, so they have no estimate.
- **Auctionator shopping list quantities:** Check your stock with `/kt status stock`. Visit missing banks or mailboxes. Incomplete counts produce searches without quantities. The list buys direct ingredients and skips the raw inputs needed only to craft those ingredients.
- **DFL Profession Journal fixed route:** Profession Journal's live plan (which changes with your bags and prices) is not used; KeepThat uses its fixed route for your faction so counts stay steady.
- **Toggling Profession Journal:** turning Profession Journal off on the **Integrations** page removes the materials only its route uses from **Materials**, `/kt find`, leveling counts, and Auctionator lists at once; turning it on brings them back with no reload needed. Stock keeps counting them either way.
- **Missing Profession Journal counts:** where Profession Journal gives no count for the steps still ahead, KeepThat shows no count rather than claiming you have enough.
- **CheckThat (for testers):** KeepThat integrates with [CheckThat](https://github.com/NullStatBonus/wow-checkthat) for automated in-game test plans. CheckThat support has no setting and no row on the **Integrations** page, and changes nothing players see. `/kt log` lists it as `checkthat` under `Integrations:`, and if a CheckThat call fails, KeepThat stops calling it for the session and records the reason.

## Stock across characters

- **Scope:** only characters on the same realm and faction are counted. The guild bank and account bank are never counted.
- **WoW Forever realms:** WoW Forever has no realm names, so "same realm" means the same ruleset (PvE, PvP, RP, RP-PvP, or Hardcore). When updating from 0.4.5 or earlier, each character's stock is shared with its alts again once that character logs in.
- **First visit required:** a character counts after it logs in once with KeepThat. Its bags count right away; its bank and mailbox count once you open them.
- **Mail in transit:** mail on its way to another character is not counted until it arrives.
- **Closing bank or mailbox quickly:** closing the bank or mailbox right after moving something can leave it "not counted" until your next visit, rather than risking counting a stack twice.
- **Profession Journal materials in stock:** with DFL Profession Journal installed, materials only its route uses are counted too, starting the next time each bank and mailbox is opened.
- **Mailbox 50-mail cap:** only the mail the game shows is counted, so a mailbox with more than 50 mails can be short.
- **Cash-on-delivery (CoD):** CoD items count before they are paid for.
- **90-day expiry & deleted characters:** characters not seen for 90 days, and bank or mailbox counts older than 90 days, are left out. A renamed or deleted character drops out the same way.
- **Multiple characters leveling the same profession:** two characters leveling the same profession both count the same shared stock.

## Profiles & upgrades

Exit the game and back up `WTF` before updating. Replace the addon folder only. Verify your active profile, disabled items, stock and toast appearance after login. To roll back, exit the game and restore both the previous addon and the matching saved settings. KeepThat leaves stock written by a newer format untouched.

- **Per-character settings on WoW Forever** are still available on **Profiles**. Select your character in **Existing Profiles**. Select **Default** to return to shared settings.
- **Look and place of loot notices:** both are on **Appearance → Notices**. After the update, loot notices join the stack of all compatible addons. To get back a place, lock, size, opacity or color you changed before, turn on **Show in its own group**. Copying or resetting a KeepThat profile also copies or resets them.
- **Loot notices show at another place than other notices:** on **Appearance → Notices**, turn off **Show in its own group**. If you set places in MissedThat, check that Loot is in the main group there. KeepThat before 1.1.0 does not use the shared place. `/kt log` shows the current one after **Toast place**.
- **I see no loot notices:** check that **Show notices on screen** is on in **Home**, then open **Appearance → Notices** and check that **Mute** is off.

## Test runs

- **What happens to my settings during a test run?** When a CheckThat test run of a KeepThat plan starts, KeepThat puts your settings aside and uses test settings (defaults, with the icon tint and leveling marks on). When the run ends, your settings come back exactly as they were, and changes made during the run are dropped. This also happens at your next login if the run ended while KeepThat was off, or if you removed CheckThat. Your stock, recipe records and debug log are never swapped. See [Test settings](settings.md#test-settings-for-testers).
- **My settings look like defaults and I am not testing.** Type `/kt testsettings`. If test settings are on, `/kt testsettings off` gives your settings back.

## Settings recovery

If a page fails, select **Retry**. You can still open other pages. If the problem continues, use `/kt log` to copy the report. If the settings window cannot open, check that the full KeepThat folder is installed and reload.

## Reporting a problem

1. Type `/kt debug on` in chat.
2. Perform the action that went wrong.
3. Type `/kt log` and review the support summary. Names, raw errors and recorded lines stay local. Missing banks and mailboxes have separate counts.
4. Press **Ctrl+A**, then **Ctrl+C** to copy the report.
5. Open an issue with a short description, your client (**WoW Forever** or **Classic Era**), and the copied report.

Other helpful diagnostic commands:

- `/kt log clear` — asks first, then clears recorded lines and failures (keeps gameplay data and settings).
- `/kt probe` / `/kt probe hover` / `/kt probe path <name>` — generates a game API report for the client, the item under the mouse, or a specific global table.
- `/console scriptErrors 1` — shows Lua errors as popups if you are debugging in game.
