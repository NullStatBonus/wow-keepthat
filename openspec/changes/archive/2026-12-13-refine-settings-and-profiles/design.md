## Context

KeepThat and LibThatThat share the standalone Ace3 window. The original profile switch has no named profile controls.

## Goals / Non-Goals

Keep the public keep decision unconditional and preserve existing mark semantics. Leave transaction UI to other addons.

## Decisions

Reuse AceDBOptions on the current database with per-host wrappers. Keep test profiles private. Separate Profiles from Advanced. Use compact Ace groups for preview and positioning. Keep previews above the dialog. Prefer native close chrome while LibThatThat #7 is pending. Retain the existing material tree pending the collection and inspection widgets in LibThatThat #6.

## Risks / Trade-offs

Never edit shared option definitions. Preserve unknown fields, existing profile selection and the fallback switch. Keep named profile labels out of diagnostics.
