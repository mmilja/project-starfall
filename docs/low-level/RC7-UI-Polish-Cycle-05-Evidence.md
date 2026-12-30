# RC7 UI polish cycle 05 — reveal recovery details

## Confirmed predecessor behavior

The exact C03 Windows graphical artifact 18242999867, SHA-256 0d33185a3d7e1ce04c10d4a1dfaed0c96f04d9b8ae183b098457ae136ae84740, contains 5,691/0 native UI checks, four authentic salvage offers and the original practice proofs. In `result-remaining-recovery-100.png` the real disclosure is expanded, yet not a single recovered-gear identity is in the viewport: the only visible change is the Hide recoveries caption at the bottom of the scroll. At 175% the previous controller scroll shows the two actual rows. Source confirms expansion changes visibility but never reveals the new content.

Hangar's lazy Equipment recovery roadmap has the same append-after-opener behavior: it creates a real filter and inventory list but does not reveal the first visible gear row. Its current native predecessor test opens, validates and filters the rows without checking their on-screen visibility. The solution is shared, current cyclic only, and keeps actual metadata and authority untouched.

## Changes and exact verification

- The result disclosure action clearly says Show/Hide, count and remaining recovery (singular/plural). On opening, wait two layout frames and scroll only enough to reveal the first real row. No focus transfer to an invisible item. Action focus and pinned Retry/Back remain intact; collapsing or leaving during deferred work cancels visibility-dependent reveal. No bank, reward or profile writes.
- Hangar's existing lazy roadmap similarly reveals its first visible genuine gear row (or the existing empty feedback if the selected filter has no rows). It retains filtering, gear identity/icons, ownership state, and fixed Launch/Back. Shared helper never changes focus, never scrolls an invisible row, and handles invalidated scenes.
- Extend actual exported UI tests at all four result scales: actual keyboard/controller/pointer opening must show first real row and opener fully in the scroll, keep focus, count and existing profile/fixed-action invariants. Test normal roadmap at 100% using original real open and at 175% via actual pointer click; verify first gear/filter, pinned actions, profile, collapse. Native captures document both.

Existing resource/recovery, keyboard/controller scroll, authentic salvage, and profile assertions remain. No combat, reward, media or gameplay authority changes. Parent exact C04 candidate c7b64174a8e21dce0786fa62a767432f143cb739 is the source baseline; local environment read-only, exact combined focus/native gates still required. Other C03 changed captures reviewed (20 changed, six new) and no unrelated hierarchy or visual defect was confirmed; do not redesign them speculatively.
