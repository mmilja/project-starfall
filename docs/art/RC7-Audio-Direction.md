# Starfall RC7 audio direction

Audio should feel like a deliberate arcade space score, not a generic ambience bed. The player gets a memorable melodic identity, rising tempo and tension as the campaign progresses, and a distinct flagship escalation that changes with each sector. Combat feedback is concise and stays below music, except the established independent critical warning signals. This pass is presentation-only: no attack timing, damage, enemy RNG, persistence, rank or pickup behavior changes.

## Original score

All thirteen compressed loops are newly synthesized from original note patterns and oscillator instruments in `tools/generate_rc7_soundtrack.py`, with no third-party samples or music. `game/art/audio/rc7/SCORE-PROVENANCE.json` records tempo, exact duration and SHA-256 per track. Each 24-bar cycle has a four-bar harmonic progression, contrasting arrangement and melodic phrasing; circular tails and a sub-2ms matched seam taper avoid hard loop cuts. The menu is a longer restrained statement of the musical language. Six combat/flagship pairs have different harmony, tempo, motif and density; flagship variants accelerate, intensify bass/percussion and vary motif emphasis.

| Sector | Theme character | Flagship variation |
| --- | --- | --- |
| Main menu | Airy, deliberate invitation; prominent recurring theme | n/a |
| Orbital Defense | Clear driving synth and purposeful arcade pulse | Greater momentum, insistent low register |
| Dead Colony | Industrial, angular harmony and heavy bass | Aggressive, denser machinery |
| Crimson Nebula | Kinetic, evasive lead and racing arpeggios | More urgent high-register answers |
| The Hive | Interlocking figures and dissonant coordination | Tight, busy rhythmic escalation |
| Event Horizon | Slow gravity-like tension and uneasy intervals | Accelerated pulse with the same harmonic tension |
| Final Armada | Urgent fleet motif and march-like propulsion | Most relentless, high-energy version |

The audio-only player observes real terminal presence and Retry restores the sector cue. The combat source script is untouched; music attaches to the existing sortie Music node. A 650 ms two-player transition avoids abrupt boss switches. Music stays on the Music bus; navigation plays the menu theme on noncombat screens and never starts a second theme in the in-sortie pause menu. The old historical fixture retains its original soundtrack. Music has no game-state authority.

## Effects

Core's original accepted-event cue dispatch is retained, and the audio node observes existing receipt signals without changing combat source. The synthesizer is differentiated with short envelopes, harmonics and deterministic synthetic noise rather than one generic chirp. Pulse, Plasma Spreader, Warden Plasma, Crossline and Flare use distinct voice profiles. Threadbeam has its separate continuous-beam start cue. Secondary launches, real enemy hits, shield absorption, tier loss, fatal hits, physical equipment recovery, and each of the four physical pickup categories use different sonic signatures. Actual enemy projectile commits add a low-level cue on its own throttled Effects player; sustained/high-rate volleys cannot stack unbounded voices. Strong feedback has priority, and warning signals and their independently controlled bus are preserved. No cue is triggered by rejected/capped recovery or unpaid secondary activation.

## Verification

Thirteen decoded original music files, no clipping (decoded peak below -1 dBFS), bounded mix, and a local Godot import/export pack. Exact PCK inventory matches all 1,042 previously reviewed media sources and adds exactly the thirteen generated tracks; no other imported asset changes. The new candidate-specific source-origin review is separate from L41's immutable review. The native exported candidate must independently reproduce that inventory and pass the exact asset gate.

Local Godot audio test and existing R15 accepted-event/mute-parity smoke verify source selection, unique cue waveforms, rate limiting, independent buses and unchanged gameplay outcomes. Local actual flagship transition smoke passes. Native exported candidate check repeats the score/voice test from its actual pack; the Windows full suite includes R15. Listening comfort and balance on the owner's physical PC are part of the upcoming playtest; automated checks do not prove subjective mix quality.
