# Changelog

## 1.1.1

- Changed: **Debug report.** `/kt log` now tells where your loot toasts show.
- Fixed: **WoW Forever recipes** showed old material amounts. They now match the game after the December changes.
- Fixed: **WoW Forever recipes** missed six new recipes. KeepThat now includes them.

## 1.1.0

- New: **Shared notices.** Loot toasts share one stack with notices from other compatible addons. They do not cover each other.
- New: **Notices tab.** Change the size, colors, opacity and position of loot toasts, or mute them.
- New: **Messages.** Other compatible addons can ask KeepThat if you want to keep an item.
- Changed: **Your old toast look.** Toasts join the shared stack after the update. Turn on **Show in its own group** to get your old place and look back.
- Changed: **Toast size.** The size now goes from 25% to 250%.
- Changed: **Theme.** New profiles start with Classic. Your existing profiles keep their theme.
- Changed: **Appearance.** The tabs are now Theme, Notices, Tooltip and tint, and Sound.
- Changed: **Commands.** `/kt help` and the CLI tab show the same list. `/kt get` lists all settings.
- Changed: **Clear recording.** KeepThat always asks before it clears the recording.
- Changed: **Library.** KeepThat now includes LibThatThat 1.0.21.

## 1.0.8

- New: **Themes.** Choose a window theme in Appearance without a reload. Each profile saves its own theme.
- Changed: **Colors.** Menus, confirmations and the copy window are now black, like the settings window.
- Changed: **Library.** KeepThat now includes LibThatThat 1.0.20.

## 1.0.7

- Fixed: **Icon tint** could disappear when you hid and showed the interface. The tint now returns.
- Fixed: **Tooltips** from other addons did not show the KeepThat line on WoW Forever. They show it again.
- Fixed: **Find.** `/kt find` left the material behind an open Shopping lists drawer. The drawer now closes first.
- Fixed: **Samples.** `/kt test toast` and `/kt demo` reported samples that did not show. They now ask you to wait.
- Fixed: **Clear log** could stop until a reload, or keep old failures. It now recovers and clears them.
- Fixed: **Chat.** KeepThat gave no answer when a library was missing. It now tells you to check your installation.

## 1.0.6

- Changed: **About.** See getting started tips and compare included and active libraries without expanding a list.

## 1.0.5

- Fixed: **Settings.** KeepThat was missing from the AddOns list on WoW Forever.

## 1.0.4

- Changed: **Windows.** Separate Appearance controls and move command help to the CLI tab.
- Changed: **Settings.** Explain each Settings section without repeating the Home summary.
- Changed: **Close.** Use the shared slate button with a crimson hover.

## 1.0.3

- Switch Materials views with tabs that keep your search and selected item. Open provider settings directly under Integrations on Forever.
- Changed: **Appearance.** Related preview actions sit together and wrap in narrow windows.
- Changed: **Previews.** Retry a busy loot preview when the live notifications finish. Tooltip and tint failures identify the affected sample.
- Changed: **Settings.** Short buttons and choices stay compact. About displays the version and opens the debug report.
- Fixed: **Sound.** When a sound pack is missing, Play now uses the same fallback as live loot. Your saved cue returns when the pack is available.
- Fixed: **Settings header** could treat profile names as formatting. It now shows literal names.

## 1.0.2

- Fixed: **Compact settings.** The page name appeared twice. The page menu now shows it once.
- Fixed: **Copy window.** Short reports left a large empty area. The text box now fills the window.

## 1.0.1

- Changed: **Home** now groups the Bags, Bank and Merchant choices under Icon tint.
- Changed: **Integrations** and **Advanced** use the same controls as the other settings pages.
- Fixed: **Shopping lists** returns to the same material after you select Back.
- Fixed: **Loot alerts** take priority over sample messages.
- Fixed: **Advanced** lets you retry a failed copy window without creating another report.

## 1.0.0

- New: **KeepThat marks more WoW Forever materials**, including Death Lotus and Fel Leather.
- Changed: **Icon tint strength** now defaults to 50%.
- Changed: **Shopping lists** now groups Auctionator exports and estimates by profession in Materials.
- Changed: `/kt status` shows a summary. Use `/kt status all` for the full list.
- Changed: The support report excludes names and recorded lines.
- Changed: **Profiles** now shows one confirmation for each switch, copy, reset or deletion.
- Changed: You can delete only unused named profiles.
- Changed: Buttons show clearer feedback when you point to them or use the keyboard.
- Changed: Preview colors before you save them.
- Changed: Hold Shift to see stock first and recipe details below it.
- Changed: Materials opens a profession you know when possible.
- Changed: Classic Era shows one notice for unavailable integrations.
- Fixed: An idle tracker could block chat and movement keys.
- Fixed: Failed loot previews gave no feedback. You can now retry the sample in Appearance.
- Fixed: **Appearance** could open a second settings window. You can now retry a page in the same window.
- Fixed: CheckThat could miss failures when KeepThat switched test settings.
- Fixed: Shopping lists previously included both crafted materials and the ingredients to make them.
- Fixed: Incomplete stock counts could show a purchase quantity and cost that were too high.
- Fixed: Some leveling guides counted recipes that could no longer increase your skill.
- Fixed: A discarded loot alert could block the next alert for that item.
- Fixed: Status commands previously showed the same information for different topics.
- Fixed: Some integration links could fail to open settings.

## 0.10.0

- New: **Choose Tree, Ledger or Gallery in Materials.** Each profile remembers your choice.
- New: Sort materials by shortage in Ledger.
- New: Open a movable item window from Gallery.
- New: Choose the toast background color and adjust icon opacity separately from text.
- New: Choose a sample and press Play to hear the selected sound.
- Changed: Each integration has a settings page with its status.
- Changed: Settings align checkboxes with other controls and group the locations for icon tints.
- Changed: Only Done saves the toast position.

