# RC7 pause and result presentation

## Goal and decisions

Make player decisions at the end of sorties and during a pause immediate and consistent with the console, without changing any attempt, reward, save or resume behavior.

- Show the existing Continue / Retry save primary action and Retry sortie / Back actions before the resource and recovery report, on initial and repeated render. Keep all resource facts, actual bank status, recovered equipment icons and remaining-recovery detail unchanged.
- Preserve the original bank and ownership authority; pending is not unlocked. Use high-contrast ink for all summary text when selected.
- Use the existing Ceramic action roles and glyphs on pause settings, restart practice and return actions, with Resume still the primary focused action. Returning from Settings restores focus to Settings. No different pause, retry or return callback is introduced.

## Verification

The existing Q15 actual shared Hangar and result probe passed all four presentations and the added checks for result action order, repeated render, high-contrast detail, pause focus, Settings return focus, and resume. Preserve existing C13 and R43 verification in full Windows CI. Native screen captures should be reviewed as part of the full UI cycle; no new gameplay or art assets.
