"""Make the four move sound set from non-game CC0 layers and seeded synthesis.

Run from the project root: python scripts/tools/build_fang_hammer_discharge_sfx.py
Supply --out DIRECTORY to test a rebuild without touching assets.
"""
import argparse
from hashlib import sha256
from pathlib import Path
import wave
import numpy as np
from scipy.signal import butter, sosfilt
from build_cc0_move_sfx import HZ, DEFAULT_OUT, clip, clock, save, scale

# These are the checked-in CC0-only masters produced by build_cc0_move_sfx.py.
BASES = {
    "body_slam": "b686cb1a87d382816a57c324772cb0aff345293e7b6d857d925912f245ac69ee",
    "body_slam_land": "df335a6d4dfc3d0b04b03942032eee1c3db1d61cf92713e5f85b8af7648b400b",
    "body_slam_impact": "ae5c903dec1d35cc7787a94b95090e4cd78a826475d3d61c1f46ccf6a713a996",
    "confusion_clash": "671ec3c09a1a518744aaa8bc55df24a0b9f6ceebe2112f910d86fb100f5e3168",
}
TAU = np.pi * 2


def master(name):
    path = DEFAULT_OUT / (name + ".wav")
    if sha256(path.read_bytes()).hexdigest() != BASES[name]:
        raise ValueError("Expected unaltered CC0 master " + path.name)
    with wave.open(str(path)) as src:
        return np.frombuffer(src.readframes(src.getnframes()), dtype="<i2").astype(float) / 32768


def tone(f, t, phase=0):
    return np.sin((TAU/HZ) * np.cumsum(np.broadcast_to(f, t.shape)) + phase)


def hiss(rng, t, lo, hi):
    filt = butter(2, (lo, hi), "bandpass", fs=HZ, output="sos")
    return scale(sosfilt(filt, rng.standard_normal(len(t))))


def fall(t, start, decay, attack=.0007):
    local = np.maximum(t-start, 0)
    return np.exp(-local/decay) * (-np.expm1(-local/attack))


def frost(dest, air, body):
    rng = np.random.default_rng(423)
    t = clock(.74)
    air_low = clip(air, t, .96+.32*t, .055, (230, 1450))
    air_edge = clip(air, t, .58+.19*t, .053, (760, 8700))
    dust = hiss(rng, t, 4150, 9900)
    breath = (.67*air_low + .53*air_edge + .28*dust) * (.48+.78*np.exp(-10*t))
    # Thin, inharmonic whistles suggest an icy cutting edge without a bite.
    for when, pitch in [(0, 1360), (.07, 1704), (.25, 1024), (.42, 1840)]:
        breath += .095*tone(pitch*(1+.7*t), t)*fall(t, when, .12, .021)
    save(dest, "ice_fang", breath, decay=.132, drive=1.85)
    # One asymmetric clack; quieter follow-on ice shards fill the receding tail.
    t = clock(.227)
    snap = clip(body, t, 1.62, .002, (195, 4850))
    ice = .79*snap*np.exp(-19*t) + .58*hiss(rng, t, 2520, 11000)*fall(t, 0, .019)
    ice += .46*tone(142 + 265*np.exp(-110*t), t)*fall(t, .004, .033)
    for start, f, gain in [(0, 2210, .32), (.009, 3080, .24), (.029, 3860, .15),
                           (.055, 2492, .145), (.079, 4902, .102), (.12, 3563, .072)]:
        ice += gain*fall(t, start, .036)*(tone(f, t)+.53*tone(f*1.527, t))
    save(dest, "ice_fang_impact", ice, .0004, .042, 1.84)


