"""Bake the five ranged moves. Offline: Python 3, NumPy and SciPy; see docs/celestial_water_audio.md."""
import argparse
from hashlib import sha256
from pathlib import Path
import wave
import numpy as np
from build_cc0_move_sfx import HZ, DEFAULT_OUT, clip, clock, save
from build_fang_hammer_discharge_sfx import TAU, fall, hiss, master, tone


def ocean():
    # Unaltered timing, downmixed to PCM mono from transitking's CC0 Wavesound cut 01.
    path = Path(__file__).with_name("cc0_sources") / "transitking_wave01_mono.wav"
    if sha256(path.read_bytes()).hexdigest() != "a9d762c018d7df77acec1b62c2a62e8584e1f9990a4cbae3452f768b34aa858d":
        raise ValueError("Expected the CC0 Water Waves mono master")
    with wave.open(str(path)) as src:
        return np.frombuffer(src.readframes(src.getnframes()), dtype="<i2").astype(float) / 32768


def flight(dest, key, bed, attack):
    # Flight and clash use the same bed. Never put the launch transient in a clash loop.
    save(dest, key + "_release", bed + attack, .001, .11, 1.34)
    bed = bed[int(.098 * HZ):-int(.112 * HZ)].copy()
    n = round(.092 * HZ)
    angle = np.linspace(0, np.pi / 2, n)
    bed[:n] = bed[-n:] * np.cos(angle) + bed[:n] * np.sin(angle)
    save(dest, key + "_clash", bed[:-n], .0002, .0002, 1.08)


def bell(t, start, f, decay, attack=.002):
    # Inharmonic partials decay faster than the body of the note.
    return (tone(f, t) + .48*tone(2.39*f, t)*fall(t, start, decay*.64)
            + .21*tone(3.88*f, t)*fall(t, start, decay*.31)) * fall(t, start, decay, attack)


def solar(dest, field, air, thump):
    rng = np.random.default_rng(76)
    t = clock(.466)
    # First press: a spiral of absorbed sparks converges on E. Ends with no firing transient.
    rise = 174 * 2 ** (2*(t/.46)**1.6)
    focus = clip(field, t, .23 + .87*t, band=(165, 3500))
    charge = .27*focus + (.27*tone(rise, t)+.13*tone(rise*1.5, t))*(.47+1.42*t)
    for when, freq in [(0, 330), (.103, 494), (.19, 659), (.26, 831), (.315, 988), (.357, 1318)]:
        charge += .21*bell(t, when, freq, .087, .006)
    save(dest, "solar_beam_charge", charge + .18*hiss(rng,t,1000,4200)*(.12+4*t*t), .002, .038, 1.25)
    # Stored or sunny: a short snap into focus, not a second absorption.
    t = clock(.193)
    lock = clip(field, t, 1.02, band=(160, 2600))
    save(dest, "solar_beam", .46*lock + .32*bell(t, 0, 659, .105) + .17*tone(320+1024*t,t), .001, .025)
    t = clock(.816)
    sun = clip(air, t, .54, .06, (112, 3500))
    core = 154 + 47*np.exp(-16*t) + 1.6*np.sin(TAU*14*t)
    blaze = .43*sun + .39*hiss(rng,t,138,920) + .17*hiss(rng,t,1760,6380)
    blaze += (.26*tone(core,t,.93*tone(core*2,t))+.18*tone(core*1.501,t))*(.84+.13*np.cos(TAU*21*t))
    launch = .66*tone(83+566*np.exp(-48*t),t)*fall(t,0,.044)
    launch += .44*clip(field,t,1.95,band=(270,6200))*np.exp(-9*t)
    flight(dest, "solar_beam", blaze, launch)
    t = clock(.258)
    hit = .69*clip(thump,t,.87,band=(70,1820)) + .63*tone(68+205*np.exp(-74*t),t)*fall(t,0,.083)
    hit += .61*hiss(rng,t,650,5860)*fall(t,0,.076) + .18*bell(t,.037,988,.081)
    save(dest, "solar_beam_impact", hit, .0006, .06, 1.39)


def aurora(dest, field, air, thump):
    rng = np.random.default_rng(62)
    t = clock(.218)
    glass = clip(field,t,1.11,band=(690,3360))
    save(dest, "aurora_beam", .39*glass + .29*bell(t,0,906,.13) + .18*bell(t,.073,1360,.08), .001, .024)
    t = clock(.815)
    edge = clip(air,t,.53,.062,(1310,8800))
    # One continuous glissando; slow beats and rotating harmonics simulate refraction.
    shimmer = .33*edge + .29*hiss(rng,t,2590,7830)
    for i, base in enumerate([603, 905, 1206, 1810]):
        phase = TAU*(2.38*t+i*.25)
        bend = .94+.36*t+.046*np.sin(phase)
        shimmer += (.15-.02*i)*tone(base*bend,t)*(.67+.33*np.cos(phase))
    launch = .34*clip(field,t,1.78,band=(620,5600)) + .29*bell(t,0,1809,.049)
    flight(dest, "aurora_beam", shimmer, launch)
    t = clock(.235)
    hit = .54*clip(thump,t,1.72,band=(190,3980)) + .47*hiss(rng,t,3140,9230)*fall(t,0,.042)
    for i, f in enumerate([1810, 1206, 906, 603]):
        hit += (.26-i*.027)*bell(t,.019*i,f,.064)
    save(dest, "aurora_beam_impact", hit, .0004, .051)