## 0.9.0

- New: **The settings window shows your active profile** and switches to a page menu in small windows.
- New: Press Alt+Up or Alt+Down to change pages.
- New: **Profiles** lets you create, choose, copy, reset and delete settings profiles.
- Changed: Integrations groups addons by purpose and shows status beside each description.
- Changed: Appearance groups previews and shows Done and Cancel only while you move the toast.
- Changed: Use **Open KeepThat** on any KeepThat page in Blizzard settings.
- Fixed: Previews could appear behind the settings window.
- Fixed: The close button could show a clipped letter instead of a close icon.
- Fixed: The profile switch could change your own settings during a test or fail to show a confirmation.
- Removed: The practice guide and merchant list no longer appear. Vendor addons can still check marked items automatically.

## 0.8.0

- New: **Start the guide on Home** to try material marks, search and a loot preview without changing your settings.
- New: **Merchant companion** lists marked stacks in your bags and items you can buy back. Turn it on from Home.
- New: **About shows the library versions** that KeepThat includes and the versions your game uses.
- New: **Test settings for testers.** Type /kt testsettings on to put your settings aside. Type /kt testsettings off to get them back.
- New: A CheckThat test run of KeepThat turns test settings on. Your own settings come back when the run ends.
- Changed: **Settings show the active profile** and explain each material choice.
- Changed: New profiles use 15% icon tint and 80% loot panel opacity.
- Changed: The debug window selects the full report for copying. Press Escape to close it.
- Changed: The feature test plans no longer ask you to change settings before the checks.
- Changed: **Vendor addons can check which stacks KeepThat marks to keep** before each sale.

## 0.7.3

- Changed: **The in-game test plans changed.** One short plan now checks the basics, and three plans check the features.
- Fixed: **The debug report no longer fills with repeated cost estimate lines.** Before, each page draw added the same lines again.

## 0.7.2

- Changed: **WoW Forever leveling counts now follow the current guides.** Before, some counts were too low.
- Changed: The WoW Forever data now matches game build 1.60.1.71139. One new Leatherworking recipe is included.

## 0.7.1

- Changed: **Nothing changes in game.** This release updates the developer files only.

## 0.7.0

- New: **KeepThat works with CheckThat, the in-game test runner.** Nothing changes in game for players.
- New: CheckThat can read the KeepThat version and check many test plan steps by itself.
- Changed: The test plan has a new first step that checks the version. The "No Lua errors" step is now step 1.2.

## 0.6.1

- Changed: **Nothing changes in game.** This release updates the developer files and the test plan only.

## 0.6.0

- New: **Cost estimate for leveling materials.** Turn on "Estimate leveling cost" under Auctionator on the Integrations page.
- New: The estimate shows below "Export leveling list" on each profession page.
- New: Hold Shift over a leveling material to see the cost of the quantity you still need.
- New: The estimate uses the prices from the last Auctionator scan. A missing or old price counts as unknown, not zero.

## 0.5.0

- New: **Hold Shift to see if you know each endgame recipe.** Each recipe line shows "Learned" or "Not learned" and its skill color, such as Yellow.
- New: Open a profession window one time. KeepThat then remembers the recipes of that character.
- New: Learned recipes show first. Use "Recipe order" on Home to change the order.
- New: On Classic Era, recipe lines show the skill color only.

## 0.4.8

- Changed: **Nothing changes in game.** This release updates the developer files and the test plan only.

## 0.4.7

- Fixed: **On Classic Era, leveling counts use your real skill rank.** Before, a collapsed Professions header on the Skills tab made the counts start at skill 1.
- Fixed: A guide with no count for the steps ahead now shows no count. Before, the tooltip said "You have enough." The Auctionator list also left the item out.
- Fixed: When you turn off Profession Journal, its materials go away from Materials, `/kt find`, the leveling counts and Auctionator. Before, they stayed until you reloaded.
- Fixed: The "Includes" shares for intermediates are never more than the count. Before, the shares could add up to more than the count.

## 0.4.6

- On WoW Forever, stock is recorded again (0.4.5 stopped recording it) and shared across your characters on the same ruleset.
- Stock totals no longer count a stack twice when you close the bank or mailbox right after moving it, and Profession Journal materials are counted across your characters.

## 0.4.5

- On WoW Forever, your characters on a realm share their stock again, and a character with the same first name as another no longer takes its settings.

## 0.4.4

- On WoW Forever, turning "This character" off and on again brings back your own settings instead of starting fresh.

## 0.4.3

- On WoW Forever, characters that use their own KeepThat settings keep them after the shared settings library update.
- Updates the bundled settings libraries, which fixes color pickers with transparency on WoW Forever.

## 0.4.2

- Loot toasts rise from their position, newest at the bottom, glide into place and fade in and out gently.

## 0.4.1

- Removes a library KeepThat never used; nothing changes in game.

## 0.4.0

- Loot toasts play a sound you can pick: the auction house sound by default, nine other well-known game sounds, sound packs, or none.

## 0.3.0

- Tooltips, material pages and the Auctionator list count what all your characters on the realm and faction hold, in bags, bank and mailbox, with a login reminder when a bank or mailbox has not been counted yet.

## 0.2.2

- KeepThat shows its badge icon in the game's AddOns list.

## 0.2.1

- Materials in the game's Options window opens the KeepThat window, fixing a long freeze; professions start collapsed, `/kt find` shows its matches in Materials, and the icon tint works with Baganator again.

## 0.2.0

- Customize toast opacity and scale, preview sample visuals, and move toasts with Done or Cancel.

## 0.1.0

- First release: tooltips mark crafting materials worth keeping for endgame and leveling, with optional loot toasts and bag icon tints.
