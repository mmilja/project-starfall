# C13 internal Core controls and truthful feedback

Only the C13 Classic Orbital fixture opts in. It starts with Space / left mouse
for primary and X / right mouse for secondary. A passive shield charge is a
pickup, not a held ability; the Controls panel does not display an active
shield action in this fixture. Legacy titles, trials, and settings retain their
own defaults and custom bindings. Old records and preferences are not migrated.

Explicit per-device custom bindings are preserved. If a previously saved
binding collides with a new default, the explicit choice wins on that device;
equal-priority duplicates resolve to primary, with a binding message instead of
a double discharge. The Controls panel rejects newly captured conflicts
without saving and shows the effective inputs. The temporary input actions
are limited to this fixture and removed on exit. Hold and Toggle are supported;
pause, rebind, focus-loss recovery, and Retry require a fresh press.

The HUD shows Tier/current cap, secondary charges, passive shield count and
solid/hollow pips. T1 without a shield explicitly warns that the next accepted
unshielded hit ends the sortie. A real hit, rank loss, or shield pickup has a
text fact as well as a visual; no sound or color is required to interpret it.

Results only summarize observed peak/end tier, accepted tier losses, absorbed
contacts and fatal cause. This fixture does not bank results and does not
invent a normalized grade or best score. C15 owns scoring and C16 owns frozen
outcome/save publication; wire the computed grade/status adapter only after
the real data exists. The existing separate Retry Save transaction is not
replaced. New variation in this fixture rerolls loot, not the authored waves.
