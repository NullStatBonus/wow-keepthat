# Design

The owner approved the revised Profiles, missing dependency and About mock in the browser. The local review file is `build/followup/review.html`. The original #82 inventory is in [finish-release-settings](../2026-12-18-finish-release-settings/design.md). These rows supersede its matching entries.

| Surface | Shared implementation | Host responsibilities |
| --- | --- | --- |
| Options.Profiles and SwitchScope | Registered profiles path, cached ProfileOptions and NewConfirmation | Validate names, hide reserved data, prevent changes in test mode and scope confirmation to the original profile |
| Options.About and aboutPage | NewFeaturePage with NewAbout and NewStatus | Localize command help and pass the generated pins |
| Libraries.Row and Report | LibraryVersions and VersionReport | Preserve existing diagnostic keys and report missing providers |
| AppearancePage | NewAppearanceEditor and NewFieldRow with previewColor | Use draft RGB for the sample only. Discard the draft on cancellation and scope change. |

The native bag and Shift verification gates remain independent. Keep the previous adapters until those checks pass.
