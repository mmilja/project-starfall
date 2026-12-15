# Core default migration adapter

Introduce the dedicated production Core settings and campaign save paths and one-time copy of a validated legacy v1/v2/v3 profile. The old primary and backup are read-only: a missing old profile is a fresh start, a corrupted old profile with no valid backup fails closed, and an existing new primary/backup is never remigrated. Copy owned equipment, legacy records, styles, presets and historical trials as schema-compatible data, not Core progress/mode certificates. Settings preserve meaningful bindings and display/audio/accessibility, discard active shield and Wide preference, and remove legacy middle-mouse secondary default so the new right-click default applies. Settings and campaign files are separate. This card introduces the adapter only; the subsequent atomic default-entry switch invokes it.

Run the isolated actual migration harness, with a synthetic marker prepared under the runner's temporary Godot user-data directory, never an installed save:
`godot --headless --path game --script <absolute tools/r40a_core_migration_smoke.gd>`

The harness exercises v1/v2/v3, valid backup with corrupt primary, cold new-store reopen, corrupt new store no remigration, corrupt old store no silent reset, old bytes unchanged, retained settings and owned gear, and absence of forged Core records.
