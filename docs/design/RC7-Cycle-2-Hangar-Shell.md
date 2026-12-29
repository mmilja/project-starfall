# Cycle 2: consistent Hangar screen

## Reason and scope

Cycle-one Windows captures showed a clean Normal Hangar but a fixed legacy
Expert/Bullet Hell panel floating over the Campaign tabs, with controls still
visible around its borders. The narrow fitting column also forced three
cards into one long scroll beside an otherwise empty preview column.

The current integrated four-mode Hangars use a consistent Ceramic screen:

- The sector heading, validity/mode status, Launch sortie and Back remain
  visible outside an independent, vertically scrolling fitting body.
- Alternate-mode briefings cover the complete viewport with an opaque
  Ceramic surface. Existing scene-local input handlers and focusable controls
  are temporarily suspended; Back or Escape restores their exact state and
  the originating campaign action. The existing next-stage return path is
  preserved. Popup cancel remains local to the popup.
- The actual fitted ship shares a compact top row with the explicitly
  labeled preview tier and fitting source. Primary/secondary/utility cards
  use full available width underneath. Existing module selection, ownership,
  comparison, Stock/A/B branch controls, disabled tooltips, and the recovery
  roadmap remain intact. None of the preview controls grant or change a
  weapon tier, utility rank, unlock, reward or profile rule.
- Older nonintegrated presentations retain the original layout and
  ownership/launch paths.

## Verification

The exported menu probe checks all four actual current modes with fresh and
historical profiles at 100%, 125%, 150% and 175% scale. It checks full
viewport coverage, suppressed/restored underlying focus and input, fixed
header geometry before and after body scroll, full-width equipment cards,
actual keyboard branch selection, Back and Escape return. It still checks
locked/unlocked modes and equipment, roadmap construction and unchanged
career records. Existing Q15 tests retain owned-only gear, direct A/B,
comparison values, compatibility and admission authority. Native graphical
capture of all four modes remains part of the integrated cycle checkpoint;
headless geometry alone is not a visual sign-off.

Local exact Godot 4.7.2 verification (isolated generated profile, not a
published build): exported menu probe 2,594 checks, zero failures,
including real pointer Back, keyboard Back and Escape, Normal Settings
return with unchanged draft and exact focus, and full-width cards at all four
scales. Editor Q15 shared Hangar presentations: 4, zero failures, including
no-opener result-action focus restoration and unchanged admission semantics.
Native graphical review and full Windows qualification are still required.
