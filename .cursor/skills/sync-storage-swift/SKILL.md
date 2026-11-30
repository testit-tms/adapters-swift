---
name: sync-storage-swift
description: >-
  Sync-storage rules for adapters-swift (Sources/SyncStorage).
  Use when changing sync-storage start/stop, ports, wait-completion,
  process teardown, CI pipelines, or porting Java/JS sync-storage fixes to Swift.
---

# Sync-storage in adapters-swift

## Hard rules

- Do **not** finalize test-result status via `PUT /api/v2/testResults/{id}`. Finals = Work X / send-test-result.
- Prefer port bump (`preferred .. +SYNC_STORAGE_PORT_MAX_BUMP`) over fail-fast / silent “no sync-storage” when the preferred port has another `testRunId` or start/register loses a race.
- After `/register`: **keep-alive** every ~25s; stop on `completed` / teardown. Quiet generic keep-alive 404 (only WARN on `Worker not found`).
- Pin sync-storage **floor** to **0.4.x** with `/keep_alive` + `/health.testRunId` (this branch: `v0.4.3-tms-6.0`).
- At download time resolve **latest patch** on the same `major.minor` + channel (`v0.4.3-tms-6.0` → `v0.4.4-tms-6.0` when published).
- Docs: `docs/sync-storage-adapter-compat.md`, `docs/sync-storage-0.4-cross-adapter-guide.md`, port-bump + verification checklist.

## Process exit / kill

- **Do not** kill SS from arbitrary process-exit hooks before Work X.
- `setWorkerStatus("completed")` → stop keep-alive only (no wait-completion mid-run).
- Suite teardown (`TestItWriter.onAfterAll`) → `completeProcessing()` → `/wait-completion` then destroy **owned** child.
- External/CI-started SS: never terminate from the adapter.

## Touchpoints

- `Sources/SyncStorage/SyncStorageRunner.swift`
- `Sources/SyncStorage/SyncStorageReleaseResolver.swift` / `SyncStorageVersion.swift` / `SyncStoragePortPolicy.swift`
- `Sources/Integration/TestItWriter.swift` (`onAfterAll`)
- Docs under `docs/sync-storage-*.md`
