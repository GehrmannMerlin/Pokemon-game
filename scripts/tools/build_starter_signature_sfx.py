#!/usr/bin/env python3
"""Rebuild six CC0 starter move sound sets; Python 3 standard library only.

Each cast/hit has one of twelve distinct deterministic scores; each ranged
move has an independent looping clash bed. Mixes layer project CC0 masters. No Pokémon
sound/voice recordings or melodies are sampled. See the adjacent credits.
"""
import argparse
import hashlib
import math
from pathlib import Path
import random
import struct
import wave

RATE = 44100
TAU = 2 * math.pi
BASE = Path(__file__).resolve().parents[2]
CUES = (
    ("spirit_shackle", .56, .46), ("darkest_lariat", .71, .39),
    ("sparkling_aria", 1.03, .55), ("drum_beating", .67, .45),
    ("pyro_ball", .62, .55), ("snipe_shot", .42, .37),
)

def ease(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3.0 - 2.0*x)

class Mix:
    def __init__(self, seconds, seed):
        self.x = [0.] * round(RATE * seconds)
        self.rng = random.Random(seed)

    def layer(self, at, duration, amp, sample, env):
        start = round(at * RATE)
        for i in range(min(round(duration*RATE), len(self.x) - start)):
            t = i / RATE
            self.x[start+i] += amp * sample(t) * env(t)

    def tone(self, at, dur, amp, f0, f1=None, decay=5, attack=.003, vibrato=0., mod=0., ratio=2.):
        """Exponential decay with a forward integrated linear-frequency glide."""
        f1 = f0 if f1 is None else f1
        drift = .5 * (f1 - f0)/dur
        self.layer(at,dur,amp,lambda t: math.sin(TAU*(f0*t + drift*t*t) + vibrato*math.sin(TAU*5.2*t)
            + mod*math.exp(-10*t)*math.sin(TAU*ratio*f0*t)),
            lambda t: ease(t/attack)*math.exp(-decay*t)*ease((dur-t)/min(.065,dur/3)))

    def wind(self, at, dur, amp, lo, hi, attack, decay=4, trem=0., sweep=0.):
        # Difference of two exponentially low-passed noises, not full-band static.
        rng = self.rng; slow = fast = 0.
        def run(t):
            nonlocal slow, fast
            n = rng.uniform(-1.,1.)
            scale = 1+sweep*(t/dur)
            slow += (1-math.exp(-TAU*lo*scale/RATE))*(n-slow)
            fast += (1-math.exp(-TAU*hi*scale/RATE))*(n-fast)
            return (fast-slow)*min(4.,math.sqrt(RATE/hi))*(1-trem*.5+trem*.5*math.sin(TAU*9*t))
        self.layer(at,dur,amp,run,lambda t: ease(t/attack)*math.exp(-decay*max(0., t-attack))
            *ease((dur-t)/min(dur/4,.08)))

    def bell(self, at, dur, amp, pitch, weights=(1,.31,.16), metal=False, decay=9):
        for n,w in enumerate(weights,1):
            f = pitch*n*(1+(.011 if metal else .0015)*(n-1))
            self.tone(at,dur,amp*w,f,.994*f,decay*math.sqrt(n),.0019)

    def drum(self, at, dur, amp, pitch):
        # Inharmonic membrane modes + very short beater transient + low body.
        for ratio, gain in ((1.,1.), (1.59,.42), (2.14,.23), (2.62,.10)):
            f = pitch*ratio
            self.layer(at,dur,amp*gain,lambda t,f=f: math.sin(TAU*f*(t+.018*(1-math.exp(-t/.029)))),
                lambda t,r=ratio: ease(t/.0018)*math.exp(-(8+3*r)*t)*ease((dur-t)/.025))
        self.wind(at,.034,.28*amp,520,5500,.0012,92)

    def bubble(self, at, dur, amp, pitch):
        self.tone(at,dur,amp,pitch,pitch*1.74,23,.0027,mod=.18)
        self.wind(at,min(dur,.047),amp*.34,700,5100,.0018,67)

    def voice(self, at, dur, amp, fundamental):
        # Original wordless sung vowel: a single held note, changing formants, no melody.
        def singer(t):
            v=t/dur
            f=fundamental
            phase=TAU*(f*t-1.0*(1.-math.exp(-t/.045)))+.36*math.sin(TAU*5.45*t)
            centers=(435+230*ease(v),1060+175*ease(v),2600-260*ease(v))
            s=0.
            for n in range(1,12):
                freq=n*f
                level=.19/n+sum(g*math.exp(-.5*((freq-c)/w)**2) for c,w,g in zip(centers,(110,185,290),(.52,.35,.19)))/math.sqrt(n)
                s+=level*math.sin(n*phase)
            return s
        self.layer(at,dur,amp,singer,lambda t: ease(t/.10)*ease((dur-t)/.19)*(.91+.09*math.sin(TAU*4*t)))

