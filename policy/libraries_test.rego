package main

import rego.v1

test_provider_order if {
    valid with input as {"package": package_hash, "runtime": expected}
}

test_reject_drift if {
    every bad in [
        {"package": "different", "runtime": expected},
        {"package": package_hash},
        {"package": package_hash, "runtime": [replace(expected[0], "active=12 ", ""), expected[1], expected[2], expected[3], expected[4]]},
        {"package": package_hash, "runtime": [expected[1], expected[1], expected[2], expected[3], expected[4]]},
    ] {
        count(deny) == 1 with input as bad
    }
}