def moon(dest, field, air, thump):
    rng = np.random.default_rng(585)
    t = clock(.222)
    ascent = clip(field,t,1.04,.008,(155,2230))[::-1]
    save(dest, "moonblast", .36*ascent + .29*bell(t,0,587,.17) + .15*bell(t,.052,880,.141), .003, .04, 1.12)
    t = clock(.82)
    breath = .31*clip(air,t,.51,.064,(272,3430)) + .32*hiss(rng,t,530,2850)
    # Overlapping detuned fifths with a slow swell: no gaps or repeated shot attacks.
    choir = np.zeros_like(t)
    for pitch, gain in [(220,.105),(293.67,.139),(439.5,.113),(441,.087),(587,.067),(880,.053)]:
        choir += gain*tone(pitch*(1-.047*np.exp(-16*t)), t, .23*np.sin(TAU*4.86*t))
    beam = breath + choir*(.81+.19*np.cos(TAU*3.37*t)) + .096*hiss(rng,t,3250,5610)
    flight(dest, "moonblast", beam, .25*clip(field,t,1.12,band=(175,2520)) + .12*bell(t,0,1174,.101))
    t = clock(.312)
    ring = .37*clip(thump,t,.83,band=(90,1150)) + .28*tone(127+95*np.exp(-55*t),t)*fall(t,0,.054)
    ring += .28*bell(t,.006,880,.092,.008)+.16*bell(t,.028,1320,.107,.011)
    save(dest, "moonblast_impact", ring, .001, .079, 1.09)


def bubbles(t, rng, pitch):
    # Brief upward resonances as the air pockets collapse. Use small overlapping grains.
    out = np.zeros_like(t)
    for _ in range(round(90*t[-1])):
        i = rng.integers(0, len(t))
        part = out[i:i+round(.055*HZ)]
        local = t[:len(part)]
        f = pitch*rng.uniform(.6, 2.6)*(1+.64*(-np.expm1(-local/.013)))
        part += rng.uniform(.025,.133)*tone(f,local)*fall(local,0,rng.uniform(.004,.015))
    return out


def waters(dest, sea, low, thump, muddy):
    key = "muddy_water" if muddy else "water_spout"
    rng = np.random.default_rng(330 if muddy else 323)
    t = clock(.36 if muddy else .222)
    wake = clip(sea,t,1.35 if muddy else 2.13,.018,(118,4620))[::-1]
    onset = .55*wake + bubbles(t,rng,226 if muddy else 518) + .25*hiss(rng,t,96,388)
    save(dest, key, onset*(.52+.66*t/t[-1]), .002, .026, 1.31)
    t = clock(1.20 if muddy else .827)
    if muddy:
        # Slow, heavy crests at the timing of Surf. The third layer is sediment, not a hit.
        swash = clip(sea,t,.48,.015,(139,3650)) + .54*clip(sea,t,.59,.064,(495,6100))
        crest = .72+.16*np.cos(TAU*3.18*t)+.10*np.cos(TAU*6.5*t)
        flow = (.73*swash + .58*hiss(rng,t,63,286) + .34*hiss(rng,t,350,1301))*crest
        launch = .62*clip(low,t,.83,.046,(51,402))
        pulse = 217
    else:
        jet = clip(sea,t,.72,.023,(240,7300)) + .55*clip(sea,t,1.05,.13,(1110,9620))
        flow = .52*jet + .49*hiss(rng,t,89,585) + .27*hiss(rng,t,1300,7500)
        flow += .18*tone(87+12*np.sin(TAU*7*t),t)*(.75+.25*np.cos(TAU*13*t))
        launch = .82*clip(sea,t,1.65,.022,(125,6110))*np.exp(-6*t)
        launch += .37*tone(82+146*np.exp(-43*t),t)*fall(t,0,.09)
        pulse = 694
    flight(dest, key, flow+bubbles(t,rng,pulse), launch)
    t = clock(.326 if muddy else .278)
    hit = .65*clip(thump,t,.77 if muddy else 1.17,band=(75,2400))
    hit += .94*clip(sea,t,.73 if muddy else 1.42,.183,(175,3300 if muddy else 9500))*np.exp(-5*t)
    hit += .48*tone((62 if muddy else 101)+201*np.exp(-74*t),t)*fall(t,0,.076)
    hit += (1.41*bubbles(t,rng,pulse) + .35*hiss(rng,t,352,1559 if muddy else 6750))*np.exp(-6*t)
    save(dest, key + "_impact", hit, .0006, .068, 1.41)


def build(dest):
    dest.mkdir(parents=True, exist_ok=True)
    field, air, low, thump = map(master, ["confusion_clash", "body_slam", "body_slam_land", "body_slam_impact"])
    for render in [solar, aurora, moon]:
        render(dest, field, air, thump)
    sea = ocean()
    for muddy in [False, True]:
        waters(dest, sea, low, thump, muddy)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    build(parser.parse_args().out)
