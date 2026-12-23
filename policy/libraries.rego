package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "52552fe60a1d3e901e5dbb0599ff6414538653632cf4e2f06030d759a9176aec"

line(active, status) := sprintf("LibThatThat-1.0 embedded=19 active=%s status=%s embeddedRevision=6659d45bb201ee811a9bb86f7cee74d2795117f0 embeddedSHA256=8d919ffb1daff951ab329c948218df165ff68cc8b6f11a7b976dc3ed416e2efa activeSource=unknown", [active, status])

expected := [line("20", "newer"), line("19", "matching"), line("20", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
