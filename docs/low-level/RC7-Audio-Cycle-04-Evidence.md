# RC7 Audio Cycle 04: flagship arrangement study (not a shipped replacement)

## Decision and scope

The six released boss cues all use their sector's original harmonic material, shared 24-bar synth arrangement, and a fixed +14 BPM. That is a consistent musical language, but it does not yet differentiate a massive industrial flagship from the gravity distortion of Event Horizon enough in arrangement. The optional generator `tools/generate_rc7_flagship_study.py` explores two alternatives using only Starfall's own original motifs and procedural oscillators/noise. It has no input recordings, samples, external melodies, imported compositions, or new production route. The thirteen existing runtime OGGs and their provenance remain unchanged. Candidate clips are not installed into the game or claimed approved.

- Dead Colony: 108 BPM, heavy 3+3+2 machine pulse, a lower metal/brass register, stretched motif and deliberate alternating sparse sections instead of ubiquitous straight eighth-note arps and kick/snare. The original boss is 126 BPM.
- Event Horizon: 92 BPM, slow multi-bar swells, displaced gravity pulses, sustained underlay and sparse stereo bells. The original boss is 118 BPM. An initial study's 15.28 dB half-second dynamic spread was excessive for reliable level matching; a continuous quiet foundation reduced it to 8.30 dB without removing the larger swells.

## Actual in-memory rendered evidence

The final `--verify-only` entry point ran with Python, NumPy 2.3.5 and FFmpeg 7.1.6/libvorbis in the cloud. The original generator source at C03 commit `ce439dec7dea4911c471ddc3db0c43b47d3d15a2` (blob `47e4dbef7861b5bdece8eccb805ce84d02b5f732`) was loaded as its named module in memory; the exact candidate source executed as `__main__`. Output was actual decoded stereo 32 kHz OGG, compared to a matching in-memory regenerated original, not subjective listening. Both candidates were rendered twice to prove identical PCM. OGG container serial numbers can differ across encodes; the original PCM hash is the deterministic reproducibility check. The optional `--out directory` entry point writes a separate provenance manifest with actual output SHA-256, PCM SHA-256 and decoded metrics. No write operation was attempted on the read-only tool environment.

| Decoded cue | Length (s) | Peak (dBFS) | RMS (dBFS) | Mono fold loss (dB) | Endpoint discontinuity (dBFS) | p99.9 step (dBFS) | Half-second RMS p90-p10 (dB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Colony original regenerated | 45.71 | -2.83 | -17.91 | -0.10 | -66.32 | -16.58 | 1.63 |
| Colony study | 53.33 | -3.60 | -17.75 | -0.06 | -56.11 | -29.85 | 3.37 |
| Horizon original regenerated | 48.81 | -2.52 | -17.33 | -0.10 | -48.23 | -16.02 | 1.55 |
| Horizon study | 62.61 | -4.76 | -17.46 | -0.13 | -42.37 | -33.53 | 8.30 |

Both study loops have decoded RMS within 0.17 dB of their matched originals, lower peaks, negligible mono loss and endpoint sample jumps below normal p99.9 sample-step levels (at least 8.84 dB below). Horizon's seam is worse than its original by 5.86 dB by this limited metric despite remaining well below its normal sample-step envelope. Neither endpoint metric proves inaudibility of the seam. The longer phrases add musical variety, not sector duration, fight rules or gameplay timing.

Energy in the mono 1–3 kHz band from 2048-point windowed FFTs declined from 0.54% to 0.51% for Colony and 1.20% to 0.033% for Horizon. This supports a hypothesis of more room for warning/effects cues, not a proof of perceived distinctiveness or audibility. Never substitute this measurement for an actual mix audition.

Final PCM SHA-256:
- Colony: 264296da57187a2f7f2e0dcb293254ef9b62985e3286d1e60f5b264ec596835b
- Horizon: 0f8dded9798d7c5922d58bb6a8f4e727305f3d88e93dee643dcf2a69c394bdbc

The self-contained validator verifies repeatable PCM, decoded duration within 30 ms, RMS between -19 and -16.5 dBFS, peak below -2 dBFS, mono loss less than 0.5 dB, seam at least 3 dB below ordinary p99.9 steps, and minimum dynamic contrast (Colony 2.5 / Horizon 6 dB). Both passed the final real `--verify-only` execution. Run in a writable authorized checkout to retain original-only candidates using `python tools/generate_rc7_flagship_study.py --out /chosen/review-directory`; run without filesystem changes using `--verify-only`. The latter produced actual compressed bytes and decoded them, but did not save audio files.

## Remaining acceptance

A real head-to-head listen (menu/sector/flagship at matched playback level, loops over several joins, effects and warning cues in busy combat, both stereo and mono, standard and reduced VFX) is still required. No listening capability or actual game mixer capture was available in this read-only checkout-free environment. There is no reason to guess a limiter or raise gain: C03's conservative overlap analysis was not observed clipping. Keep original cues until real gameplay and listening evidence supports a change. Do not remove score/asset provenance or replace original files merely to fill a cycle. These studies are deliberately outside the runtime asset directory.

### Independent rendered study verification

A writable separate render using the exact project original generator and this study source produced both actual OGG files, decoded and validated by the CLI. Dead Colony OGG SHA-256 `55e347c59431c67c9213e11ccaa2f2909f20290534948f2d87821904d55cec29`, PCM `264296da57187a2f7f2e0dcb293254ef9b62985e3286d1e60f5b264ec596835b`. Event Horizon OGG `7be66686945cf55ad3f84a10412b9f0eba11e2d46c00abe518ceb4ec61c403bb`, PCM `0f8dded9798d7c5922d58bb6a8f4e727305f3d88e93dee643dcf2a69c394bdbc`. Decoded validation reproduced the earlier numerical study: Colony 53.3333s, RMS −17.7529, peak −3.6001, dynamic contrast 3.3690 dB; Horizon 62.6087s, RMS −17.4582, peak −4.7582, dynamic contrast 8.2956 dB. Both were converted to private playable previews for later comparative listening, not included in game assets or a release. No subjective listening claim. The study is repeatable without retaining binary assets in Git.
