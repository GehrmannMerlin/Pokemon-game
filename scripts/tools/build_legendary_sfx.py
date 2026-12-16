"""Render the 15 legendary cues offline. See docs/legendary_audio.md for provenance."""
import argparse
from pathlib import Path
import numpy as np
from build_cc0_move_sfx import DEFAULT_OUT, clip, clock, save
from build_fang_hammer_discharge_sfx import TAU, fall, hiss, master, tone
from build_celestial_water_sfx import bell, bubbles, flight, ocean


def judgment(dest, field, air, thump):
    rng = np.random.default_rng(449)
    t = clock(.55)
    # Cathedral bell. Slightly sharp upper partials and a lower, slower hum.
    chime = .18*tone(164.81,t)*fall(t,0,.52,.026) + .30*bell(t,0,329.63,.49)
    chime += .21*bell(t,0,490.2,.28) + .10*bell(t,.008,1001,.22)
    stars = .26*clip(field,t,.46,.007,(410,3020))[::-1]
    for onset, f in zip([.098,.183,.255,.316,.369,.414,.451,.486],
                        [659,831,988,1319,1661,1976,2217,2637]):
        stars += .10*bell(t,onset,f,.070,.005)
    save(dest, "judgment", chime+stars+.18*hiss(rng,t,950,4350)*fall(t,0,.036),
         .001,.030,1.08)
    # Falling shards are one roughly 23-tick event, not a repeated damage hit.
    t = clock(.424)
    rain = .47*clip(air,t,1.03,.065,(130,4500)) + .31*hiss(rng,t,440,2240)
    for idx in range(12):
        start = .021*idx
        pitch = rng.uniform(1000,2360)*np.exp(-5.8*np.maximum(t-start,0))
        rain += rng.uniform(.056,.11)*tone(pitch,t)*fall(t,start,.080,.009)
    core = 132+430*np.exp(-9*t)
    drop = .37*tone(core,t,.70*tone(2*core,t)) + .21*tone(1.51*core,t)
    save(dest,"judgment_release",rain*(.74+t)+drop*(.73+t),.002,.050,1.34)
    t = clock(.53)
    hit = .71*clip(thump,t,.71,band=(87,3030)) + .47*tone(69+217*np.exp(-48*t),t)*fall(t,0,.11)
    hit += .40*hiss(rng,t,1940,8400)*fall(t,0,.068) + .27*bell(t,.019,659,.23,.011)
    for start in np.sort(rng.uniform(.028,.295,26)):
        hit += .12*bell(t,start,rng.uniform(1710,4510),.035)*np.exp(-3.75*start)
    save(dest,"judgment_impact",hit,.00045,.117,1.45)


def origin(dest, sea, low, thump):
    rng = np.random.default_rng(618)
    t = clock(.46)
    suction = clip(sea,t,1.39,.072,(88,1390))[::-1]
    keel = 72+89*(t/.46)**2
    sonar = tone(keel,t,.84*tone(1.99*keel,t)) + .54*tone(1.5*keel,t)
    focus = .67*suction + .21*sonar + .35*hiss(rng,t,59,295) + 1.10*bubbles(t,rng,296)
    save(dest,"origin_pulse",focus*(.64+.66*t/.46),.003,.026,1.38)
    t = clock(.961)
    wash = .51*clip(sea,t,1.24,.12,(96,6500)) + .36*clip(sea,t,.81,.39,(380,7250))
    wake = (.29*hiss(rng,t,58,310) + .17*hiss(rng,t,611,3290) + .62*bubbles(t,rng,482))
    pressure = .21*tone(110+9*np.sin(TAU*5*t),t,.68*tone(219,t))
    # Five interleaved fronts aligned across the first 56 ms of the launch.
    jets = .65*clip(low,t,.87,.018,(62,510))
    for i, f in enumerate([791,524,350,587,988]):
        local = np.maximum(0,t-.014*i)
        jets += .22*tone(f*(.37+1.62*np.exp(-24*local)),t)*fall(t,.014*i,.073,.002)
        jets += .28*hiss(rng,t,1430,6730)*fall(t,.014*i,.038,.003)
    flight(dest,"origin_pulse",wash+wake+pressure,jets)
    t = clock(.478)
    crown = .78*clip(sea,t,1.48,.12,(187,8100)) + .71*clip(thump,t,.92,band=(86,1550))
    crown += .64*tone(67+152*np.exp(-80*t),t)*fall(t,0,.084) + 1.18*bubbles(t,rng,694)
    crown += .42*hiss(rng,t,600,9300)*fall(t,.035,.089,.020)
    save(dest,"origin_pulse_impact",crown*np.exp(-2.2*t),.0007,.079,1.44)


