# RC6 U07/U08: durable fitting preference and equipment discovery

Owner approved both additions on December 22 after the original RC6 and utility extension were merged. No combat balance, loot authority, unlock, record, equipment count or release change.

## U07 — Last valid fitting across process restarts

The current integrated campaign stores a versioned, bounded, optional JSON preference beside its canonical campaign save. The preference contains only the three selected equipment IDs, two specialization paths and selected owned appearance. It does not update the actual equipped gear, presets, ownership, score, career revision, recovered parts, or campaign record. The saved preference is not authority: the existing fitting inspector revalidates ownership, current active module and path compatibility at every recall and launch. A corrupt, oversized, unsupported or inadmissible preference is ignored. A failed preference write cannot block a campaign or overwrite its save.

Selection priority stays: valid carried campaign fitting, last valid selected fitting (session cache, cold disk fallback), then explicitly equipped gear. A user can select equipped gear or a preset in the same Hangar. The sidecar is replaced only for valid changed selections, with a temporary validated write then atomic rename; read/write is limited to the exact canonical current campaign store. Lab, historical diagnostics, and temporary failed-save paths cannot read or write this preference. A valid selection not yet persisted because the write failed or the store is temporarily noncanonical can be retried on a later valid selection once the canonical path is available. Successful identical selections still do no additional I/O.

## U08 — Equipment recovery at a glance

Expand the existing shared roadmap; no additional screen. The collapsed button shows owned count. The panel retains the twenty currently selectable equipment bodies and two Rig recovery components (22 recoverable/owned entries including starters), grouped by the six original Normal sectors. One inline filter switches between all, actionable unowned, owned, or sector-locked entries. Reachable and already-owned sources show a compact exact carrier or intact boss component; field recovery requires physical collection and sector clear, boss recovery requires selecting intact salvage. Locked sectors do not reveal unavailable carrier details. Existing full source tooltips, category glyphs, high-contrast shapes and original unlock authority remain. No automatic equip, new drops or changes to acquisition.

## Acceptance and gates

- Actual cold process recall of chosen owned fit and both paths; invalid unowned/corrupt sidecar ignored, replacing a preference works without changing career data, Lab and noncanonical stores isolated.
- All four current Hangars continue to show correct admitted fitting choices; actual cold Normal Hangar selects remembered paths, explicit equipped source remains distinct. All 22 source cues, three filters plus All, reachable exact carrier and locked-source hiding, 175% High Contrast.
- Existing native Windows profile/route/record/recovery checks preserved. Focused plus mandatory full exact-head Windows checkpoint because this introduces disk persistence. After merge, add final qualification report addendum.
- Human preference and physical reference-PC performance remain playtest questions, not established by automation.
