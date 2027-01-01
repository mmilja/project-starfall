# Measurable cycle 8: private package archive identity and real packed-entry validation

**Status:** exact scoped local archive/entry candidate, Windows full qualification pending. No new hosted job, workflow, PR, release or gameplay change.

## Exact basis and actual packaged entry

Unqualified cumulative C7 parent `6a341e8b70974b12c8392befec3a07606a1e1c79`, tree `c04395aee40274bdbcb688a2b894726fc4b133e3`, game `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Run the original exact C7 private pack-only matching-editor verification command with a fresh isolated staged game and profile under matching Godot `4.7.2.stable.official.ed1daf0bf`. The observation wrapper merely retained the original actual returned log; all C7 receipt checks, original engine/process/entry assertions, real title/settings/practice/fitting/pickups/shield/fatal behavior, all 24 full Lab route entries and real Retry, all 24 boss routes, nonbanking/no progression mutation and exact ordinary-save sentinel/private settings/session files remain. This is the actual **exported matching-editor pack path** (separate from C7's source-editor proof), not a Windows EXE or graphical native test.

Actual original pack proof passed. Its entire raw entry log is byte-identical to the C7 actual source-editor log, SHA-256 `8d5e5d7db8d8106c9c9267814c060e339acccfb66a8b8b383a41491245815004`. The C7 strengthened receipt predicate was independently replayed on it; the new C8 copied-pack SHA check also accepts its exact verified bytes. Actual private PCK SHA-256 `1325f6e1826af599864b70459c79eb113837c9272877d72aa4d50b76e39d5259`, 14,897,356 bytes, actual Godot directory parser independently verifies MD5 and SHA of all 2,842 payloads. Actual local packed entry proof 193.251s; monotonic complete pack-only command 212.683s, including ordinary import 7.905s, overlaid import 3.872s, export 7.063s. [Actual packed entry receipt](../design/evidence/rc7-measurable-c08-ci/Private-Pack-Actual-Entry-Receipt.json), source raw log remains the identical committed C7 file. The temporary locally exported pack stays private and is not published.

Read-only hosted #602 native private package job 164340042426 and #601 job 164326652473 both passed actual extracted entry and native Windows candidate verification. Their raw decoded job log SHA-256 matches the independently collected complete qualification receipts. They share the same native engine executable SHA, but distinct exact source commits/runners/archives; no causal timing attribution.

| Observed native package component | #601 | #602 |
|---|---:|---:|
| Entire monotonic private package | 176.119 s | 232.049 s |
| Actual extracted native entry proof | 139.542 s | 187.141 s |
| Ordinary imported source plus overlaid import | 21.214 s | 25.519 s |
| Archive creation, extraction and hash stage | 5.164 s | 7.046 s |

[Exact native observed receipts](../design/evidence/rc7-measurable-c08-ci/PR601-602-Private-Package-Observation.json). The archive stage is a small fraction of total native work (3.04% #602); the large actual same-profile/entry source scene assertions are still necessary. No speculative reuse of imports or cached entry/scene proof, no changed worker count, graphical samples, CI scheduling, mode chain or test duration. The existing required native path still independently verifies the actual extracted executable and profiles, including all C7 strengthened receipt assertions.

## Targeted archive validation and redundant preparation

The exact previous private package wrapper created a flat ZIP, ran `ZipFile.testzip()` (which reads every member to EOF and checks CRC), then `extractall()` (which reads every regular member to EOF and checks CRC again), and independently reread extracted PCK/EXE SHA. It never independently bound extracted Build.json, Credits, Readme or engine notice file content to the staged originals; missing, additional, duplicate or CRC-valid altered noncomponent archive members could pass the old two-hash predicate. This is an observed receipt-validation gap, not evidence that any historical native archive was corrupted.

Change only this private packaging wrapper: record exact staged inventory of all regular, non-symlink flat files with required seven standard members. Any legitimate additional staged engine file is retained, independently hashed, and included in the exact expected archive inventory; extra archive members not in that stage fail. Verify the staged Build.json matches the original proof. Preserve original pre-archive PCK/EXE hashes. Require a fresh empty extraction folder, exact unique expected member names/sizes and ZIP CRC verification by reading every source member through EOF in one extraction pass. Independently reread SHA-256 and size of each actual written file, including the original PCK/EXE and all manifest/notice/additional staged files. This eliminates the redundant decompression but not the CRC or disk-readback check. Stream SHA-256 rather than reading a whole large binary into Python memory. A copied matching-editor-only PCK is now checked against its original pre-copy SHA before actual entry. Never change original archive creation, compression format, source/overlay imports, native or matching entry execution, actual source receipts, existing profile sentinel checks, ZIP sidecar digest, file inventory supplied by a legitimate engine or native release permission.

## Measured actual archive replay

Use the actual independently verified current private PCK and matching Linux editor binary bytes as input to a **test-only archive**, explicitly not a Windows EXE, package, native release or playable deliverable. The Linux engine bytes occupy the archive's executable component slot solely for exact large-file IO workload; the temporary manifest declares `test_only=true`, `native_windows_exe=false`. All five other files are test-only markers, not supplied engine notices or a publication. The 91,767,324-byte compressed fixture is only a local test artifact, not a native size estimate. The previous exact extraction block and original digest function are mechanically extracted from the committed C7 wrapper; the candidate executes its actual new extraction function. Counterbalance three ABBA groups of actual same archive extraction, with all seven files' byte size/SHA verified after every arm. Archive and staged input bytes remain invariant. No fixture is retained after the run.

| Actual same local archive extraction, 3 calls per arm | Previous | Candidate | Reduction |
|---|---:|---:|---:|
| First order | 4.844380 s | 2.828123 s | 41.62% |
| Reverse order | 4.490618 s | 2.203664 s | 50.93% |

All 12 actual extract/readback calls reproduce the exact same seven file bytes. Absolute measured preparation saving ~0.67–0.76 seconds per call on this local fixture; no whole-CI or actual native Windows speed claim. Candidate adoption is justified mainly by stronger archive verification, with redundant work removed.

Six actual CRC-valid archives that the extracted old predicate accepted are now rejected: missing notice, duplicate notice, unexpected member, changed Build.json, changed same-size notice, changed notice size. The control archives still carry the actual unchanged verified PCK and Linux editor bytes. Three separate actual CRC-corruption controls on notice, PCK and executable payload reject under both old and new; the new pass therefore does not weaken ZIP's CRC check. The copied-pack hash also rejects a one-byte mutation of the actual independently verified PCK. [Exact numeric ABBA/controls receipt](../design/evidence/rc7-measurable-c08-ci/Private-Archive-ABBA-Receipt.json). It records input identities, actual archive hash/size, all staged member hashes, preceding/candidate wrapper SHAs, all measured arms, expected equal outputs and control outcomes. Native Windows archive and executable validation remains mandatory.

## Replay and tests

Actual original pack proof can be rerun in a new private environment with the exact source:
```sh
STARFALL_PACKAGE_TIMINGS=1 python tools/package_private_rc.py --godot <matching editor> --output-dir <new private directory> --pack-only --verify --verify-phase pack
```

Actual archive component replay using exact verified C7 pack and receipt:
```sh
python tools/rc7_measured_c08_private_archive_replay.py --pack <verified C7 ProjectStarfall.pck> --godot <matching Linux editor> --reference-head 6a341e8b70974b12c8392befec3a07606a1e1c79 --output <new private directory>
```
The exact reference commit must be in Git and its actual pack-only timing receipt must accompany the pack. The replay validates commit/tree/game, matching engine and original actual extracted-entry receipt; it does not fetch or publish any archive.

Five new archive unit cases passed, including expected actual staged inventory with a legitimate additional regular engine file, missing/duplicate/unexpected/path member, altered component/manifest/notice, wrong staged Build.json/nonempty extraction, copied pack hash. Existing five C7 private receipt cases, two optional Bullet package-source experiment cases, and staged-import retry tests remain unchanged and pass. The original C7 actual pack proof completed and the new pure copied hash and receipt checks replay on its output. Full 12-arm matched actual archive extraction and 10 negative controls pass. Selector self-test preserves 9,538 existing comparisons, 9 exact/5 negative certificate risk paths and all existing Results, seed and Python exit guards. No new hosted job/PR/release.
