package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "1bb84413b3f9735e3326866aa5070b1568c4c0222a06d0a8c8106e32e1a6ecae"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=c67ab344cae402b0512bc0e8d505df4f437d26a0 embeddedSHA256=4b1cc7055a6ee2d61b7eb65f81a9f5832933bc9caa8498b9b67a475856e4f7f5 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
