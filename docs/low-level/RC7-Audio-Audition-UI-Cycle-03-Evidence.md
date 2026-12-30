# RC7 audio cycle 03: explicit Settings audition controls

## Finding and scope

Audio volume Settings currently provides live gain changes for Music, Effects and Warning Signals, but outside a sortie the latter two cannot be heard. The existing warning-link rule remains authoritative: Warning follows Effects until explicitly adjusted. Do not play any automatic sound on slider updates, focus, page entry or scroll.

This is the separate UI delta on the C03 UI candidate (#562). It depends on the audio team's exact `res://rc/audio_audition.gd` helper, not a second preview implementation or a combat event. The helper owns original generated shield-impact and incoming Broadside warning samples at their existing gains, a single bounded player, actual Effects/Warning Signals bus selection, mute respect and cleanup. No external audio, new reward, source or game-state authority. The UI does not start music samples because the menu already plays music.

## UI changes

- Current cyclic Settings Audio has explicit “Preview shield impact” and “Preview warning” buttons immediately below their corresponding gain sliders. Each button has the original cue identity, bus and non-saving purpose in its accessible description. Labels reserve full captions; only the scrolling Settings body is expanded.
- The volume slider and numerical readout remain the same controls. The original warning-linked caption and readout lookup follows the new wrapper but still comes from actual saved/preview settings; the wrapper does not own any volume.
- Each explicit request invokes the audio helper. Muted requests leave both actual buses muted and show local, accessible feedback. Raising the relevant volume clears obsolete feedback; linked Warning follows Effects and independent Warning remains independent. Save-failure feedback is separate and untouched.
- The helper is owned by the Audio page and stops on page exit; no playback is started by focus, slider movement, page entry or a gameplay event. Paused Audio uses the same isolated helper.

## Added exact test coverage

The existing exported native/headless UI smoke retains its previous assertions and adds actual 100%/175% Audio routes:

- Full caption, pinned tabs/Back, keyboard/controller/mouse action, same single player on requested buses, no autoplay after page entry, focus/scroll or repeated slider drag updates.
- Actual generated profile bytes unchanged on valid or muted audition, bus gains/mute unchanged, linked then explicit Warning settings/visible caption/readout verified, silent muted requests and obsolete feedback clearing, fresh helper on re-entry.
- Actual paused sortie settings preview both samples without changing accepted flight time, tier, ammo, shields, score, contacts, settings or campaign, and retire owner before returning to flight.
- Native captures of the actual controls and muted feedback at high scale.
- Audio track-provided native-only actual route witness in the same suite: real title playhead advances, Normal Hangar/Back resume the phrase while retiring old players, Expert/Bullet Hell/Expert Bullet Hell overlay/Back preserve the same playback, actual launch starts sector at zero, Retry retains sector playback, pause has no second title theme, and return after combat starts fresh menu with exact profile preservation. Bounded actual 1.8 s playhead wait and mixer drain. Headless audio-specific checks remain owned by the audio track.

No local runtime or graphical result is claimed for this dependent UI delta. Child filesystem remains read-only. Exact integrated mandatory native/checkpoint verification, actual capture inspection and audio helper's own generated-cue/continuity tests must pass before merge. No tests removed and no release published.
