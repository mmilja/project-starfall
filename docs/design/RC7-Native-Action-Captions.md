# RC7 native action-caption correction

## Evidence and decision

Native Windows evidence from integrated candidate #506 (run 52560874351,
artifact 18161582054) showed an empty 32-unit Back sliver in Test Lab and
“Back to Cam…” in the 175% result fixture. The 100% result fixture also
cut off its remaining-recovery line. Geometry-only bounds checks allowed
these defects: the shared ellipsis override suppresses a button’s intrinsic
text width and an expanding sibling can consume nearly all available space.

## Implementation

Apply intrinsic caption sizing only to the cyclic RC7 fixed Lab and result
navigation actions, including dynamically added mode offers. Let the existing
flow container wrap whenever both full captions cannot fit side by side.
Both Lab buttons expand and preserve their labels, icons and callbacks.
Increase the ordinary result resource pane from 178 to at least 220 logical
units. Longer recovery lists remain independently scrollable, without moving
Retry, Back, Continue or Save controls. No campaign authority, trial isolation,
rank, gear, input, or historical route behavior changes.

## Verification

The exported UI smoke measures the actual font width, icon and padding for each
visible action at 100%, 125%, 150% and 175%, checks viewport containment and
nonoverlap, and verifies the ordinary recovery list fits at 100%. Dynamic
mode-offer controls are exercised as nonbanking label/layout fixtures, not as
fabricated completion records. Existing real navigation, focus, exact Lab
packet admission, and profile isolation checks remain intact. Native visual
confirmation must be performed on the integrated exact candidate.