def score(name, hit, idx, seconds):
    m=Mix(seconds,0xA781+19*idx+int(hit)); t=m.tone; w=m.wind; b=m.bell; d=m.drum
    if name=="spirit_shackle":
        if not hit:
            b(.012,.27,.58,493,(1,.5,.3,.18),decay=15)
            t(.017,.23,.21,804,580,7,.004,mod=.8); w(.021,.19,.52,950,7200,.007,19,sweep=-.65)
            t(.07,.45,.20,345,176,4,.04,vibrato=.85); t(.11,.39,.075,696,363,5,.06)
        else:
            d(.0,.19,.55,102); b(.015,.23,.49,234,(1,.4,.19),decay=16)
            for k, f in enumerate((704,490,361)): t(.073+.043*k,.14,.22,f,f*.79,14,.003,mod=.6)
            w(.082,.30,.22,630,2350,.019,8,trem=.4,sweep=-.6)
    elif name=="darkest_lariat":
        if not hit:
            for n,(a,du) in enumerate(((0,.255),(.196,.218),(.355,.185),(.485,.212))):
                w(a,du,.45+.09*n,170,1800+750*n,du*.39,16,sweep=-.60)
                t(a,du,.28,112-4*n,56,6,du*.23,mod=1.48,ratio=.5)
        else:
            d(0,.35,.77,70); d(.019,.27,.4,113); w(.002,.112,.7,480,7300,.002,39)
            w(.040,.28,.35,150,2000,.018,9,sweep=-.65); t(.076,.25,.13,174,74,7)
    elif name=="sparkling_aria":
        if not hit:
            m.voice(.0,.86,.74,349.228); m.voice(.115,.88,.22,523.251)
            w(.015,.86,.10,380,5300,.13,1.3,trem=.2)
            for n in range(9): m.bubble(.095+n*.087,.082,.12+(n%3)*.035,540+m.rng.randrange(580))
        else:
            w(.0,.28,.48,260,7300,.008,11,sweep=-.70); m.drum(.009,.23,.26,137)
            for n in range(13): m.bubble(.020+n*.027+m.rng.random()*.012,.084,.27-.012*n,395+m.rng.randrange(950))
            b(.081,.43,.19,697.9,(1,.19,.06),decay=5.8); b(.162,.36,.13,1046,(1,.12),decay=7)
    elif name=="drum_beating":
        if not hit:
            for a,amp,p in ((.0,.91,105),(.153,.52,152),(.31,.86,91)):
                d(a,.255,amp,p); b(a+.001,.104,amp*.25,507,(1,.27,.12),decay=30)
            w(.32,.33,.43,150,2160,.10,6,trem=.53,sweep=-.5)
        else:
            d(.0,.39,.92,81); w(.01,.24,.50,135,3400,.007,11)
            for n in range(7): b(.015+n*.019,.088,.40-.038*n,273+m.rng.randrange(280),(1,.56,.21),decay=40)
    elif name=="pyro_ball":
        if not hit:
            # Stony boot tap then a tightly clustered ignition; long flame follows flight.
            d(.0,.14,.56,141); b(.002,.105,.42,723,(1,.31,.17),decay=28)
            w(.049,.53,.85,130,4600,.035,4,trem=.24,sweep=-.55); t(.060,.37,.34,226,73,6,.017,mod=1.3)
            for n in range(10): w(.078+.038*n,.027,.21,2100,8500,.0012,95)
        else:
            d(0,.44,.9,66); w(.002,.40,.94,100,7200,.0045,9,sweep=-.78)
            w(.044,.46,.50,70,1700,.015,6,trem=.44,sweep=-.56)
            for n in range(10): w(.077+.037*n,.042,.29-.013*n,1600,8200,.0016,74)
    elif name=="snipe_shot":
        if not hit:
            w(.0,.112,.32,740,3900,.066,16,sweep=.9)
            w(.071,.16,.99,1000,10100,.0015,32,sweep=-.68)
            t(.070,.18,.32,1670,540,22,.003,mod=.13); w(.095,.30,.29,440,4400,.010,11)
            m.bubble(.176,.10,.13,690)
        else:
            w(.0,.155,.87,580,10100,.0012,28,sweep=-.68); d(.007,.22,.44,151)
            for n in range(7): m.bubble(.016+n*.030,.072,.22-.019*n,640+m.rng.randrange(1250))
            w(.048,.30,.25,230,3000,.018,10,sweep=-.48)
    return m.x

