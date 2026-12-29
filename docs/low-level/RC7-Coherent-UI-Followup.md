# RC7 shared UI hierarchy and controller follow-up

## Scope and decisions

This pass revisits the actual current-mode title, campaign browser, hangar,
settings, Test Lab, and compact flight HUD after native screenshots exposed
remaining hierarchy and accessibility problems. Preserve the existing
Ceramic Patrol art, current fitting/weapon/path selection and all campaign
unlock, progression, and Lab isolation rules. Classic playfield, encounter
geometry, progression, balance, and assets are unchanged.

- The title retains a subtle build identity below the main actions.
  Campaign Back moves directly after the mode tabs and restores exact focus.
- Make the fitted ship schematic shorter, with the actual fitting source
  before the artwork-only tier preview. Equipment selectors precede their
  understandable role summaries. All existing decisions and path details
  remain present; the fixed Launch and Back header stays visible.
- Name accessible equipment, specialization, preview and settings controls
  with their actual roles and values. The reset action names its page.
- Current-mode status strip uses larger, legible numerals and recognizable
  rank, charge, and shield symbols; no additional combat interaction.
- Controller A/B are UI accept/cancel defaults only. Navigation, settings
  binding capture, display preview, Test Lab and paused menu handle B.
  No controller combat mapping, saved binding override, or unpaused-flight
  pause/fire/spend behavior is introduced.

## Verification and evidence

Recovered the six exact reviewed UI source blobs after the temporary
workspace reset; reconstructed additional tests on the existing current
campaign smoke and settings probe. The user explicitly approved publication
and execution of the updated existing in-game campaign smoke including
Expert. No stage implementation or profile records are modified.

Exact Godot 4.7.2, isolated exported current RC7 pack, generated fixture:

- Actual fresh and populated campaign tabs, all four modes, 100/125/150/175%
  scales, fitting and role hierarchy, fixed actions, controller navigation,
  actual HUD and pause, result layout and nonbanking Lab: 3,423 checks, zero failures.
- Existing console identity checks: 273 checks, zero failures.
- Actual settings drag, persistence, release, cancellation, accessibility
  value labels and page-specific reset: zero failures.
- Source/pack remains local. The native lifecycle workflow retains all
  existing screenshot obligations and adds 18 current title, settings,
  four-mode hangar, flight HUD and pause screenshots. Actual graphical
  display preview/cancel and the new capture review remain required on
  Windows; local tests are headless and do not claim controller hardware
  qualification or graphical readability sign-off.

No tests were removed. The prior broad UI attempt was not published.

### Native display fixture correction

The first Windows lifecycle run passed three mode jobs but the Normal UI job
reported 59 failures, beginning with display restoration. The initial test
forced a portrait window that need not fit the runner work area. Restoration
can legitimately choose a safe window in that case, changing the stretch
transform. The corrected test starts the native preview from a verified
work-area-contained configuration, proposes a different frame cap through the
actual selector, uses controller B to revert, checks effective and saved
settings, then restores the portrait layout fixture. Pointer clicks convert
canvas to window coordinates; native asynchronous waits use elapsed time.
The corrected isolated Godot 4.7.2 headless run again passed 3,423 checks.
Native display restoration, pointer input and screenshots remain unverified
until the subsequent exact-head Windows run succeeds.
