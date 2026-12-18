# Design
## Context
The editor creates sliders before KeepThat substitutes its rows. The shared controller closes the window before calling its failure handler.
## Goals / Non-Goals
Keep one window, Ace ownership and the same settings across client and provider changes. Keep the untagged 1.0.0 version.
## Decisions
Pass descriptors from registered options at construction. Use shared exact entry and notification styling. Pass the Ace picker to the shared color field. Recover failed pages through shared status and action widgets. Preserve the original error for diagnostics and guard recursive failure.
## Risks / Trade-offs
Check both provider orders. Verify the archive independently of the checkout. Keep native observations and comparison evidence local.

## Control inventory for #82 and #83

The owner approved implementation with the existing Materials inspector and Profiles manager. The release candidate uses LibThatThat 1.0.11. The prior package remains the rollback target until native sign-off.

| Surface and source | Shared control | KeepThat responsibilities |
| --- | --- | --- |
| Options.Open, OpenMaterial, OpenSearch and launcher | NewSettingsWindow and recovery status ([#31](https://github.com/NullStatBonus/wow-libthatthat/issues/31)) | Route deep links, log errors and report missing libraries |
| Options.Home | page.cards and registered Ace controls | Validate independent marks and locations |
| Options.CollectionSource and collectionPage | NewCollectionPage, NewCollectionBrowser, Inspect, NewItemCue, NewActionMenu and NewStatus | Supply profession paths, stock, recipes, actions, view selection and filters |
| Options.Integrations and providerPages | IntegrationPages, NewFeaturePage and registered Ace controls | Detect providers, authorize export and calculate quantities |
| Options.AppearancePage | NewForm, NewAppearanceEditor, exact ranges, shared color picker and status | Convert units and bind the saved profile |
| Appearance preview | NewNotificationPreview and NewSoundPicker | Resolve cues, channels, samples and explicit playback |
| Toast.ShowMover and position actions | NewMove, NewActions and NewToastStack | Drag an anchored frame and commit the position only for the original profile |
| Toast.factory, Demo and Handle | NewToastStack ([#35](https://github.com/NullStatBonus/wow-libthatthat/issues/35)) | Keep count merging, reclassification, vertical stacking and the timer that pauses behind samples. NewToastQueue cancels on hide and cannot pause this timer. |
| Options.Profiles and SwitchScope | ProfileOptions, AceDBOptions and NewConfirmation | Protect test settings and confirm profile operations. The labeled header action uses the available undo slot. |
| Options.Advanced and About | Registered Ace options and NewConfirmation | Supply commands, diagnostic state and active versus shipped revisions |
| Export.Show and Adapter.ShowCopyBox | NewCopyWindow for diagnostics, exports and quick links | Generate report text, redact and supply URLs |
| Overlay.Apply and Adapter.ShowTintSample | NewIconOverlay ([#39](https://github.com/NullStatBonus/wow-libthatthat/issues/39)) | Discover item buttons, provide sample icon, map layers and recheck protected slots. Retain the old texture path pending five native sign-offs. |
| Tooltip.Attach and Preview | ItemTooltips.Register and AttachWithShift ([#40](https://github.com/NullStatBonus/wow-libthatthat/issues/40)) | Classify and format details. The synthetic sample owns its GameTooltip. Retain legacy hooks for old providers only. |
| Addon.OnEnable, bag and stock integrations | Host events and Blizzard attachment points | Own event registration, secure button discovery and inventory state |
