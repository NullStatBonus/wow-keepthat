## Context

Library versions can change when another addon loads.

## Decisions

Use the shared About renderer to measure the content and compare embedded and active versions on refresh. Keep the existing CLI tab.

## Risks

Narrow windows can wrap long library names. Use the library's responsive layout and check both simulated clients.
