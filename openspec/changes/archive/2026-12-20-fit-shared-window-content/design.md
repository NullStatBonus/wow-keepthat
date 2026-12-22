## Context

The shared copy controller can now give the history area the available height. The shared settings window hides its fixed heading when the picker already names the page.

## Goals / Non-Goals

Keep the packaged addon independently usable and its diagnostics verifiable. Keep the existing copy actions, Home cards, About page and layouts. No new settings or host widget code.

## Decisions

Stage the library with its verified embed tool and KeepThat's own Ace modules. Keep both client manifests on the same files. Update the expected package digest and provider report in the existing policy. Verify the settings picker across width and height changes and copy short and long reports through KeepThat's export entry point.

## Risks / Trade-offs

LibStub keeps the first provider at an equal minor. If an earlier private minor 17 loads first, its old layout can remain visible. KeepThat reports only the bundled revision as known.
