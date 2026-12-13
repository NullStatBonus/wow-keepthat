## Context

The diagnostic pilot covers copy only. AceConfig already owns the tree, search, confirmation and profile callbacks.

## Goals / Non-Goals

Keep that lifecycle and the existing item model. Share surface, drag and copy behavior.

## Decisions

Use a separate AceGUI checkbox style for major choices. Resolve helpers at use time. Generate the manifest from loaded modules and verify it independently with runtime samples.

## Risks / Trade-offs

Shared AceGUI widgets are pooled. Restrict decoration to host controls and restore window styling on release. Keep saved alphas and provide fallback behavior for missing helpers.
