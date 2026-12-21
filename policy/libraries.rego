package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "c2855af8518ce65b32ad46e54791bb11831a0eaa848bc08b1dc8c38e6ea611d0"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=757cc5959e206fa3923fb1a540867615f191afed embeddedSHA256=b3bc4dea4e5a07567d585a13d65e5084d1bc09e3b3885b782c54723487c6b1b3 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
