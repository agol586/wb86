# Test target map

`MacWubiTests` contains core, adapter, dictionary, persistence, migration, import/export, failure,
privacy, performance, integration, and unsupported-assistive-technology boundary XCTest sources.
`MacWubiReleaseTests` alone owns `ReleaseContractTests/` for artifact and shell checks.
Xcode syncs each test subdirectory. Assign any new top-level test directory to its intended
target under the `Tests` group. Debug tests use local ad-hoc signing.

Tests must be deterministic, must not access the network, and must not print raw keys, marked text,
candidate text, committed text, application identity, document context, or external file paths.
