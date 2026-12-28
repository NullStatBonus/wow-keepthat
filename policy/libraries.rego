package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "90a905a693ac81c71561c36ba910b47f2d0c5e151dcc674860b4d34ba00304ef"

line(active, status) := sprintf("LibThatThat-1.0 embedded=21 active=%s status=%s embeddedRevision=2868f3500c24a45bf3325809611cee1a9c581f17 embeddedSHA256=dfe099cb028ce00de70d0a030cbb705d3908d2154b1603730e9826d5950b33a7 activeSource=unknown", [active, status])

expected := [line("22", "newer"), line("21", "matching"), line("22", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
