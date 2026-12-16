# Remove the active shield implementation

Delete the active shield class, its button from project inputs and remap
settings, battery/percentage HUD and shield mode presentation, bolt interception
and returned projectile path. The Core shield pickup and exact swept hull
contact remain, with one automatic absorbed hit per stored charge. Interceptor
Pod remains a separate paid secondary that clears eligible bolts; it does
not reflect or recharge. The legacy save parser can still read old identifiers
and discard obsolete input binding; it never restores a manual shield action.

Current C02/C13/C17/E06/E09/E12 tests verify actual pickup/hull contact, passive
cap and grace, HUD and controls, historical reflect rejection, retained authored
pickup and current utility effects. Legacy recharge/reflect-only assertions
are retired rather than rewrite them to pretend the old functionality exists.
Archive old reflection tests, old curve fixture and trial-only scripts at the
pre-retirement revision. Current Core hazard source, geometry, rails, curve,
boss and physical pickup regression suites remain.

The next Core-only RunState card removes the remaining legacy lives/battery,
protected floor and old tier logic fields and unreachable branches. Do not
introduce an active shield substitute in current gameplay.