def throat(t, f0):
    # Layer an unstable fundamental with noisy throat formants. Aim for a
    # rough, breath-driven growl, not a smooth falling electronic whistle.
    rng = np.random.default_rng(483)
    f = f0*(1+.13*hiss(rng,t,12,58)+.018*tone(26,t))
    noise = hiss(rng,t,58,348)
    fold = tone(f,t,1.24*noise) + .44*tone(f*.496,t,.49*noise)
    grit = (.34*fold + .54*hiss(rng,t,87,568))*(.79+.33*tone(31,t))
    for harmonic in range(2,19):
        h = harmonic*f
        strength = .103*np.exp(-((h-493+105*np.sin(13*t))/158)**2)
        strength += .046*np.exp(-((h-1260-188*np.sin(9*t))/241)**2)
        grit += strength*tone(h,t,.7*noise + .66*np.sin(TAU*27*t+harmonic*2.4))
    breath = .41*hiss(rng,t,549,1081) + .26*hiss(rng,t,1476,2841)
    return grit + .64*breath*(1+.55*fold) + .16*tone(f,t,.43*noise)


def roar(dest, field, low, thump):
    rng = np.random.default_rng(459)
    t = clock(.60)
    stone = clip(low,t,.86,.03,(62,676))[::-1]
    focus = clip(field,t,.373,.017,(179,2870))[::-1]
    preload = .44*stone + .35*focus + .16*throat(t,63+62*t)
    ticks = hiss(rng,t,1200,6350)
    for i,start in enumerate([.0,.143,.267,.363,.438,.49,.53]):
        preload += (.70*ticks+.16*tone(724+220*(i%2),t))*fall(t,start,.011)
    save(dest,"roar_of_time",preload,.001,.038,1.70)
    t = clock(1.01)
    pitch = 64 + 47*np.exp(-5*t) + 21*np.sin(TAU*2.3*t)*np.exp(-1.9*t) + 3*np.sin(TAU*31*t)
    body = .88*throat(t,pitch)
    body += .38*hiss(rng,t,88,1790)*(.64+.22*tone(pitch,t)) + .23*hiss(rng,t,1730,5300)
    body += .23*clip(low,t,.49,.029,(51,692))
    first = .32*tone(59+173*np.exp(-51*t),t)*fall(t,0,.079)
    # A missing beat just after the envelope opens. Never mute unrelated SFX.
    notch = 1-.991*np.exp(-((t-.224)/.040)**6)
    flight(dest,"roar_of_time",body,first + body*(notch-1))
    t = clock(.51)
    impact = .78*clip(thump,t,.73,band=(69,2400)) + .58*tone(62+224*np.exp(-51*t),t)*fall(t,0,.087)
    impact += .52*hiss(rng,t,350,4190)*fall(t,0,.072)
    cut = 1-.995*np.exp(-((t-.160)/.053)**8)
    echo = .39*throat(t,78-25*t)*fall(t,.224,.14,.012) + .071*bell(t,.228,376,.094)
    save(dest,"roar_of_time_impact",impact*cut + echo,.0006,.094,1.51)


def rend(dest, field, air, thump):
    rng = np.random.default_rng(460)
    t = clock(.40)
    # Beat together, then abruptly pull apart as the crack opens.
    ring = .19*tone(636+241*t,t) + .20*tone(829-240*t,t)
    shear = clip(field,t,.61,.006,(279,4020))[::-1]
    fan = clip(air,t,1.01,.051,(950,6200))[::-1]
    save(dest,"spacial_rend",(.77+t)*(ring+.30*shear+.47*fan),.002,.029,1.18)
    t = clock(.855)
    wake = .22*clip(air,t,.53,.071,(720,7250)) + .14*hiss(rng,t,3170,8480)
    wake += .093*tone(357+57*np.sin(29*t),t,1.2*tone(1008,t))+.091*tone(676+97*t,t)
    tearing = hiss(rng,t,1770,12300)
    flecks = np.zeros_like(t)
    for start in np.sort(rng.uniform(0,.266,61)):
        flecks += rng.uniform(.11,.43)*fall(t,start,.0041,.00024)
    whip = tone(281+1785*np.exp(-25*t),t)
    split = .62*clip(thump,t,1.60,.005,(484,7020))
    split += .38*whip*fall(t,0,.072) + tearing*(.74*fall(t,0,.022) + flecks)
    split += .27*tone(103+937*np.exp(-61*t),t)*fall(t,0,.062)
    flight(dest,"spacial_rend",wake,split)
    t = clock(.373)
    close = .72*clip(thump,t,1.23,.004,(100,5930)) + .37*hiss(rng,t,3210,9870)*fall(t,0,.041)
    close += .31*tone(94+231*np.exp(-75*t),t)*fall(t,0,.071)
    close += .18*bell(t,.026,1481,.080) + .135*bell(t,.047,2160,.059)
    save(dest,"spacial_rend_impact",close,.0004,.076,1.27)


def build(dest):
    dest.mkdir(parents=True,exist_ok=True)
    field, air, low, thump = map(master, ["confusion_clash","body_slam","body_slam_land","body_slam_impact"])
    judgment(dest, field, air, thump)
    origin(dest, ocean(), low, thump)
    roar(dest, field, low, thump)
    rend(dest, field, air, thump)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out",type=Path,default=DEFAULT_OUT)
    build(parser.parse_args().out)
