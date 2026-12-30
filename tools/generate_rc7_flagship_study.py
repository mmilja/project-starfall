#!/usr/bin/env python3
"""Optional original flagship arrangement study. No samples or external melodies.

Run from repository root: python tools/generate_rc7_flagship_study.py --out /chosen/directory
The original score generator and 13 shipped OGGs are not changed.
"""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path
import numpy as np
from generate_rc7_soundtrack import SR, TAU, TRACKS, hz

STUDIES = {"dead_colony": 108, "event_horizon": 92}
BARS = 24


def arrange(name):
    """Reuse the project's own original harmonic/motif pitch material."""
    _, _, root, progress, motif, _ = next(x for x in TRACKS if x[0] == name)
    bpm = STUDIES[name]
    beat = 60 / bpm
    nframes = round(BARS * 4 * beat * SR)
    mix = np.zeros((nframes, 2))
    rng = np.random.default_rng(int.from_bytes(hashlib.sha256(
        ("flagship-study-v1-" + name).encode()).digest()[:8], "big"))

    def put(y, at, amp, pan=0):
        pos = round(at * beat * SR)
        idx = (pos + np.arange(len(y))) % nframes
        mix[idx] += (amp * y[:, None]) * np.sqrt([(1-pan)/2, (1+pan)/2])

    def tone(pitch, at, length, amp, voice, pan=0):
        t = np.arange(max(1, round(length*beat*SR))) / SR
        dur = len(t) / SR
        u = t/dur
        p = TAU*hz(pitch)*t
        if voice == "plate":
            env = np.minimum(t/.014, 1)*np.minimum((dur-t)/.10, 1)*np.exp(-3.2*u)
            y = np.sin(p+.9*np.exp(-4*u)*np.sin(2.71*p))+.19*np.sin(2*p)
        elif voice == "brass":
            env = np.minimum(t/.065, 1)*np.minimum((dur-t)/.19, 1)
            y = .85*np.sin(p)+.31*np.sin(2*p)+.12*np.sin(3*p)
            y *= .85+.15*np.sin(np.pi*u)
        elif voice == "tide":
            env = np.sin(np.pi*u)**1.35
            y = np.sin(p+.1*np.sin(TAU*.39*t))+.24*np.sin(1.004*p)+.16*np.sin(2*p)
        elif voice == "bell":
            env = np.minimum(t/.018, 1)*np.minimum((dur-t)/.12, 1)*np.exp(-3*u)
            y = np.sin(p)+.22*np.sin(2.003*p)+.08*np.sin(3.41*p)
        else:
            env = np.minimum(t/.012, 1)*np.minimum((dur-t)/.11, 1)*np.exp(-1.6*u)
            y = np.sin(p)+.25*np.sin(2*p)
        put(y*env, at, amp, pan)

    def impact(at, amp, metallic=False):
        t = np.arange(round(.25*SR))/SR
        noise = rng.uniform(-1, 1, len(t))
        if metallic:
            # Synth-only anvil coloration, low-pass rather than piercing hiss.
            smooth = np.convolve(noise, np.ones(11)/11, mode="same")
            y = .42*np.sin(TAU*137*t)+.23*np.sin(TAU*331*t)+.15*smooth
            decay = 13
        else:
            y = np.sin(TAU*(44*t+2.6*(1-np.exp(-19*t))))+.06*noise
            decay = 19
        env = np.minimum(t/.006, 1)*np.minimum((.25-t)/.022, 1)*np.exp(-decay*t)
        put(y*env, at, amp)

    for bar in range(BARS):
        at = 4*bar
        sec = bar//4
        chord = progress[bar%4]
        base = root+chord
        third = 3 if chord in (0,3,5,6,1) else 4
        if name == "dead_colony":
            # 3+3+2 eighth-note machine procession against stretched motif.
            for off, pitch in [(0,0),(1.5,0),(3,7)]:
                tone(base-12+pitch, at+off, .92, .17, "bass")
                impact(at+off, .21)
            for off in (1, 2.5):
                impact(at+off, .105, True)
            if sec not in (2, 4):
                for i, off in enumerate((.5, 2, 3.5)):
                    tone(base+12+[0,7,third+12][i], at+off, .42, .058,
                         "plate", (-1)**i*.4)
            for j, off in enumerate((0,third,7)):
                tone(base+12+off, at, 3.6, .05 if sec != 4 else .027,
                     "brass", [-.47,.38,.16][j])
            if bar%2 == 0:
                for j, off in enumerate((0,1.5,3)):
                    tone(root+24+motif[(bar//2+j+sec)%len(motif)], at+off,
                         1.18 if j<2 else .8, .083, "brass", -.14)
            elif sec in (1,3,5):
                tone(root+12+motif[(bar+sec)%len(motif)], at+1.5, 2.1, .075,
                     "brass", .19)
        else:
            # Slow multi-bar gravity swell, suspended upper tones and displaced pulses.
            if bar%2 == 0:
                for j, off in enumerate((0,7,12,third+12)):
                    tone(base+off, at, 7.8, .075,
                         "tide", [-.62,.35,-.18,.58][j])
                tone(root-12+chord, at, 5.7, .14, "tide")
            # Quiet continuous register under the large swells prevents long perceived silence.
            tone(base+7, at-.12, 4.24, .047, "brass", .05)
            tone(root-12+chord, at-.12, 4.24, .085, "brass", 0)
            for off in ((0,2.75) if sec in (0,2,4) else (0,1.75,3.25)):
                impact(at+off, .14)
            if sec != 2:
                for j, off in enumerate((.75,2.5)):
                    pitch = root+24+motif[(bar+2*j+sec)%len(motif)]
                    tone(pitch, at+off, 1.16, .055, "bell", [-.35,.35][j])
            if bar%4 == 0:
                tone(root+12+motif[sec], at+.5, 5.8, .095, "tide", .1)
            elif bar%4 == 3:
                tone(root+12+motif[(sec+2)%len(motif)], at+1, 2.8,
                     .07, "tide", -.1)

    mix = np.tanh(mix * 1.25)
    rms = np.sqrt(np.mean(mix**2))
    target_rms = .130 if name == "dead_colony" else .135
    mix *= min(target_rms/max(rms,1e-8), .75/np.max(np.abs(mix)))
    # Circular tails and matched seam taper follow the original generator.
    taper = np.linspace(0, 1, 64)[:,None]
    mix[:64] *= taper
    mix[-64:] *= taper[::-1]
    return np.int16(np.clip(mix, -.9,.9)*32767), bpm


def encode_ogg(pcm):
    return subprocess.run(["ffmpeg","-v","error","-f","s16le","-ar",str(SR),
                           "-ac","2","-i","pipe:0","-c:a","libvorbis","-q:a","1",
                           "-f","ogg","pipe:1"],input=pcm.tobytes(),
                          stdout=subprocess.PIPE,check=True).stdout


def measure_ogg(data):
    raw = subprocess.run(["ffmpeg","-v","error","-f","ogg","-i","pipe:0","-c:a",
                          "pcm_f32le","-f","f32le","pipe:1"],input=data,
                         stdout=subprocess.PIPE,check=True).stdout
    x = np.frombuffer(raw,dtype="<f4").reshape(-1,2).astype(float)
    db = lambda a: float(20*np.log10(max(1e-12,a)))
    rms = np.sqrt(np.mean(x*x))
    mono = x.mean(axis=1)
    window = x[:len(x)//(SR//2)*(SR//2)].reshape(-1,SR//2,2)
    envelope = 20*np.log10(np.maximum(1e-12,np.sqrt((window**2).mean(axis=(1,2)))))
    return dict(seconds=len(x)/SR,peak_db=db(np.max(abs(x))),rms_db=db(rms),
                mono_loss_db=db(np.sqrt((mono*mono).mean())/rms),
                seam_db=db(np.max(abs(x[0]-x[-1]))),
                p999_step_db=db(np.quantile(np.abs(np.diff(x,axis=0)),.999)),
                halfsec_dynamic_p90_p10_db=float(np.percentile(envelope,90)-np.percentile(envelope,10)))


def validate(name, pcm, bpm, data):
    repeat, repeat_bpm = arrange(name)
    if repeat_bpm != bpm or not np.array_equal(pcm,repeat):
        raise ValueError(f"{name}: nondeterministic original PCM")
    m = measure_ogg(data)
    if not abs(m["seconds"]-len(pcm)/SR)<.03:
        raise ValueError(f"{name}: decoded duration changed")
    if not -19 <= m["rms_db"] <= -16.5 or m["peak_db"] > -2:
        raise ValueError(f"{name}: decoded gain outside study range: {m}")
    if m["mono_loss_db"] < -.5 or m["seam_db"] > m["p999_step_db"]-3:
        raise ValueError(f"{name}: mono fold/seam check failed: {m}")
    minimum_dynamics = 2.5 if name=="dead_colony" else 6
    if m["halfsec_dynamic_p90_p10_db"] < minimum_dynamics:
        raise ValueError(f"{name}: insufficient arrangement contrast: {m}")
    return m


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    choice = parser.add_mutually_exclusive_group(required=True)
    choice.add_argument("--out",type=Path)
    choice.add_argument("--verify-only",action="store_true",
                        help="Render and decode in memory; no file changes")
    args = parser.parse_args()
    if args.out:
        args.out.mkdir(parents=True,exist_ok=True)
    tracks = []
    for name in STUDIES:
        pcm,bpm = arrange(name)
        data = encode_ogg(pcm)
        metrics = validate(name,pcm,bpm,data)
        filename = name+"_flagship_study.ogg"
        if args.out:
            (args.out/filename).write_bytes(data)
        tracks.append(dict(path=filename,bpm=bpm,seconds=len(pcm)/SR,
                           sha256=hashlib.sha256(data).hexdigest(),
                           pcm_sha256=hashlib.sha256(pcm.tobytes()).hexdigest(),
                           decoded=metrics))
    manifest = json.dumps({
        "origin":"Original AI-authored synthesis using Project Starfall's own original motifs; no samples, source recordings or external music.",
        "status":"Optional comparative study; not a shipped asset or approved replacement.",
        "tracks":tracks},indent=2)+"\n"
    if args.out:
        (args.out/"FLAGSHIP-STUDY-PROVENANCE.json").write_text(manifest)
    print(manifest,end="")


if __name__ == "__main__":
    main()
