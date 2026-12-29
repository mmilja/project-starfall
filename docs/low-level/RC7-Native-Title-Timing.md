# RC7 native title timing

## Reason

The existing native lifecycle benchmark opens the exported pack with the matching graphical Godot editor. That is a valuable same-run comparison, but includes editor executable overhead and is not the shipped standalone game's actual boot time. The startup optimization cut that measured Windows title median from 5.28s to 3.67s on its first exact run. Before further changes, distinguish game executable startup from graphical initialization overhead.

## Measurement contract

The existing certified native package workflow already builds the exact standalone EXE and PCK. After verifying their source identity and hashes, measure that executable directly in a temporary directory, using the existing generated historic profile fixture for populated tests. Take three fresh and three populated graphical startup samples and three fresh headless diagnostic samples. Each invocation uses isolated data/cache/config folders, Dummy audio (consistent with CI without a physical WASAPI endpoint), and exits normally after drawing frames. There is no custom timeout.

Report process-start to observed `R01 PRIVATE CORE READY` log marker as an **upper bound**, not first-pixel timing. Record if the marker was observed while the process was still running. If any sample only exposes its log at exit, do not summarize those samples as a live title median. Preserve original package proof, all certified/fallback comparisons, all existing tests, and unchanged generated profile hash. Only timing JSON and logs are uploaded; no executable or pack is shared. The headless result is diagnostic, not graphical start-up qualification.

## Interpretation

Compare live graphical and headless receipts from the same exact executable and runner. A large difference warrants investigation of rendering initialization, rather than weakening persisted progression validation. Only actual graphical standalone evidence should be compared to the owner's under-one-second goal. An observed log marker is not a guarantee of reference-PC performance or physical display readiness.

### Optional graphics floor comparison

The first exact standalone diagnostic observed 5.83s graphical and 2.31s headless on a Microsoft Basic Render Driver runner; Godot logged automatic fallback from native OpenGL to ANGLE. This is not a GPU-equipped player machine or a controlled before/after comparison. Add an opt-in comparison (`rc7-render-timing` or the explicit workflow-dispatch input): export a synthetic minimal UI pack using precisely the source display and rendering settings. Place it next to a checksum-identical native EXE in a temporary directory, never overwrite the real package. Compare three alternating fresh launches of the actual game and a standard Control/Button-only scene, both graphical and headless. If all default graphical samples used ANGLE fallback, also compare explicit ANGLE via the supported `--rendering-driver opengl3_angle` flag. Record actual renderer log line and observed renderer/title markers. Reject a timing comparison if its renderer lines differ or readiness is observed only at exit. Keep the existing default native gate and production graphics settings unchanged. The synthetic timing is an engine/UI reference, not a Starfall startup result. Only the evidence logs and JSON are uploaded. No additional full-gate time is spent on the experiment unless explicitly selected.
