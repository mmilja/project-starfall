# RC7 menu UI pass

Status: first focused implementation, 1,200 exported headless UI assertions and all four existing Q15 Hangar cases passed; full Windows qualification and human visual review pending. Owner reported sluggish menus/transitions and poor UI quality on RC7 L42. Maintain the existing generated Ceramic Patrol visual identity and all gameplay, progression, settings, save and release restrictions.

## Design decisions

- One primary action for the current page; primary and Back actions use the same console visual language. Avoid long, repeated blocks which represent different modes at once. Keep useful labels and lock states alongside icon cues, not color alone.
- Campaign opens into four mode tabs. The selected tab contains its start action and six numbered replay rows. Locked starts/replays remain visible but disabled with clear requirements. Preserve Normal's actual ordered sector unlocks, Expert and both Bullet Hell mode prerequisites, and every existing launch/return callback. Tab switching does not recreate scenes or recompute profile authority. Each replay row uses a small existing original Ceramic Patrol portrait representing its sector, with the text lock state retained. Returning from a mode briefing restores the corresponding tab and focus.
- The shared fitting views use the same ship and equipment presentation across Normal, Expert and both Bullet Hell modes. Move the admitted launch button and status directly below the title, before the scrollable form. No shortcut around selected-fit validation or ownership. Equipment pickers use the existing distinct gear atlas glyphs. Launch immediately acknowledges preparation for two process frames before synchronous work, preventing repeated confirms and revalidating the exact originally selected fit. The existing Q15 test verifies this feedback and duplicate-activation guard. The optional recovery roadmap is populated only on first open, with the existing 22 rows and filters. Avoid restyling outgoing screens on navigation and redundant page clears.
- Settings keeps its four existing pages and behavior; tab/reset actions use coherent buttons. No settings persistence or display-confirmation changes are included.
- Keep title version metadata and remove player-facing engineering wording. Preserve the existing exported identity exactly.

## Further work

A complete pass should include graphical capture/test of all menus at 100–175% UI scale and native Windows interaction timing. Next improve the information architecture of the Hangar with concise equipment cards, a clear ship/gear preview, meaningful A/B path choices and comparison, plus an action footer if the layout needs it. Make result and pause screens visually coherent without hiding required recovery/banking information. Review HUD in a separate playtest if needed, not as part of this menu-focused performance fix. Do not remove settings, guidance or access checks simply to shrink text.

## Verification

`tools/rc7_campaign_tabs_smoke.gd` uses the real exported RC7 pack and the generated historical fixture. It uses focused `ui_accept` input press/release rather than emitting Button signals directly. Cases include fresh and fully populated profiles, every tab at 100%, 125%, 150% and 175%, horizontal control bounds, one visible start, locked and unlocked replay rows, actual Expert/Bullet/Expert Bullet Hangars, return focus and Normal Hangar launch prominence. The exact existing Q15 shared Hangar test exercises all four fitting views, recovery, loadouts and actual preview contracts. Use the procedure and isolation in `evidence/RC7-Menu-Responsiveness-1.md` (once merged) with the new smoke script name. The opt-in `rc7-menu-ui-check` workflow exports locally, validates the historical fixture digest, executes the actual UI smoke and never uploads the candidate pack. No native Windows visual or human responsiveness claim based on headless checks alone.

## Native capture correction

The full Windows proof revealed Settings tabs collapsing to blank, icon-width rectangles despite horizontal containment. Campaign tabs used the same sizing pattern. Both now preserve the text width plus style padding and existing icon allowance in the flow container; captions are never trimmed. The exported check explicitly measures full caption widths at every UI scale. Verify the corrected native capture before merge.
