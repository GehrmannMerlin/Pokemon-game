"""Offline rebuild of four dedicated attack SFX sets from vetted project CC0 layers."""
import argparse
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

from build_cc0_move_sfx import DEFAULT_OUT, HZ, clip, clock, save, scale
from build_fang_hammer_discharge_sfx import fall, hiss, master, tone

TAU = 2 * np.pi


def delay(x, seconds, level):
    n = round(seconds * HZ)
    return np.concatenate([np.zeros(n), level * x[:-n]])


def voice_resonance(raw, lo, hi):
    return scale(sosfilt(butter(2, (lo, hi), "bandpass", fs=HZ, output="sos"), raw))


def make(out):
    field, air, rock, body = map(master, ("confusion_clash", "body_slam",
                                         "body_slam_land", "body_slam_impact"))

    # Filter a pulse-rich glottal source through broad, drifting throat formants.
    # Its irregular low rumble and short stereo-free slap make it read as a roar,
    # not the tight electronic buzzing of an insect move.
    rng = np.random.default_rng(304)
    t = clock(1.035)
    jitter = tone(5.1+1.4*t,t) + .23*tone(8.17,t)
    f0 = 86 + 43*np.exp(-8*t) + 9*jitter - 7*t
    phase = (TAU/HZ) * np.cumsum(f0)
    folds = sum(np.sin(i*phase + .09*i*jitter) / i**.75 for i in range(1, 25))
    throat = .65*voice_resonance(folds,120,425) + .33*voice_resonance(folds,590,1020)
    throat += .15*voice_resonance(folds,1120,2380)
    grit = .34*hiss(rng,t,130,1910) + .19*clip(air,t,.78,.087,(180,2300))
    bark = (throat+grit) * (fall(t,0,.18,.027)+.46*fall(t,.104,.18,.034))
    sound = bark + delay(bark,.117,.27) + delay(bark,.274,.19) + delay(bark,.425,.09)
    save(out,"hyper_voice_release",sound,.005,.184,1.72)
    t = clock(.286)
    pop = .53*clip(body,t,1.15,band=(85,2820))*fall(t,0,.084)
    boom = tone(57+131*np.exp(-44*t),t)*fall(t,0,.067)+.27*hiss(rng,t,440,2780)*fall(t,0,.044)
    save(out,"hyper_voice_hit",pop + .58*boom + delay(pop,.064,.29),.001,.077)

    rng = np.random.default_rng(534)
    t = clock(.317)
    swipe = .58*clip(air,t,1.60+1.2*t,.031,(240,7800))*fall(t,0,.088)
    water = .40*hiss(rng,t,340,6100)*fall(t,0,.058,.009)
    for at, freq, vol in [(0,630,.34),(.039,1010,.25),(.092,1360,.16)]:
        water += vol*tone(freq+400*(1-np.exp(-10*t)),t)*fall(t,at,.029,.004)
    save(out,"razor_shell_release",swipe+water,.002,.071)
    t = clock(.254)
    pearl = .48*tone(1530-225*np.exp(-22*t),t)*fall(t,0,.082)
    pearl += .26*tone(2478,t)*fall(t,.014,.069)
    slice_ = .48*clip(body,t,1.43,band=(150,6500))*fall(t,0,.071)
    slice_ += .31*hiss(rng,t,1470,10500)*fall(t,0,.036)
    save(out,"razor_shell_hit",pearl+slice_,.001,.073,1.42)

    rng = np.random.default_rng(143)
    t = clock(.634)
    feathers = hiss(rng,t,760,7900) * sum(g*fall(t,w,d,.018) for g,w,d in [(1,0,.046),(.68,.083,.037),(.51,.174,.028)])
    rising = tone(341+303*t+292*t*t,t)*fall(t,0,.19,.025)
    rising += .37*tone(659+480*t,t,.24*tone(12,t))*fall(t,.082,.144,.012)
    save(out,"sky_attack_charge",.45*feathers+.42*rising+.30*clip(air,t,.79,.067,(190,4200)),.004,.11)
    t = clock(.469)
    wind = .52*clip(air,t,1.24+.94*t,.014,(210,7100))
    ray = .44*tone(1064-617*t,t)*fall(t,0,.113,.008)
    ray += .23*tone(1597-749*t,t)*fall(t,.034,.075)
    save(out,"sky_attack_release",wind+ray+.34*hiss(rng,t,810,8560)*fall(t,.015,.104,.008),.002,.079)
    t = clock(.356)
    wash = .59*clip(body,t,1.40,band=(85,5100))*fall(t,0,.094)
    force = .60*tone(68+223*np.exp(-58*t),t)*fall(t,0,.07)
    light = .45*tone(1447,t)*fall(t,0,.081)+.34*tone(2169,t)*fall(t,.020,.072)
    light += .29*hiss(rng,t,1400,8500)*fall(t,.031,.066)
    save(out,"sky_attack_hit",wash+force+light,.001,.061)
    t = clock(.174)
    save(out,"sky_attack_flinch",.45*tone(713-275*t,t)*fall(t,0,.042)
         +.35*tone(1213,t)*fall(t,.022,.024)+.28*hiss(rng,t,1800,6300)*fall(t,0,.021),.004,.048)

    rng = np.random.default_rng(528)
    t = clock(.574)
    grit = hiss(rng,t,820,8560)
    crackle = sum(rng.uniform(.19,.51)*fall(t,w,rng.uniform(.005,.024)) for w in rng.uniform(0,.44,22))
    zap = tone(128+176*t+35*tone(28-16*t,t),t,.53*tone(410,t))*fall(t,0,.209,.006)
    air_dash = .41*clip(field,t,1.11+.46*t,.01,(190,4490)) + .39 * clip(air,t,1.31,.021,(173,3670))
    save(out,"wild_charge_release",air_dash+.32*zap+grit*crackle,.002,.103,1.39)
    t = clock(.325)
    flash = tone(83+252*np.exp(-44*t),t,.47*tone(139,t))*fall(t,0,.068)
    branches = hiss(rng,t,1150,9100)*(.43*fall(t,0,.052)+.36*fall(t,.042,.03)+.22*fall(t,.097,.037))
    save(out,"wild_charge_hit",.62*flash+branches+.53*clip(body,t,1.27,band=(97,4600))*fall(t,0,.094),.001,.074,1.49)
    t = clock(.229)
    rebound = .50*tone(379-221*(1-np.exp(-32*t)),t,.48*tone(351,t))*fall(t,0,.073)
    save(out,"wild_charge_recoil",rebound+.43*clip(rock,t,1.34,band=(85,1910))*fall(t,.008,.064)
         +.26*hiss(rng,t,1380,6700)*fall(t,.014,.039),.002,.060)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--out", type=Path, default=DEFAULT_OUT)
    out = cli.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    make(out)
