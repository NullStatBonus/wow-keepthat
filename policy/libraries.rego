package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "f53e2efa8bdc8a5f166c20f5a5a38bf9b111b9d3c423373126eac20b9ea51fec"

line(active, status) := sprintf("LibThatThat-1.0 embedded=12 active=%s status=%s embeddedRevision=c29cbf81587cf04475aa098e9bb1f8f3fbab5b09 embeddedSHA256=2834d4e826bfec49f652c3c6bb7cd9cff872112a1d0e35eea0377be5317f3467 activeSource=unknown", [active, status])

expected := [line("13", "newer"), line("12", "matching"), line("13", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
