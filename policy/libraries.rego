package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "11644b31ab07c3464ddd2b569f070244c60cacfaa04fa3fa2486ad6f49053881"

line(active, status) := sprintf("LibThatThat-1.0 embedded=6 active=%s status=%s embeddedRevision=3ea343289b964c84e94ccf47279bab3cbf4e6b16 embeddedSHA256=ba6ef8d1e507b0ec6d537163f4f55560821459e6482f39205d7ccdb03e421d9d activeSource=unknown", [active, status])

expected := [line("8", "newer"), line("6", "matching"), line("8", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
