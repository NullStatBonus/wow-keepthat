## Context

The current plan matches the area and failure marker together. An absent assertion could pass when a swap failed.

## Decisions

Add the marker once when writing to NewLogger. Remove the leading marker in the session callback. The callback still receives failures while recording is off. The support window never receives the raw reason.

## Risks

Retain one shared writer and the bounded history. The earlier fallback already includes the marker.
