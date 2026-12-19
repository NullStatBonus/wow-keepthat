package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "3146f9309e788aeb745e6727297063c6ec72bf36a034e8ac046bbe90d10a050f"

line(active, status) := sprintf("LibThatThat-1.0 embedded=14 active=%s status=%s embeddedRevision=5de0f3eff1ec62d9abef9588ea747061f5dd2f89 embeddedSHA256=3a47386530f27582d15a8d10a259287b20f522233ee6a10e15d812c4cdb2d213 activeSource=unknown", [active, status])

expected := [line("15", "newer"), line("14", "matching"), line("15", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
