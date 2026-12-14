package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "7fc2719eefda7751165557e92c0836ad833772f80eccf93d3c4bf9578c6a3173"

line(active, status) := sprintf("LibThatThat-1.0 embedded=5 active=%s status=%s embeddedRevision=2c9fbeffc35b14f4737d080e9673a99d8bedcf06 embeddedSHA256=6f65798f0da304c99a1205903e81057a7529e5d5dabaeaffb1f02342507df4fb activeSource=unknown", [active, status])

expected := [line("8", "newer"), line("5", "matching"), line("8", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
