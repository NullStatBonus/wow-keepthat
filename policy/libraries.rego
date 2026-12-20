package main

import rego.v1

# Reviewed XML order, all loaded scripts, generated metadata and both notices.
package_hash := "7629a06dae395ad9bf0850ad7aec289d97d96863c79c852fc578bf25ac6f18c3"

line(active, status) := sprintf("LibThatThat-1.0 embedded=16 active=%s status=%s embeddedRevision=617f688f80f56a14695883863dc699a361852948 embeddedSHA256=d2a926ea3f70381be3ff81cdb26c7b1aa0cf041cf6837fa1ac4f80b3d162dd43 activeSource=unknown", [active, status])

expected := [line("17", "newer"), line("16", "matching"), line("17", "newer"), line("2", "older"), line("unknown", "missing")]

valid if {
    input.package == package_hash
    input.runtime == expected
}

deny contains "Library package or runtime diagnostics differ from the reviewed pins" if not valid
