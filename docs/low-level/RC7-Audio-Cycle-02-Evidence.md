# RC7 audio cycle 02: visible special-warning sound language

## Scope and decision

Stacked on C01 PR #559, exact head `36ae37b271141a845011fee38912df980742cc5c`. This is a separate audio-only candidate, not qualified or merged. No combat-source files, source timing, geometry, budgets, balance, input, profiles, loadout rules, or public releases are changed. Preserve all earlier assertions, full independent verification, and the original project-authored soundtrack.

### Existing route and score audit

- Current routes retain distinct source-driven visual events. Dead Colony's Mender and Mine Layer and Final Armada's Broadside already emit `WaveDirector.special_warning(behavior)` at the authored 600 ms lead. The actual visuals expose these warning facts. The only existing special-warning sound subscription was under the historical `_core_thread_probe` fixture in Sortie; ordinary modern play lacked the corresponding audible cues. The separate historical sounds remain unchanged, and the modern observer explicitly avoids double-binding that fixture.
- Boss entry and Rail use existing dedicated warnings; ordinary primary and hostile shot feedback remain subtle on Effects. Volatile arming is currently on Effects and can be muted or suppressed by ordinary feedback. It needs a separately verified cue-routing decision to avoid doubles; do not duplicate or move it here. Wellwright, linked salvo, gravity curve and fast dive warning semantics require their own documented visible source evidence for any additional sound. Never reveal a hidden actor, theoretical future event or failed commitment through audio alone.
- The original thirteen score loops contain distinct region motifs, tempi and harmonies; all use a common synthetic instrument palette and a shared 24-bar arrangement structure. Menu 86 BPM; Orbital 126→140, Colony 112→126, Nebula 138→152, Hive 132→146, Horizon 104→118, Armada 144→158 BPM from sector to flagship. Each flagship is exactly 14 BPM faster, so there is room for stronger region-specific escalation and arrangement variety beyond tempo, but the numerical audit alone does not justify replacing proven tracks. The current audibility and identity of the score in live combat should be evaluated after C01's crossfade is qualified. No new music assets or outside media are used in cycle 02.

## Candidate implementation

`core_warning_audio.gd` synthesizes a soft rising Mender cue, a two-pulse Mine Layer caution and a brighter descending Broadside alarm. They are intentionally concise, independently identifiable by contour and texture, and not additional perpetual noise. The single bounded audio player sits on Warning Signals, separate from the existing three Effects players. A new stronger physical hazard can replace a softer contemporaneous warning; repeated/equal-or-lower-priority warnings inside 240 ms do not stack. Gain is local to each source; the user's Music, Effects and Warning Signals bus levels and mutes are never changed by the observer.

The observer binds only when the actual modern sortie is ready, to its existing director and run. It does not schedule an attack or manufacture a warning. A behavior-only event is heard only if there is a freshly marked, living, visible, in-field source within the source's existing warning lead. Returning, withdrawing, offscreen and hidden objects cannot disclose themselves. For repair, the existing nearby repair recipient must also be present. A mark is consumed even when a cue is hidden, paused or muted, so it cannot reappear late. Acknowledgement residency is bounded by the current live source set and clears on Retry. The original Volatile Effects route and historical stage cues are untouched.

All samples are deterministic original in-project oscillator synthesis; no samples, source recordings, lyrics, copies or third-party assets. The three samples are immutable shared resources and only one current warning playback is possible per sortie. This introduces zero imported media.

## Numerical render of the authored oscillators

The values below were calculated with an independent sample-by-sample implementation of the exact written equations and quantization (22,050 Hz mono signed 16-bit). They are numerical estimates, not actual Godot playback measurements or listening evidence.

| Cue | Duration | Raw peak | Raw RMS | Source gain | Gain-staged sample peak | Gain-staged RMS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Mender | 180 ms | .42097 | .13329 | −15 dB | −22.51 dBFS | −32.50 dBFS |
| Mine Layer | 220 ms | .28922 | .09144 | −10 dB | −20.78 dBFS | −30.78 dBFS |
| Broadside | 240 ms | .43815 | .13457 | −10 dB | −17.17 dBFS | −27.42 dBFS |

Total shared PCM is 28,224 bytes. Even the strongest warning retains signal headroom before the player-controlled bus. Existing C01 music numerical RMS is approximately −25.5 to −27.1 dBFS at its −9 dB local level; this makes the Broadside warning comparable in average level and the repair/mine cue subtler. Frequency content and brief transients are different from ordinary effects. This arithmetic does not establish intelligibility in dense mixed gameplay; physical Windows listening remains necessary.

## Verification to run before qualification

The existing score smoke is extended with eighteen isolated, actual authored packet cases (three warning roles × standard, lowered visual effects, hidden, offscreen, Warning Signals muted, paused). The game packet constructor and actual WaveDirector signal emitter are used without banking any campaign attempt. Tests compare standard/low mode exact cue and warning timing, assert one actual precommit source fact and no fabricated early or stale replay, and assert correct voice identity, cache reuse, finite PCM range, priority, one-player bound, independent bus settings, and Retry cleanup. The actual R15 mounted sortie smoke now witnesses that the warning observer is bound to the existing live director, on Warning Signals; existing Effects and mute parity tests remain unchanged.

Development computer reset to read-only while preparing this cycle. No exact Godot execution, actual packet case success, native graphics/audio evidence, or original gate result is claimed for this candidate. All these assertions and all earlier required checks must execute and pass on the final integrated head before merge. Physical listening, timing and warning recognizability are separate manual validation tasks.
