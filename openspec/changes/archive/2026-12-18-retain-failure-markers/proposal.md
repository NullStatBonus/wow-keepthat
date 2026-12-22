## Why

The shared logger retained error severity but dropped the failure marker used by the three feature plans.

## What changes

Restore the marker in saved error lines and keep the original reason in memory.

## Capabilities

### Modified Capabilities

- `checkthat-integration` preserves failure detection with the shared logger.

## Impact

Keep the existing plan IDs and untagged 1.0.0 version.
