## Context

The approved review for #82, #83, #86 and #87 covers brief and full status, local stock detail, the support window and settings recovery. This extends the existing shared settings inventory.

## Decisions

Resolve the active minor 12 methods independently at use time. The logger reads the current profile and global history. Only an absent API uses the previous path. Retain earlier strings until normal rollover. The new clock prefix leaves the server session value intact.

Separate local diagnostics from the copy payload. Build a summary from explicit fields before selecting a renderer. Both shared and fallback windows receive the same text. Free text can contain arbitrary names or links, so the summary excludes history and error messages. Probe remains separate.

Keep the two native item checks independent. Retain one working fallback per surface pending client review. KeepThat makes no purchase decisions and has no merchant companion panel.

## Risks

Host availability varies by client. Unknown counts and freshness stay unknown. CheckThat #1020 tracks the handoff check for absent providers. Rollback restores the previous addon package without a database conversion.
