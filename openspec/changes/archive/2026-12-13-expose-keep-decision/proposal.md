# Proposal

## Why

SellThat needs to check protection again before a sale. A missing answer must never look like permission to sell.

## What Changes

Expose a read-only item ID query on both clients. Keep sale decisions in the caller.

## Capabilities

### New Capabilities

- `keep-decision` covers the public three-state query in issue #59.

### Modified Capabilities

None.

## Impact

KeepThat classification context, tests and integration guides. No dependency on SellThat.
