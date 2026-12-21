## Context

LibThatThat validates every destination before publishing any category. Era has an Integrations page. Forever has separate provider pages.

## Decisions

On Forever, register a stable first provider as the destination and route the click through the existing Integrations opener. This preserves the category identity while allowing detection to change after login.

## Risks

A hard-coded provider selection could open the wrong page. Exercise a different detected provider after registering twice.
