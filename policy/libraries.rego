package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "2e6ac2e67d89510d0f1384354bb95d784cf3ad03938410329b440387ba797870"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=793d01fd8cdda5ee18992f908873db8327a7e2f1 embeddedSHA256=d51258ac28d82bf483713559b97efcb6ad5fbc38b5d70f5e6507382c282797e5 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
