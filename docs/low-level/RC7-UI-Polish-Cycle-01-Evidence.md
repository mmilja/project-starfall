# RC7 UI polish cycle 01

## Scope and decisions

This is presentation-only work on the current cyclic RC7 candidate, following the completed 15 performance/UI/CI cycles. It does not change a gameplay binding, a fitting or record authority, equipment, encounter sources, balance, official release or media asset. Prior-cycle behavior remains unchanged on historical noncyclic builds.

### Findings and changes

- A valid flight Pause remap to Tab or a direction key could close the Campaign tab page, Settings or an actual Hangar instead of moving keyboard focus. A visible, focused control inside the active current menu now owns native focus-navigation keys, with Escape/controller B retaining explicit cancel priority.
- Once primary fire's mouse button is reassigned, left mouse can be validly assigned to Pause. Existing menus previously interpreted real clicks on Campaign/Settings tabs and the Hangar comparison button as Cancel. Actual visible GUI hit targets now own left pointer input; a release also reaches the GUI, including the native display preview. Binding capture, ordinary flight Pause, wheel scrolling and the existing Enter behavior are retained. Empty menu regions and unrelated shortcuts are not given new control behavior.
- Expert, Bullet Hell and Expert Bullet Hell replay buttons showed "Unlocked" after a validated full campaign clear; all six of those routes are already cleared under the unchanged existing replay-admission contract. Current cyclic replay labels now consistently say "Cleared". Normal retains independent Cleared/Unlocked/Locked statuses, including the first unlocked but uncleared route. Locked alternate-mode replays remain Locked. Historical noncyclic labels are preserved.

## Local verification and outstanding gate

The exact starting main was `f6e4b51918d0fc88ca516a078d75ad530ee83645`; the matching Linux Godot engine was `4.7.2.stable.official.ed1daf0bf`. The real isolated exported RC7 pack (not an editor mock) reproduced 18 new input failures across Campaign, Settings, Normal and Expert Hangars at 100% and 175% (Tab, Down and mouse-left). The predecessor reported **4,957 checks / 18 failures**. The first candidate with the input fix reported **4,977 checks / 0 failures**, including all pre-existing checks. New fixtures evaluate both actual key/mouse press and release, explicit Escape and saved profile parity.

The second candidate game pack exported successfully and extends coverage to actual unpaused sortie Tab/left-mouse Pause, distinct fresh/populated replay captions at all four scales, and native reversible display Apply/Keep/Revert with pointer remap. A first expanded replay test compared literal caption spacing, which was too strict; it was corrected to compare the status field after trimming whitespace. The corrected run reached the fresh-profile milestone with no reported failures before the cloud computer disconnected and reset its temporary storage. The final full-run count is therefore not claimed. Source and tests were reconstructed from their exact scoped edits after the reset. Final exact-head required checks, graphical Windows confirmation, alternate-mode caption captures and review are outstanding; do not merge on the basis of the earlier headless candidate alone.

No graphical display was available locally. No assertions were removed, no gate weakened. Native confirmation and full exact-source qualification remain mandatory before integration.
