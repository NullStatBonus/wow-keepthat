package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "12c37b5d6a5377592ffc4edb907cf53b7bcb96419e742758bfeb7fac9d9f264b"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=df14e42db8af6f61fce55a18e3b2079391510864 embeddedSHA256=f97ab9e81167e92786cdbe1da90456fe611a560214f643778449da745e36b3ed activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
