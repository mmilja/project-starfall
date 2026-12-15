# AH06–07 — actual alternate role, held-out mode comparison
Dedicated reproducible diagnostics, no source boss, weapon or balance
change. Existing exact default X11 guide and all required gates retained.

## AH06 — broad role, Expert Hive
`godot --headless --path game --fixed-fps 60 --script ../tools/hardening_hive_broad_role.gd`
20 actual same-gear/role stage comparisons: both mirrored shapes and
both inputs, original center, 50px flank, 50px prefire, 30px flank and
30px prefire. Actual earned Plasma Spreader and fitted utility.
- Center keyboard suffers 12 contacts, finishes rank4. Center mouse
  one contact/rank15. All four original rows take 12 boss openings.
- The 50px flank yields one earlier wave-4 contact, finishes rank15
  and has no boss contact on both inputs/mirrors. Comparable duration
  ~81–82s, 12 openings. Prefire at that offset does not improve time.
- The closer 30px strategy is a rejected alternative: keyboard needs
  34 openings (~186s) and closer prefire reaches the bounded 750s
  timeout (152 openings, no accepted terminal or record), both mirrors.
  Mouse closer prefire takes 17 openings (~106s) rather than 12.
  These explicit rejected outcomes are not failed assertions and
  cannot establish a valid result/authority. 18 actual clears and two
  bounded timeouts. Do not change boss HP or projectile geometry.
A safer broad-role route exists but actual usefulness vs Pulse remains
a human playtest hold. [Actual rows](Hive-broad-roles.json).
Historical default X11 17-row exact regression passed and matched the
pinned source evidence on the same optional guide branch.

## AH07 — actual held-out independent modes
`godot --headless --path game --fixed-fps 60 --script ../tools/hardening_cross_mode_heldout.gd`
Three new raw roots 8192,8193,8205 × both inputs × two owned roles
(Pulse and Warden with fitted utility), 12 complete sets. All use
an actual hardened v2 six-stage Normal witness and actual Expert
predecessors, not test-injected unlocks. Normal 93q, Expert 180q,
independent Bullet comparison 93/196q. Actual mode seed namespaces
are distinct even for identical raw roots; all complete; 12 exact
matched preboss durations, 7 strict and 5 role-contact holds. Each
Normal, Expert or Bullet flight ≤1 contact, matched Bullet contacts.
No record is banked from an Expert/Bullet diagnostic comparator.
[Actual compact rows](Held-out-cross-mode.json).
