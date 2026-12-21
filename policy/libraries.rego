package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "ba7cf595e4828c9c0c4cd9198109b22c894bb21c418315205a094c72a3c4e343"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=25f78845b71a269233e51c2d4ec84d479050fb9c embeddedSHA256=7325a0f5ad6e7ad6b450542527f7b69aafb9c7e53e99bcd00f0d055a9793ed73 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
