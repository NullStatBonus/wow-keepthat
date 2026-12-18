## Context

Expanded raw inputs remain useful marks but are alternatives to buying an intermediate. Some guide steps conflict with client data.

## Goals / Non-Goals

Cover #67–80, #14 and #31. Leave repeat timing and endgame target quantities out.

## Decisions

Generate shopping overrides only where direct demand differs from marking demand. Deduct production within a guide before comparing alternatives. With uncertain stock, omit quantities and cost instead of inventing a deficit. Keep ordinary tooltips compact. Retain per-client Ace fallback and saved keys.

## Risks / Trade-offs

Client data may disagree with live gains. Cross-check in game. Pin CI dependencies and validate the same ZIP used for uploads. Keep rollback possible with a pre-upgrade backup.
