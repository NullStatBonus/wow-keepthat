package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "41764b67d73f33a91809fe6d46419ed9d39cbb70cc686e1740981b2a0cf25b04"

line(active, status) := sprintf("LibThatThat-1.0 embedded=15 active=%s status=%s embeddedRevision=7936509d7dabb078616650c8dc34bce7d6d1af1f embeddedSHA256=822f363a827bfadc4c77bd6a4c52923537e980a40fbecab1ea79f55bebccc2ce activeSource=unknown", [active, status])

expected := [line("16", "newer"), line("15", "matching"), line("16", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
