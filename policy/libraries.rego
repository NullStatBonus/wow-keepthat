package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "e34732e95bfbf54b4328210c2338c4895c0fa615cf0f85aec8c26dd0cbb8db86"

line(active, status) := sprintf("LibThatThat-1.0 embedded=20 active=%s status=%s embeddedRevision=56373dea6f15dfcdfd6129d6dc2da359d32f41a6 embeddedSHA256=517cb28f823a4c9cbe41143477a0baf42ac516fd7bcdf32bcf44358af1716a6d activeSource=unknown", [active, status])

expected := [line("21", "newer"), line("20", "matching"), line("21", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
