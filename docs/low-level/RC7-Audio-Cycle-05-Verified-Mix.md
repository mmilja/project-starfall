# RC7 Audio Cycle 05: exact verified native mixer capture

## Evidence identity

- Exact candidate: `489edac08b2cb949fc779f691ba8e47403f2ab33`, tree `52001eff2e62bf1138ae4cab2be7da6be934e5a2`, game tree `9d9bbcdfb14a10a13a4df89a40e276b6a3c83d32`.
- Godot 4.7.2 stable official ed1daf0bf; actual Windows graphical native current cyclic export, Dummy driver, 44,100 Hz internal mixer, FPS cap 60 (no fixed-FPS simulation).
- Native lifecycle workflow 52766429827; Expert Bullet worker job 163319958067, independently successful optional actual authored audio capture step.
- Exact exported PCK SHA-256 `195c1079a8a752c7a7caea091c707b46ad7e68ba8ed4abe37073d002d30bb83c`, matches candidate package timing log.
- Artifact 18246299655, 1,524,981 bytes; independently read authorized ZIP in memory and computed actual SHA-256 `174f5f0892b237afb3979f28f62cfde64ee2da398fca7a284e47865531e89054`, identical to artifact metadata.
- ZIP `native-audio/verification.json` and `native-audio/verification.log`: all four structured raw log rows exactly equal parsed JSON cases. Diagnostic passed, exit 0, failure count 0, errors empty, unchanged profiles and exact current export verified.

## Actual measured outcomes

| Real sampled case | Game time (s) | Wall time (s) | Master stereo frames | Master peak dBFS | Master RMS dBFS | Coactive Effects/Music RMS ratio (dB) | Actors / hostile bolts peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| BH Dead Colony | 10.68 | 10.67 | 466,944 | -11.58 | -26.42 | -20.35 | 4 / 6 |
| EBH Final Armada | 7.95 | 7.92 | 348,160 | -11.68 | -26.63 | -21.32 | 9 / 4 |
| BH ×2 Final Armada | 7.35 | 7.33 | 323,584 | -12.85 | -26.57 | -20.31 | 10 / 11 |
| Normal Dead Colony flagship practice | 5.52 | 38.01 | 1,613,824 | -8.89 | -26.11 | -19.44 | 0 / 2 |

Aggregate 2,752,512 stereo frames (5,505,024 individual samples, 62.415238 seconds actual capture). All four buses in all cases reported zero full-scale samples and zero discarded frames. The three calibrated authored packets reported their exact independently compiled route signatures; the nonbanking practice did not claim a campaign packet signature. All four real cases emitted accepted cues; actual paid secondary counts 2/2/2/1. This is **no observed clipping in the sampled engine mix**, not a guarantee of universal peak behavior, physical audio hardware or subjective audibility. The flagship observation includes only 5.52 game seconds against 38.01 wall seconds, so the remaining capture cannot be represented as sustained combat. It did observe the selected original flagship cue and two overlapping Music players.

Actual Warning Signals samples occurred in the first case: one accepted special warning, 9,469 nonzero frames, -20.78 dBFS peak, -6.69 dB coactive RMS ratio relative to Music, three coactive warning/Music process iterations, two with all three buses active. Other cases reported no Warning bus samples. Coactivity ratios use blocks read in the same process iteration, not sample-aligned phase or perceived masking. The original C03 theoretical simultaneous peak bound is not observed clipping evidence.

## Source-specific follow-up

The real Colony flagship row observed active `Warning`, `RailWarning`, `CoilBolt` and `CoreOpen` players, one peak concurrently active player reporting Master, but zero captured Warning Signals samples. Source scene declarations are already explicit: inherited `game/combat/sortie.tscn` blob a0a853eb3fab7af818b5c618588acbd9a0e87fec has original `Warning` on Warning Signals at -7 dB, and `game/combat/foundry_sentinel.tscn` blob 1fedc6fb5fc823bb93e4ea0fdac60f9f17838c39 has `RailWarning` on Warning Signals at 0 dB; ordinary EFX `CoilBolt` and `CoreOpen` are correctly assigned Effects. The current startup creates named buses at runtime; no project default bus layout file was present. A serialized/exported bus fallback hypothesis is worth measuring directly, not a confirmed attribution. No source event, game data, gain, score or limiter change follows from these numbers alone. A later exact native real cue-by-name and independent mute/volume test must prove any routing correction. Listening in actual gameplay remains final for music and effects taste.
