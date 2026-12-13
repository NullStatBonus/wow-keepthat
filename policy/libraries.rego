package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "8968ac4022d78346f4e008b96fe37eb5f888b35b6d6fe98a58a28f374f8aad38"

line(active, status) := sprintf("LibThatThat-1.0 embedded=3 active=%s status=%s embeddedRevision=c6e8cb9606cdd91ae86f14063546a35e83c23609 embeddedSHA256=1d75c56163e499d6c42df2c1ea6cb0e2d524bd458d46c8bd050141fc263587d5 activeSource=unknown", [active, status])

expected := [line("8", "newer"), line("3", "matching"), line("8", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