def zen(dest, field, body):
    rng = np.random.default_rng(428)
    t = clock(.75)
    # Two partials converge on one note; neither is a projectile chirp.
    ebb = np.exp(-12*t)
    lens = clip(field, t, .78+1.2*t, band=(145, 1580))
    focus = .26*tone(334+168*ebb, t)+.23*tone(333-162*ebb, t)
    focus += .2*tone(166.5-37*ebb, t) + .075*tone(503+138*ebb, t)
    glow = 1-.17*np.cos(TAU*(9*t - 3*t*t))
    save(dest, "zen_headbutt", .48*lens + (focus*glow + .2*hiss(rng,t,450,1580))*np.exp(-1.2*t),
         .002, .19, 1.28)
    t = clock(.218)
    close = clip(body, t, .91, .003, (125, 1900))
    stop = .54*tone(85 + 165*np.exp(-61*t), t)*fall(t, 0, .061)
    stop += .2*tone(497+46*np.exp(-36*t), t)*fall(t, .006, .056)
    stop += .12*tone(741, t)*fall(t, .008, .045)
    save(dest, "zen_headbutt_impact", .76*close*np.exp(-15*t)+stop, .0006, .058, 1.8)


def stone(dest, rock, body):
    rng = np.random.default_rng(457)
    t = clock(.783)
    rumble = clip(rock, t, .84-.19*t, .01, (62, 470))
    scrape = hiss(rng, t, 225, 2680)
    grit = .28 + .15*np.sin(TAU*(14*t + 6*t*t))
    for point in rng.uniform(0, .72, 65):
        grit += rng.uniform(.25, .9)*fall(t, point, rng.uniform(.002, .012))
    save(dest, "head_smash", .76*rumble + .76*scrape*grit + .29*hiss(rng,t,74,211), .001, .15, 1.26)
    t = clock(.245)
    plate = clip(rock, t, .71, .001, (67, 4750))
    stone_hit = .85*plate + .7*tone(52+187*np.exp(-68*t), t)*fall(t, 0, .078)
    crackle = hiss(rng, t, 890, 5300)
    for point, v in [(0, .91), (.018, .78), (.044, .52), (.079, .35), (.14, .15)]:
        stone_hit += v*crackle*fall(t, point, .023)
    save(dest, "head_smash_impact", stone_hit, .0007, .052, 1.38)
    t = clock(.215)
    # Triggered at HP loss. Invert the contour of the hit, darting back up in pitch.
    jerk = clip(body, t, 1.09, band=(85, 4100))
    bounce = tone(270-173*np.exp(-22*t), t) + .5*tone(405-259*np.exp(-19*t), t)
    save(dest, "head_smash_recoil", .47*jerk + .52*bounce*fall(t, .035, .074), .0007, .039, 1.21)


def charge(dest, field):
    rng = np.random.default_rng(435)
    t = clock(.246)
    arc = clip(field, t, .41+3.1*t, .009, (340, 3500))
    hz = 178 + 221*(t/.246)**2
    rise = tone(hz, t, 1.13*tone(hz*2.2,t))
    fizz = hiss(rng,t,2850,7400)
    save(dest, "discharge", .38*arc + (.34*rise+.27*fizz)*(.61+1.8*t), .001, .014, 1.32)
    t = clock(.386)
    # A single broadband onset. The off-grid little branches only decay.
    bolt = .57*tone(82 + 558*np.exp(-65*t), t)*fall(t, 0, .071)
    static = hiss(rng, t, 750, 8600)
    bolt += .96*static*fall(t, 0, .056)
    for n in range(20):
        point = rng.uniform(.001, .245)
        rate = rng.uniform(320, 2200)
        arc = tone(rate, t, 2.1*tone(rate*1.712, t)) + 1.37*static
        bolt += .29*arc*fall(t,point,rng.uniform(.004, .021))*np.exp(-6*point)
    save(dest, "discharge_pulse", bolt, .0006, .074, 1.67)
    t = clock(.148)
    buzz = hiss(rng, t, 840, 5300) + .4*tone(172 + 150*np.exp(-40*t), t)
    save(dest, "discharge_impact", buzz*fall(t,0,.043)+.23*hiss(rng,t,1500,4600)*fall(t,.022,.029),
         .0008, .035, 1.5)


def build(dest):
    dest.mkdir(parents=True, exist_ok=True)
    air, rock, body, field = (master(key) for key in BASES)
    frost(dest, air, body)
    zen(dest, field, body)
    stone(dest, rock, body)
    charge(dest, field)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", type=Path, default=DEFAULT_OUT)
    build(ap.parse_args().out)
