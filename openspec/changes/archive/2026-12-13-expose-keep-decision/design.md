# Design

## Context

Normal context creation records skills and removes obsolete recipes. Demo tooltips override real marks.

## Goals / Non-Goals

Reuse the real classifier and current profile. Keep all merchant actions outside KeepThat.

## Decisions

Gate the query on startup and client item information. Use the model directly with read-only inputs and catch errors at the public boundary. Avoid caching decisions across profile changes. An explicit keep is a material re-enabled in its active category. No separate list is needed.

## Risks / Trade-offs

An uncached item can delay a sale. Callers can retry once the client resolves it.
