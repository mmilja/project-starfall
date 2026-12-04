# Project Starfall kickoff packet

The approved design decisions, PR sequence, asset pack and movement drill are ready. Use this packet to connect the repository, open A01 and collect the first test results.

## Repository handoff

- Choose the repository owner, name and visibility when creating it. A private `project-starfall` repository is a practical starting point.
- Connect the Git workspace to that repository and confirm the base branch. A small initial README commit gives A01 a clean review base.
- Record the Godot 4 version selected for the project in A01. The current workspace has Git and a Godot installation that has already loaded the prototype assets headlessly.
- Stage the extracted assets with their planned PRs. The asset manifest lists each file and its first applicable phase. Keep import caches and packaged builds out of source commits.

## A01 pull request draft

**Title** — Bootstrap the Godot project and scaled arena

**Goal** — A clean checkout opens a native 2D Godot project and shows a fixed 720 × 960 logical field with visible center and flank markers. Uniform scaling keeps the field centered and fully visible across window shapes.

**Changes** — Add the project settings, one graybox arena scene, the three markers, the selected engine version and minimal launch instructions. Place the markers at logical positions (72, 864), (360, 864) and (648, 864), using a top-left origin.

**Merge checks**

- [ ] Launch the arena from a clean checkout with the documented Godot version.
- [ ] Resize through the four cases below. Check the drawable area, uniform scale, centering and marker alignment.
- [ ] Leave the window resized, then reopen the project and confirm the arena loads again.
- [ ] Attach the wide and tall viewport results to the PR, along with the exact engine version and the launch result.

A02 adds flight geometry and keyboard steering. A03 adds mouse steering and the device handoff. A07 packages the first Windows playtest build.

## A01 viewport checks

Use the drawable client area in pixels. The offsets are measured from its top-left corner. Allow one pixel of rounding on frame edges and marker centers.

| Window | Expected visible field | Offset | Left, center, right marker x | Marker y |
|---|---|---|---|---|
| 1280 × 720 | 540 × 720 | (370, 0) | 424, 640, 856 | 648 |
| 720 × 1120 | 720 × 960 | (0, 80) | 72, 360, 648 | 944 |
| 900 × 1200 | 900 × 1200 | (0, 0) | 90, 450, 810 | 1080 |
| 800 × 600 | 450 × 600 | (175, 0) | 220, 400, 580 | 540 |

## Phase A test record

Copy this table for each tester. Record build or commit, operating system, window size and trial order. Use the same scripted drill for every condition. Rotate the order across testers.

| Input | Flight path | Targets hit by beat | Time to first hit per target | Hazard contacts | Comfort 1–5 | Observation |
|---|---|---|---|---|---|---|
| Mouse | Flat | | | | | |
| Mouse | Shallow | | | | | |
| Mouse | Deep | | | | | |
| Keyboard | Flat | | | | | |
| Keyboard | Shallow | | | | | |
| Keyboard | Deep | | | | | |

Use repeatable checks for movement timing, reachable targets, device switching, pause and restart. Use tester notes for comfort, deliberate aim and warning readability. Record the provisional path and why it was chosen after all six conditions. Retest it on Iron Warden in Phase B.

For a defect report, capture the build, phase or PR ID, input, flight path, window size, reproduction steps, expected result and actual result. Include the relevant log, frame or recording if available.

## Project references

- [Prototype PR Plan](Project_Starfall_Prototype_PR_Plan.pdf)
- [Approved Prototype Decision Register](Project_Starfall_Prototype_Decision_Register.pdf)
- [Prototype Build and Playtest Brief](Project_Starfall_Prototype_Build_and_Playtest_Brief.pdf)
- [Orbital Defense Asset Pack](../../assets/packs/Project_Starfall_Orbital_Defense_Asset_Pack.zip)
