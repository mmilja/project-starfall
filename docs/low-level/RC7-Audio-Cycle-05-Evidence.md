# RC7 Audio Cycle 05: native mixer diagnostic

## Scope and method

This is an opt-in diagnostic, not an ordinary CI prerequisite, gameplay change, or release approval. Source `tools/rc7_audio_dense_mix_probe.gd` mounts actual nonbanking RC Lab scenes, independently selects eligible authored packets at the accepted L42 pressure revision (20), proves the live source signature, and observes natural real-time combat from the actual game physics/input pipeline. No manually emitted audio cue, scripted damage, altered source, accelerated simulation, forced unlock, volume change, or synthetic event is permitted in this probe. It observes four cases: Bullet Hell Dead Colony, Expert Bullet Hell Final Armada, Bullet Hell ×2 Final Armada (seed 7, actual configured rank) and Normal Dead Colony flagship practice. Highest admitted packet debit is used as a selection heuristic, not as evidence of actual density; Colony's legal mine-layer salvage packet is prioritized when present. Actual actor and hostile projectile counts are recorded.

On a graphical build the diagnostic appends a pass-through Godot AudioEffectCapture to each existing Master, Music, Effects and Warning Signals bus. The isolated test profile must use the existing default 100% audio volumes and Hold input. The original bus chain, sends, mute and volume are checked again when removing each capture. It only measures real emitted frames from the engine's mix chain, and the Master capture includes the routed bus contributions at default unity gain. It is not a measurement of a physical speaker, headphone or OS mixer. For independent buses, frames read in the same process iteration form a coarse coactivity witness; the ratio of their block RMS energies is not sample-aligned cancellation evidence, perceived loudness or psychoacoustic masking. It records full-scale samples (abs >= 1.0), peak, RMS, nonzero frames, available/discarded frames, observed source-player counts, accepted cue counts, warning coactivity and source proof. A zero nonzero count does not prove inaudibility when a bus was inactive.

Each observation lasts up to 38 seconds **wall time**, or ends earlier on actual packet completion/death. This is diagnostic sampling, not an altered gameplay/qualification timeout. Driver throughput and actual elapsed game seconds are reported so an underperforming hosted renderer cannot masquerade as representative real-time evidence. The test requires actual nonzero Master/Music/Effects samples and at least one real Warning Signals/Music coactivity observation across the four cases. Capture overrun or inadequate clock progression is a failed diagnostic. No production limiter or gain change is part of this proposal.

The scene's real score/SFX players are stopped and given mixer acknowledgement time after observation ends; the diagnostic then proves the old scene is released. Profile memory and existing settings/campaign/profile file hashes must remain unchanged, and the nonbanking Lab cannot create a save.

## Execution

Run on a writable exact checkout or native exported probe with a graphical renderer/audio driver, isolated profile directory, and the established private RC entry. For a source-editor probe, copy the diagnostic under the temporary game project (never a production asset path) and use the exact installed Godot executable with:
```sh
godot --path game --script res://rc7_audio_dense_mix_probe.gd res://rc/private_core_entry.tscn
```
A fresh isolated OS/XDG user-data directory is required. Do not execute against personal saves; the diagnostic checks hashes as a supplementary guard, not a backup. On Windows, use an equivalent distinct test user-data root and exported scope or the existing native test fixture packaging route. Do not run headless: the current soundtrack intentionally does not decode in standard headless play.

Capture structured `RC7 AUDIO C05 MIX` records and summary, Godot errors/warnings, exact revision and renderer/driver, plus actual elapsed time. Diagnose any omitted case or empty Warning bus before drawing an audibility conclusion. If a >full-scale Master sample occurs, its actual event context and repeated occurrence require review before gain changes. Current C03 conservative peak sum was a theoretical bound, not observed clipping.

## Verification status

Source audit and candidate diagnostic script prepared against C03 head ce439dec7dea4911c471ddc3db0c43b47d3d15a2. The child environment was read-only and did not contain the exact game checkout, so no native diagnostic execution, mix measurement, leak-free guarantee or listening conclusion is asserted here. The exact native run is outstanding. C04's original comparative arrangements are kept separate; this diagnostic uses production score files only.
