package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "a7bb2aa2d428d78933f2f95bd9ae163428537a20cc00a6be11862a3f1e868666"

line(active, status) := sprintf("LibThatThat-1.0 embedded=17 active=%s status=%s embeddedRevision=b27671ad6d76c054833a7c480273b68111f86b7d embeddedSHA256=537e16ed7e29a04aeab934dfba47fce78071599c109a9ea2c9da874663b022c6 activeSource=unknown", [active, status])

expected := [line("18", "newer"), line("17", "matching"), line("18", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
    input.violations == []
}

deny contains "Library pin, diagnostics or UX boundary failed. Check build/libraries.json" if not valid
