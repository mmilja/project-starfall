#!/usr/bin/env python3
"""Original Starfall synth score, deterministic; no recordings, samples, or external melodies."""
import argparse, hashlib, json, subprocess, tempfile, wave
from pathlib import Path
import numpy as np
SR=32000
# Faction-specific harmonic language and motifs. MIDI pitches are composed here.
TRACKS=[
 ("menu",86,45,[0,8,3,10],[0,7,10,5,3,7,12,10],0.42),
 ("orbital_defense",126,45,[0,5,8,10],[0,7,10,12,7,5,3,7],0.82),
 ("dead_colony",112,40,[0,6,3,8],[0,0,6,3,7,3,6,10],0.90),
 ("crimson_nebula",138,48,[0,7,3,10],[0,10,7,12,15,12,7,5],0.91),
 ("the_hive",132,43,[0,3,6,8],[0,3,7,6,10,7,3,5],0.95),
 ("event_horizon",104,42,[0,1,8,6],[0,1,7,8,12,8,7,1],0.70),
 ("final_armada",144,38,[0,8,10,5],[0,7,12,10,3,7,10,12],1.0),
]
TAU=2*np.pi
def hz(m):return 440*2**((m-69)/12)
def build(name,bpm,root,progress,motif,intensity,boss):
    if boss:bpm+=14;intensity=1.15
    beats=60/bpm; bars=24
    N=round(bars*4*beats*SR)
    mix=np.zeros((N,2),dtype=np.float64)
    rng=np.random.default_rng(int.from_bytes(hashlib.sha256((name+str(boss)).encode()).digest()[:8],"big"))
    def put(s,at,pan=0):
        pos=round(at*beats*SR)%N
        gains=np.sqrt([(1-pan)/2,(1+pan)/2])
        idx=(pos+np.arange(len(s)))%N
        mix[idx]+=s[:,None]*gains
    def note(m,at,length,amp,voice,pan=0):
        n=max(1,int(length*beats*SR));t=np.arange(n)/SR;f=hz(m)
        u=t/(n/SR);phase=TAU*f*t
        if voice=="pad":
            e=np.minimum(t/.19,1)*np.minimum((n/SR-t)/.32,1)
            y=(np.sin(phase)+.35*np.sin(phase*2+.3)+.21*np.sin(phase*1.003)+.12*np.sin(phase*3))*e
        elif voice=="bass":
            e=np.minimum(t/.007,1)*(1-u)**1.5
            y=(np.sin(phase)+.27*np.sin(phase*2)+.18*np.sin(phase*3))*e
        elif voice=="lead":
            e=np.minimum(t/.012,1)*np.minimum((n/SR-t)/.05,1)*(.35+.65*np.exp(-2.2*u))
            ph=phase+.12*np.sin(TAU*5*t)
            y=(np.sin(ph)+.25*np.sin(2*ph)+.15*np.sin(3*ph)*np.exp(-3*u))*e
        else:
            e=np.minimum(t/.005,1)*np.exp(-5*u)*(1-u)
            y=(np.sin(phase+.75*np.exp(-5*u)*np.sin(phase*2))+.18*np.sin(phase*2))*e
        put(amp*y,at,pan)
        if voice in ("lead","arp"):put(amp*y*.16,at+.75,-pan)
    def drum(kind,at,amp):
        length={"kick":.19,"snare":.14,"hat":.07,"tom":.18}[kind]
        t=np.arange(int(length*SR))/SR
        noise=rng.uniform(-1,1,len(t))
        hp=np.r_[0,np.diff(noise)]
        e=np.minimum(t/.003,1)*np.exp(-t*({"kick":25,"snare":37,"hat":75,"tom":24}[kind]))
        if kind=="kick": y=np.sin(TAU*(44*t+4.0*(1-np.exp(-24*t))))+.06*hp
        elif kind=="snare": y=.65*hp+.35*np.sin(TAU*178*t)
        elif kind=="tom": y=np.sin(TAU*(95*t+2*(1-np.exp(-20*t))))+.1*noise
        else:y=hp*.5
        put(amp*y*e,at,.30 if kind=="hat" else 0)
    for bar in range(bars):
        i=bar%4; section=bar//4
        chord=progress[i];base=root+chord
        third=3 if chord in (0,3,5,6,1) else 4
        if boss and i==3:third=3
        # Wide analog-like string bed; leave room for sound effects around 1–3kHz.
        for j,offset in enumerate([0,third,7,10 if i%2==0 else 12]):
            note(base+12+offset,bar*4,4.0,.078 if name=="menu" else .049,"pad",[-.6,.35,-.18,.62][j])
        pattern=[0,0,7,0,12,0,7,3] if boss else ([0,7,0,12] if intensity>.8 else [0,7])
        step=4/len(pattern)
        for k,o in enumerate(pattern):
            note(base-12+o,bar*4+k*step,.88*step,.19*intensity,"bass")
        arps=[0,7,12,third+12,7,10,12,7]
        if section in (2,4):arps=arps[::-1]
        if section==5:arps=[0,12,7,10,third+12,7,12,0]
        for k,o in enumerate(arps):
            if name=="menu" and k%2:continue
            if name=="event_horizon" and k in [3,6] and not boss:continue
            note(base+12+o,bar*4+k*.5,.41,.075*intensity,"arp",(-1)**k*.45)
        # Theme appears as a varied two-bar phrase with deliberate negative space.
        if bar%2==0 or section in (1,3,5):
            off=[0,1,2.25,3] if not boss else [0,.75,1.5,2.5,3.25]
            for j,b in enumerate(off):
                p=motif[(j+bar//2+section*2)%len(motif)]
                pitch=root+24+p+(12 if (boss and section==3 and j==0) or (section==4 and j==2) else 0)
                note(pitch,bar*4+b,.65 if not boss else .40,.10 if name=="menu" else .086*intensity,"lead",-.19)
        if not (name=="menu" and section==0):
            count=4 if boss or intensity>=.95 else 2
            for b in range(count):drum("kick",bar*4+b*4/count,.25*intensity)
            for b in (1,3):drum("snare",bar*4+b,.12*intensity)
            for k in range(8):
                if name=="menu" and k%2:continue
                drum("hat",bar*4+k*.5,.065*intensity*(.65 if k%2 else 1))
            if boss and bar%4==3:
                for k in (3,3.25,3.5,3.75):drum("tom",bar*4+k,.14)
    # Gentle nonlinear peak control; constant energy across all tracks.
    mix=np.tanh(mix*1.25)
    rms=np.sqrt(np.mean(mix**2));mix*=min(.15/max(rms,1e-8),.75/np.max(np.abs(mix)))
    # Short matched seam taper (less than 2 ms), circular tails otherwise preserved.
    nn=64;mix[:nn]*=np.linspace(0,1,nn)[:,None];mix[-nn:]*=np.linspace(1,0,nn)[:,None]
    return np.int16(np.clip(mix,-.9,.9)*32767),bpm
def main():
    p=argparse.ArgumentParser();p.add_argument("--out",type=Path,required=True);a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
    records=[]
    for spec in TRACKS:
        for boss in ([False] if spec[0]=="menu" else [False,True]):
            x,bpm=build(*spec,boss);name=spec[0]+("_boss" if boss else "")
            path=a.out/(name+".ogg")
            with tempfile.TemporaryDirectory() as d:
                w=Path(d)/"score.wav"
                with wave.open(str(w),"wb") as f:f.setnchannels(2);f.setsampwidth(2);f.setframerate(SR);f.writeframes(x.tobytes())
                subprocess.run(["ffmpeg","-v","error","-y","-i",str(w),"-c:a","libvorbis","-q:a","1",str(path)],check=True)
            print(name,bpm,len(x)/SR,path.stat().st_size,flush=True)
            records.append(dict(path=path.name,bpm=bpm,seconds=len(x)/SR,sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
    (a.out/"SCORE-PROVENANCE.json").write_text(json.dumps({"origin":"Original AI-authored synthesis; no samples, source recordings, or external music. See tools/generate_rc7_soundtrack.py.","tracks":records},indent=2)+"\n")
if __name__=="__main__":main()
