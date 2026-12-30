# RC7 big cycle 13: Hangar editing and remapped pause priority

Fresh three-track audit. Current-only presentation behavior, no changes to input bindings, flight control, progression, qualification, assets or release.

## UI: editable preview tier is not a pause shortcut

A valid remap of Pause/Resume to digit 7 caused the actual Hangar to close when the preview-tier SpinBox's editable text field received the same digit. Confirmed in both Normal fitting and the shared Expert fitting overlay at 100% and 175%. The current-only menu event handling now gives the active editable LineEdit priority for custom keyboard pause bindings, while retaining explicit Escape/controller B cancel and remapped pause outside the editor. It does not change binding assignment or in-flight pause behavior, does not intercept settings capture, and does not change the preview/fitting authority.

On exact local exported Godot 4.7.2 C12 predecessor, the expanded suite produced 4,658 checks and four expected genuine editor-abandonment failures. Candidate 4,670 checks passed, zero failures, including actual Unicode digit 7, actual tier value commit, unchanged entry rank and equipment, unchanged profile/settings and normal/Expert noneditor remapped pause at 100%, explicit Escape/B at 175%. Existing full UI suite retained. Exact test SHA-256 cd9ce2aa57fd5a52b3cc60ed7c56bcb6f909ae2ad83b3317c4937ad1929c4fdf; predecessor local pack 9ef8612c3f15185dfc2c4c439cc7c8c31be34d3deab2615020fa6ba7fd31e39e and candidate 08ec91f72b355255e6c335985444011513c3c441154c360ad20df5d53dc1b071, same generated historical fixture. No import/export/runtime script errors or resource leaks. Native actual UI check remains required.

## Runtime: dense session and presentation scan

The current enemy-arrival presentation iterates upcoming spawn range, breaks beyond the warning lead, and then examines only active enemies with recent visible entry, not the entire spawn history. No new justified hot-path change from the source audit. Prepared a bounded real Final Armada Expert Bullet Hell session at 175% and matched 100%/175% actual title, Campaign and Hangar samples, without artificially increasing the population. Exact engine and local C12 pack started; executor disconnected during first scale and no verified output survived. A started diagnostic is not evidence. Retain all current behavior, record no measured improvement, repeat at a stable executor if needed. No speculative culling or input shortcuts.

## CI: distinguish variable scheduling from bottlenecks

Read actual completed full Windows worker timestamps from four consecutive independent full runs. C7 1,097s, C8 1,026s, C9 1,062s, superseded C10 first full 955s (24/24 but failed separate exported menu fixture; not qualification). Last workers: C7 full-campaign start offset413s + execution676; C8 Colony443+572; C9 Colony497+556; C10 Bullet Normal414+533. C10 next core360+517; Bullet Expert453+324; Armada330+446; full-campaign1+688. Relative start offset is not individual queue time. Moving critical tail and hosted queue variation mean no single fixed worker reorder is shown to reduce total required gates. Existing measured parallelism and full independent proofs retained. C12 numeric own-run summary should help separate execution from scheduling in subsequent actual checkpoints. No new proof or performance claim.

All exact integrated gates remain required.

## Exact integrated verification

Merged [#553](https://github.com/mmilja/project-starfall/pull/553), exact head `d287e6efea93343655ddfe615818558009ac3f28`, main `11285ae9b73c7bf450758f303baef9eccaee919c`. Full [24/24](https://github.com/mmilja/project-starfall/actions/runs/52688389692) in 14m53s; exact own-attempt timing recorded. Focused, menu, source-reference and parent-layout workflows passed. [Native lifecycle](https://github.com/mmilja/project-starfall/actions/runs/52688390930) four of four, 4,728 UI checks and four authentic salvage offers without failures; 54 captures, nine changed/new reviewed. [Certified entry](https://github.com/mmilja/project-starfall/actions/runs/52688390707) verified 48 roots, 49 payloads, 48 exact raw phase rows, 32 matched transitions and nine actual boot markers. Fresh certified/fallback Final Armada launch ms: Normal 2729/5057, Expert 2042/5867, Bullet Hell 2747/8752, Expert Bullet Hell 2903/11546. No incremental launch or CI speedup attributed to this cycle.
