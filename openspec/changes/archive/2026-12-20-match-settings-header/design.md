## Context

The window already calls the host's scope function on refresh.

## Decisions

Use the existing settings title and scope slots. Format the name in the host locale and escape pipes once at display time. Preserve the explicit test settings indicator.

## Risks / Trade-offs

Test changes on the open window so a stale label or a modified profile key fails the check.
