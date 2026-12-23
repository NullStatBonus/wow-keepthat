package main

import rego.v1

reviewed := {"package": package_hash, "runtime": expected, "violations": []}

test_provider_order if {
    valid with input as reviewed
}

test_require_all_observations if {
    every field in ["package", "runtime", "violations"] {
        every bad in [
            object.remove(reviewed, [field]),
            object.union(reviewed, {field: null}),
            object.union(reviewed, {field: false}),
        ] {
            count(deny) == 1 with input as bad
        }
    }
}

test_reject_drift if {
    every diff in [
        {"package": "different"},
        {"violations": ["UI/Overlay.lua:10"]},
        {"runtime": [replace(expected[0], "active=20 ", ""), expected[1], expected[2], expected[3], expected[4]]},
        {"runtime": [expected[1], expected[1], expected[2], expected[3], expected[4]]},
    ] {
        count(deny) == 1 with input as object.union(reviewed, diff)
    }
}
