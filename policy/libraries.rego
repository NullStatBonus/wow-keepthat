package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "ea9719055631c4866af5f34237b152a7ce81de501c8b83446cf78039a9003f61"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=0a862587c00875561730170d52ca562f95a86927 embeddedSHA256=d51258ac28d82bf483713559b97efcb6ad5fbc38b5d70f5e6507382c282797e5 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
