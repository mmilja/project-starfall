# R15 — Restrained combat audio feedback

Private Core only. Eight original, deterministic short mono WAV cues synthesized in-process from smooth oscillator envelopes; no third-party assets or binary audio imports. Pulse shots use a quiet click, Threadbeam one start cue, enemy hit a muted tap, shield absorption and rank loss/fatal distinct downward sounds, useful pickups and equipment capsules rising confirmations. Existing secondary and module cues are softened in Core. Warning Signals remain separate and unchanged, as does Music.

The primary dispatch is limited to one cue per 0.16s even with high-rank volleys. Enemy hits at most one per 0.15s, with accepted ship contacts taking priority over nearby lesser cues. Rejected/overlapping invulnerable contact, capped weapon pickup and uncollected capsule never dispatch a false success cue. Only existing accepted combat events invoke feedback; no state, aim, projectile or RNG changes. Effects mute prevents cue dispatch, independent of the warning bus; retry resets rate-limit state and scene exit releases audio.

Local actual private Lab proof: T10 pulse produced six audio dispatches in one second; paired real muted/unmuted firing had exact same projectile position/rank/range, timer, tier and ledger. Actual useful pickup, shield absorption, accepted enemy contact, rank loss, fatal, sustained beam and collected carrier capsule cue checked, rejected/capped/muted silent; both independent bus states unchanged, no profile write. Eight waveforms are finite and unclipped. These headless checks do not claim acoustic or human mixing comfort; test on the physical candidate at normal music volume.

```
godot --headless --path game --fixed-fps 60 --script tools/r15_core_audio_smoke.gd res://rc/private_core_entry.tscn
```
