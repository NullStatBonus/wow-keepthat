package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "61243dc216127d4dc5c04421ae9d45488179f23e2a511b29746043fd8322a316"

line(active, status) := sprintf("LibThatThat-1.0 embedded=4 active=%s status=%s embeddedRevision=ae660c1214b9cd0d093e65e609f4c7777ccb43d1 embeddedSHA256=b75b31f6abaf291d1a5d927224f0303b20a3a96ac6e150aa77b8ab7c303e97ed activeSource=unknown", [active, status])

expected := [line("8", "newer"), line("4", "matching"), line("8", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
