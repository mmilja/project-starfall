# AH08 — malformed private pressure manifests fail closed
13 actual canonical manifest libraries accepted. All 264 read-only mutations
rejected: missing/null fields, wrong nested-base type, non-dictionary or
empty receipts, receipt debit change and altered actual source spawn.
Counts by library: 16,20,18,18,18,18,20,23,23,23,23,23,21.
The pre-fix source emitted 51 actual SCRIPT ERROR diagnostics despite
reporting rejection. After narrow field/base/receipt guards, the exact
same matrix emits zero. Required Windows regression explicitly rejects
runtime errors even if Godot exits zero. No new gameplay, timing,
budget, reward, save or public switch; valid source checks unchanged.
