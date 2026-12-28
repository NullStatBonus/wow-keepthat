## Why

Loot toasts could cover alerts from other addons, because each addon drew its own stack. LibThatThat minor 21 provides one shared stack.

## What Changes

- Update embedded LibThatThat from 1.0.20 (minor 20) to 1.0.21 (minor 21).
- Send loot toasts and samples through `RegisterNotices`. KeepThat still decides what to show, the wording and the sound.
- Hand over a changed toast place, lock, size, opacity and background color once per profile. Every profile joins the shared stack, and the old place and look return with **Show in its own group**. The old saved values stay.
- Follow the LibThatThat settings standard: Appearance tabs Theme, Notices, Tooltip and tint, and Sound; one **Show sample** button per tab; the same names, gaps and help lines as the other addons.
- Start new players, new profiles and resets with the Classic theme. Profiles from before the update keep black windows.
- Point the `appearance.toast.*` keys for opacity, scale and lock at the shared notices look, with the same names and units. The size goes from 25% to 250%.
- Copy, reset and delete the notice place and look together with the KeepThat profile.
- Keep KeepThat's own toast only when the library has no shared notices.
- Answer the shared `keep-item` question on the LibThatThat message bus with the decision of `KeepThat_ShouldKeep`.
- Follow the LibThatThat commands standard: one command list for **CLI** and `/kt help`, `/kt get` lists all settings, the same replies, and one **Clear the recording?** question. No command goes away.

## Impact

- `KeepThatDB.global.notices` is new. LibThatThat owns it.
- A group of its own shows three toasts at once, as before. The owner decided this on 2026-12-27.
- The owner approved the toast look on 2026-12-27, and decided the same day that every addon gets the Theme and Notices tabs (issue #99).
