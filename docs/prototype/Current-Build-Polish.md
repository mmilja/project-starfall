# Current Build Polish: Windows acceptance

Scope: make save recovery status visible, keep keyboard focus on return from Settings, and identify the active route on the sortie HUD. Preserve existing save protections and Retry behavior. This is a checklist for the polish PR, not a report that the fixes have passed.

## Baseline

- Source baseline: [`63673efbdb457546df50cce8de80a1835fa8bd02`](https://github.com/mmilja/project-starfall/commit/63673efbdb457546df50cce8de80a1835fa8bd02). Godot 4.7.2 checks on Linux used disposable profiles, not a physical Windows playtest.
- A readable backup recovered a damaged primary. Two unreadable save files left both originals byte-for-byte unchanged and prevented banking, but the fallback warning appeared only in the console. Failed victory writes in both shipped remixes could be retried and survived a cold reopen.
- From Settings, both Back and Esc returned focus to Combat run on Title or Resume in Pause. Pause stayed active. Holding Space or Enter through defeat did not trigger Retry on repeat or release; a fresh press did.
- The [I05 Windows remix captures](https://github.com/mmilja/project-starfall/actions/runs/48165674526/artifacts/16219062935) show the generic Combat run title and Movement drill shortcut in live remixes. The inspected attack lanes remained visible in standard and reduced effects.

## Candidate setup

Run the exact PR-head Windows package from a fresh extracted folder. Record the full source SHA, Windows run and artifact, window size, effects settings and input. Use a disposable profile for every save failure case. Never corrupt or replace a player's real save.

| Area | Case | Pass condition |
| --- | --- | --- |
| Save recovery | Healthy primary; then damaged primary with a readable backup. | Load the appropriate progress. Do not show the starter-fallback notice when a valid backup restores progress. |
| Save recovery | Both copies unreadable; launch through Title. | Clearly state that the save could not be loaded and starter gear is active. The notice works with keyboard navigation. Original files stay byte-identical after launch and a blocked bank. Do not offer a silent reset. |
| Victory save | Force a transient write failure on a disposable profile, then restore write access and choose Retry Save. | Results remain Pending until publication. Retry banks the originally captured score and reward once, then a cold reopen confirms them. |
| Settings | Open Settings from Title and from live Pause. Return using the Back button and Esc, and exercise mouse Back and keyboard traversal. | Focus lands on the Settings opener. Opening and leaving Settings from Pause never resumes combat. |
| Retry | Hold Space or Enter through defeat. Allow repeat and release, then press again. | No automatic retry or leaked shot. A fresh confirmation restarts the same route and loadout. Treat as regression coverage, not a known defect. |
| Sortie HUD | Launch an original and a remix through Briefing. Compare the active HUD, defeat/Retry and victory. | Show the actual route, including Remix where applicable. Keep shield, pending recovery and attack warnings readable in standard and reduced effects. The drill stays available from Title and out of live campaign/remix controls. |

Link the exact-head Windows run, focused test output and representative before/after captures in the PR. Keep unverified physical-device or human observations separate. See the [contributor guide](../../CONTRIBUTING.md) and [candidate index](../Windows-Candidates.md).
