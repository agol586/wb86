# Settings validation and traceability

## Build history

[1.5.5 (17)](../specs/002-settings-experience/evidence/t119-distribution.md) passed 299 test executions (289 unique cases),
dictionary fixture checks, the monthly stress test and local signature and privacy checks.
The notarized ZIP passed Gatekeeper before and after extraction. The full Release lookup
benchmark, physical test matrix and user studies remain open.
See [Pinyin and paging regressions](../specs/002-settings-experience/evidence/t117-pinyin-paging.md)
and [earlier release evidence](../specs/002-settings-experience/evidence/).

The [post-archive fixes](../specs/002-settings-experience/evidence/t121-layout-project.md)
remove 10 duplicate executions and add one layout regression. All 290 distinct cases passed.
[Build 18](../specs/002-settings-experience/evidence/v1.5.5-prerelease.md) includes both fixes.
The public prerelease ZIP passed Gatekeeper and matched the installed bundle after extraction.

## Canonical validation

Run from the repository root. See [signing and distribution](SigningAndDistribution.md)
for the Developer ID and notarization steps.

```sh
Scripts/test.sh
Scripts/build-release.sh
app="$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
Scripts/verify-release.sh "$app"
Scripts/privacy-audit.sh "$app"
Scripts/measure-memory.sh "$app"
Scripts/run-long-stress.sh "$app" 1000000
```

The tables track evidence for [feature 002](../specs/002-settings-experience/spec.md).
PASS applies only to the listed checks. Earlier measurements describe the builds tested at the time.

## Functional requirements

| Requirement | Status | Primary automated evidence |
|---|---|---|
| FR-001 | PASS automated; ordinary physical settings flow remains in final matrix | `SettingsWindowTests`, settings integration |
| FR-002 | PASS | `InputModeTests`, `SettingsWindowTests`, `SettingsIntegrationTests` |
| FR-003 | PASS | `TextConversionTests` punctuation-before-width matrix |
| FR-004 | PASS | `InputControllerContractTests`, `SettingsIntegrationTests` session reactivation |
| FR-005 | PASS | `InputEngineTests` zero/one/many four-code matrix |
| FR-006 | PASS | `InputEngineTests`, `InputControllerContractTests` ordered fifth-code action batch |
| FR-007 | PASS | `PrivateModeTests`, `LearningStoreTests`, settings integration |
| FR-008 | PASS | `CandidateQueryTests`, `PersonalizationIntegrationTests` bounded same-key learning |
| FR-009 | PASS | `PinyinDictionaryFormatTests`, `DailyInputIntegrationTests`, privacy audit |
| FR-010 | PASS | `CandidateQueryTests` Wubi-first merge, conversion, dedupe, paging and learning |
| FR-011 | PASS | `CandidatePanelPresenterTests` hint on/off invariance |
| FR-012 | PASS automated; visual matrix deferred | Candidate row/layout ordinary-interaction tests |
| FR-013 | PASS | `InputModeTests` second/third candidate shortcut boundaries |
| FR-014 | PASS | `StandaloneShiftRecognizerTests`, adapter contract tests |
| FR-015 | PASS | `InputModeTests`, settings key-binding tests |
| FR-016 | PASS | `InputModeTests`, reserved/conflict validation tests |
| FR-017 | PASS | All five `CandidatePageKeyGroup` cases in core and UI tests |
| FR-018 | PASS automated; physical click/focus regression deferred | `InputModeTests`, `ModeInputIntegrationTests`; T027 remains manual |
| FR-019 | PASS | `KeyboardLayoutTranslatorTests`, unavailable-layout UI error test |
| FR-020 | PASS | `KeyBindingValidator` range, duplicate, reserved, legacy and layout tests |
| FR-021 | PASS | Draft/save/cancel/I/O and visible feedback tests |
| FR-022 | PASS | Appearance-immediate and semantic-safe-boundary integration test |
| FR-023 | PASS | Multi-client generation, reentrant batch and focus-churn tests |
| FR-024 | PASS | Settings v3 snapshots, restart and atomic replacement tests |
| FR-025 | PASS | Strict v1→v2→v3 golden migration, future preservation and recovery injection |
| FR-026 | PASS | Confirm/cancel/failure restore tests with cross-domain checksums |
| FR-027 | PASS | Migration, snapshot, domain and client failure-recovery suites |
| FR-028 | PASS | Diagnostics redaction, source/binary privacy audit and private permissions |
| FR-029 | PASS | Thin arm64, no package/foreign runtime, empty-entitlement release contracts |
| FR-030 | PARTIAL | Footprint and 30-day stability passed. Release lookup validation pending for 1.5.5 |
| FR-031 | PASS | Main suite covers defaults, validation, migration, recovery, sessions and input states |
| FR-032 | PASS | Documentation boundary plus `UnsupportedAssistiveTechnologyTests`; no specialized screen-reader source remains |
| FR-040 | PASS | Rime extended A–J/compatibility boundaries, default `wqvb` filtering, setting persistence and UI tests |

## Success criteria

| Criterion | Status | Evidence or remaining gate |
|---|---|---|
| SC-001 | PASS automated | Complete settings integration and input-event matrices; at most one commit per event |
| SC-002 | DEFERRED | Timed target-user usability study has not been executed |
| SC-003 | PASS automated | Exact modifiers, all paging groups, idle pass-through and boundary consumption; T027 physical regression remains |
| SC-004 | PASS | Four/fifth-code zero/one/many/stale/double-commit matrices |
| SC-005 | PASS | Pinned offline corpus, Wubi-first merge and display-text dedupe |
| SC-006 | PASS automated | Restart reconstruction, v1 upgrade, future/corrupt/interruption recovery |
| SC-007 | PASS | Concurrent sessions freeze one immutable generation through each composition |
| SC-008 | PASS | UserLexicon/Learning bytes and generations unchanged for every restore path |
| SC-009 | PASS automated | Ordinary keyboard focus, visible errors, candidate mouse/keyboard selection and screen layout pass; physical matrix remains a release gate |
| SC-010 | PARTIAL | 1.5.5 footprint 9,061,096 bytes, peak 9,290,472 bytes across 1,000,000 characters. Release lookup timing pending |
| SC-011 | PASS | Zero network capability/connections/APIs and content-free diagnostics/persistence audit |
| SC-012 | PASS automated | 280/280 main and 10/10 release tests plus deterministic resources, privacy and release contracts |
| SC-013 | PASS | README, user guide, specs and release checklist explicitly mark screen-reader-specific functionality unsupported |
| SC-019 | PASS | `wqvb` defaults to `你好`/`您好`; enabling extended characters restores `𠛈` as candidate 3 |

## Remaining checks

- T027 covers marked-text clicks, candidate selection, focus and input-source changes in real clients.
- Complete the [hardware matrix](ReleaseMatrix.md), timed usability study and 30-day replacement study.
- Use the [release checklist](ReleaseChecklist.md) for the final candidate. Keep input, client identity,
  document context, user paths and reconstructable input timelines out of validation artifacts.
