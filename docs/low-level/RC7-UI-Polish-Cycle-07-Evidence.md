# RC7 UI polish — cycle 07 evidence

Status: candidate prepared, native verification pending. This is a settings UI change, not a balance, gameplay or warning-mix redesign.

## Observed issue

The actual C06 Windows Audio settings panels at 100% and 175% expose separate Effects and Warning Signals sliders. The linked hint reads “Follows Effects until adjusted”; adjusting Warning makes it independent. The only existing reset action removes all three Audio overrides, so returning warnings to follow Effects unnecessarily resets other audio choices. This is a source-confirmed missing action, not a subjective audio judgment.

C06 exact final candidate `6a12691b1fb329bfa76760dff44856cc3c3489ab`: [native Windows lifecycle run](https://github.com/mmilja/project-starfall/actions/runs/52792829213), Normal artifact 18258809166, verified ZIP SHA-256 `28fbb2044928ff592906309588452c9f92a96fa61f82bc7692111442880d2d47`. The real native UI log reported 6,053 checks / 0 failures and four genuine salvage offers / 0 failures. All 78 captures were retained; against the initial C06 artifact 61 were pixel-identical and the remaining differences were inspected as title build text, tiny rendering/scroll differences, or one transient salvage HUD effect. All four C06-specific Display/Decorative Effects images were identical. [Exported menu run](https://github.com/mmilja/project-starfall/actions/runs/52792829510) reported 5,885 campaign UI checks / 0 failures, with all other steps successful.

## Decision and restrictions

- Add a dedicated, current Ceramic Audio-only action adjacent to the existing Warning audition controls. **Follow Effects** when an independent Warning Signals override exists; **Following Effects** when already linked. The stable action retains keyboard/controller focus, has accessible purpose and reserves the full longer caption.
- Use the existing saved settings transaction, not a new schema: absence of the `Warning Signals` key already means inherit Effects (`game/ui/preference_rules.gd`). Re-link removes only that key from a deep-copied settings dictionary, then calls `Access.save`. Successful save uses existing application of mixer settings and refreshes the Warning readout/hint; linked activation is an idempotent no-op. Failed save reports the existing pinned error and leaves current state unchanged.
- Do not change any gain defaults, audio stream, autoplay rules, gameplay, warning timing/geometry, input mappings, campaign or legacy UI behavior. Audio reset remains available and unchanged.

## Implementation and verification contract

Exact prepared Git blobs:
- `game/ui/navigation.gd`: `d5060e81df36b539d0d7e2d779aacd3d4188346a`
- `tools/rc7_campaign_tabs_smoke.gd`: `c6cfd2be563e143523eaa130522dda2b53b6e8a3`

Independent source comparison against the exact final C06 revision found 32 added lines in each file and confirmed that every baseline line remains present in order, including all previous test assertions.

The existing actual menu entry and Audio audition fixture at 100% and 175% now additionally tests:

1. Independent Warning override at 65% with Effects muted exposes an accessible, fully visible re-link action; capture actual independent state.
2. Actual pointer activation with the save path temporarily pointed at an isolated nonexistent directory must leave profile, saved bytes, mixer buses, caption and 65% value unchanged; focus stays on the action and pinned error feedback is shown.
3. Actual keyboard activation at 100% and controller activation at 175% remove only the override, change committed bytes, immediately restore the inherited mute/0% readout, keep focus, clear error, and cause no autoplay or campaign mutation. Capture actual linked state.
4. Repeated activation while linked leaves profile bytes and play count unchanged. A subsequent Effects change to 40% updates Warning to 40% without creating a separate key.
5. Leaving and reopening actual Audio retains the linked caption and 40% inherited value with a fresh silent audition owner. Existing exact fixture restoration and campaign-profile parity remain.

Expected new native captures: `settings-warning-relink-independent-{100,175}.png` and `settings-warning-relink-linked-{100,175}.png`.

## Limits and acceptance

Source/test blobs are accessible and narrow as verified above; local environment was read-only, so the new test has not yet been executed. Require exact integrated exported menu, native graphical captures at tested scales, rollback and focus evidence, profile/mixer parity, and unchanged mandatory integration gates before reporting this cycle as complete. No new subjective listening result or game balance conclusion is asserted.
