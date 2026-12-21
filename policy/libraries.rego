package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "c5f75f5f16a67c5b6c4591eff33e9e2b8c7d4776ea116415687e07bae694aa21"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=58845a4b0d892063c194d34bf17003528eb77146 embeddedSHA256=1577cefe53ea1a07acdc72530846dde81cce25e82397be6767f6e24465030d83 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
