# RC7 Test Lab explicit load action

Native Windows screenshot `test-lab-loaded-encounter.png` from run 52564512123
(artifact 18164350593) shows an unlabeled Load button beside the seed field.
The shared ellipsis override suppresses its true minimum width; the expanding
seed field receives almost all available space. This is the same defect
previously resolved for the pinned Back and result controls.

Reserve the measured caption, icon and padding width for both idle and
preparation labels before layout. The existing horizontal flow may wrap if
necessary. This also keeps the Launch test / Preparing test caption stable.
No load/cancel generation, admission, save, isolation, or source proof changes.

The current Campaign and Settings tab flows already reserve full captions;
other inspected horizontal rows contain controls with their own intrinsic or
fixed minimum sizes. No global trim-policy change is needed.

The exported UI smoke exercises explicit load and stale cancellation at all
four scales, caption and nonoverlap geometry, fixed preparation width, exact
packet cache reuse, and actual selected packet launch/return at 100%. Optional
native screenshots show the idle and loaded packet selector at 100% and 175%.