# Existing, CC0-only project masters from build_cc0_move_sfx.py. Guard the
# exact recordings we layer; a missing or substituted recording is an error.
MASTERS = {
    "body_slam": "b686cb1a87d382816a57c324772cb0aff345293e7b6d857d925912f245ac69ee",
    "body_slam_land": "df335a6d4dfc3d0b04b03942032eee1c3db1d61cf92713e5f85b8af7648b400b",
    "body_slam_impact": "ae5c903dec1d35cc7787a94b95090e4cd78a826475d3d61c1f46ccf6a713a996",
    "confusion_clash": "671ec3c09a1a518744aaa8bc55df24a0b9f6ceebe2112f910d86fb100f5e3168",
}
def load_masters():
    out={}
    for name,expected in MASTERS.items():
        path=BASE/"assets/audio/sfx/move_cc0"/(name+".wav")
        if hashlib.sha256(path.read_bytes()).hexdigest()!=expected:
            raise ValueError("CC0 source hash mismatch for "+name)
        with wave.open(str(path)) as f:
            if (f.getnchannels(),f.getsampwidth(),f.getframerate())!=(1,2,RATE):
                raise ValueError("Unexpected format "+name)
            raw=f.readframes(f.getnframes())
        out[name]=[a/32768. for a in struct.unpack("<"+"h"*(len(raw)//2),raw)]
    return out

def sample_into(x, pcm, offset, length, source_time, speed, gain, lowpass):
    # Always one-pass slices, not a repeating loop of somebody else's sample.
    a=1-math.exp(-TAU*lowpass/RATE); y=0.; start=round(offset*RATE)
    count=min(len(x)-start,round(RATE*length))
    for i in range(count):
        r=source_time*RATE+i*speed
        k=int(r)
        if k<0 or k+1>=len(pcm): break
        v=pcm[k]+(pcm[k+1]-pcm[k])*(r-k)
        y+=a*(v-y)
        x[start+i]+=gain*y*ease(i/(.004*RATE))*ease((count-i)/(.018*RATE))

def layer_cc0(x, bases, idx, hit):
    cast_layers=(("body_slam",.014,.16,.017,1.45,.30,4300),
                 ("body_slam",.196,.24,.045,.83,.42,3500),
                 ("confusion_clash",.160,.24,.032,.71,.12,2300),
                 ("body_slam_land",.32,.27,.012,.85,.39,1900),
                 ("body_slam",.06,.31,.026,1.36,.48,4260),
                 ("body_slam",.075,.12,.045,1.65,.26,6300))
    hit_layers=(("body_slam_impact",.0,.11,.0,1.3,.46,3400),
                ("body_slam_impact",.0,.18,.0,.77,.62,5400),
                ("confusion_clash",.04,.15,.02,1.28,.17,3290),
                ("body_slam_land",.0,.27,.006,.87,.50,2780),
                ("body_slam_land",.0,.30,.003,.74,.53,2900),
                ("body_slam_impact",.0,.14,.002,1.52,.37,4400))
    key,*params=(hit_layers if hit else cast_layers)[idx]
    sample_into(x,bases[key],*params)

CLASH_INDICES=(0,2,3,4,5)
def sustained_clash(idx):
    """Stable material with no attack transient or false impact; forward loop."""
    length=.72; overlap=.07
    m=Mix(length+overlap,7021+idx); x=m.x
    rng=m.rng; slow=0.; fast=0.
    freqs=(245,0,349,87.5,109,605)
    lows=(230,0,330,85,105,900); highs=(2900,0,3200,1600,2700,7200)
    for i in range(len(x)):
        t=i/RATE; n=rng.uniform(-1,1)
        slow+=(1-math.exp(-TAU*lows[idx]/RATE))*(n-slow)
        fast+=(1-math.exp(-TAU*highs[idx]/RATE))*(n-fast)
        f=freqs[idx]; n1=(fast-slow)*1.68
        buzz=math.sin(TAU*f*t+.4*math.sin(TAU*(4.2+idx*.2)*t))
        pulse=math.sin(TAU*(4+idx)*t)
        if idx==0: y=.30*buzz+.15*math.sin(TAU*367*t)+.37*n1
        elif idx==2: y=.37*buzz+.16*math.sin(TAU*525*t)+.47*n1
        elif idx==3: y=.31*buzz+.74*n1*(.78+.16*pulse)
        elif idx==4: y=.17*buzz+.94*n1*(.75+.17*pulse)
        else: y=.09*buzz+.89*n1*(.89+.08*pulse)
        x[i]=y
    # End-to-start crossfade into the low-amplitude zero crossing at the loop.
    cut=round(length*RATE); N=len(x)-cut
    for i in range(N):
        a=ease(i/(N-1)); x[i]=x[cut+i]*(1-a)+x[i]*a
    # master() fades the far edge; soften the attack too so a phase-offset
    # loop starts at zero rather than clicking the first time it is played.
    fade=round(RATE*.0025)
    for i in range(fade): x[i]*=ease(i/fade)
    return x[:cut]

def mark_forward_loop(path, frames):
    # Standard RIFF 'smpl' forward loop, detected by Godot's default WAV
    # importer on a clean checkout. End is inclusive in RIFF, exclusive in engine.
    b=path.read_bytes()
    data=struct.pack('<15I',0,0,round(1e9/RATE),60,0,0,0,1,0,0,0,0,frames-1,0,0)
    b+=b"smpl"+struct.pack("<I",len(data))+data
    path.write_bytes(b[:4]+struct.pack("<I",len(b)-8)+b[8:])

def master(x):
    # DC blocking, small soft saturation, fixed safety headroom, no dither/encoder variability.
    y=[]; yprev=xprev=0.
    for v in x:
        hp=v-xprev+.9978*yprev; xprev=v; yprev=hp
        y.append(math.tanh(hp*.88))
    level=(10**(-5.5/20))/max(max(abs(s) for s in y),1e-9)
    n=len(y)
    return struct.pack('<'+'h'*n,*(round(min(1.,(n-1-i)/105.)*v*level*32767) for i,v in enumerate(y)))

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,default=BASE/'assets/audio/sfx/move_cc0/starter_signature')
    ns=p.parse_args(); ns.out.mkdir(parents=True,exist_ok=True)
    bases=load_masters()
    for i,(name,cast,hit) in enumerate(CUES):
        for phase in (('cast','hit','clash') if i in CLASH_INDICES else ('cast','hit')):
            file=ns.out/(name+'_'+phase+'.wav')
            if phase=='clash':
                x=sustained_clash(i)
            else:
                x=score(name,phase=='hit',i,hit if phase=='hit' else cast)
                layer_cc0(x,bases,i,phase=='hit')
            with wave.open(str(file),'wb') as wf:
                wf.setparams((1,2,RATE,0,'NONE','not compressed'))
                wf.writeframes(master(x))
            if phase=='clash': mark_forward_loop(file,len(x))
            print(file.name,hashlib.sha256(file.read_bytes()).hexdigest()[:16])
if __name__=='__main__': main()
