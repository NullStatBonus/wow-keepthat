package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "40c065839d5f2a14beb17fbcdb4711bd024168c0fd90d7a0bcecd1067a526bfc"

line(active, status) := sprintf("LibThatThat-1.0 embedded=11 active=%s status=%s embeddedRevision=9d7fd38344fa177eafdfe563f7cafdd12c01810e embeddedSHA256=643e7ed7e0ae5a096755ae88b4f7bd3c1173f4b73aa28abcc00e708d48b06791 activeSource=unknown", [active, status])

expected := [line("12", "newer"), line("11", "matching"), line("12", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
