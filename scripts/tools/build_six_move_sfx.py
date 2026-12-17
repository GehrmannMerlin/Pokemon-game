"""Offline rebuild of six event-based battle sound sets from verified CC0 masters."""
import argparse
from pathlib import Path

import numpy as np

from build_cc0_move_sfx import DEFAULT_OUT, clip, clock, save
from build_fang_hammer_discharge_sfx import fall, hiss, master, tone

TAU = 2.0 * np.pi


def build(out):
    # The loader hard-checks all project master hashes before using any samples.
    field, air, stone, body = map(master, ("confusion_clash", "body_slam",
                                         "body_slam_land", "body_slam_impact"))
    rng = np.random.default_rng(326)
    t = clock(.996)
    undulation = tone(7 + 12 * t, t)
    fundamental = 224 + 107 * t + 32 * undulation
    ray = .42 * tone(fundamental, t) + .24 * tone(2.23 * fundamental, t, .6 * undulation)
    ray += .28 * clip(field, t, .72 + .23*t, .02, (170, 2850))
    save(out, "extrasensory_release", ray * (.79 + .21 * undulation), .009, .19, 1.18)
    t = clock(.585)
    two_sides = tone(255 + 136*t + 54*tone(8+8*t,t),t) - .59*tone(376 + 147*t,t)
    glass = .43*tone(818+115*t,t)*fall(t,0,.13) + .43*tone(1200+242*t,t)*fall(t,.046,.12)
    save(out, "extrasensory_hit", .32*two_sides*np.exp(-2.6*t) + glass
         + .17*clip(field,t,1.29,band=(980,4420))*fall(t,0,.16), .004, .154)
    t = clock(.265)
    falling = tone(136+615*np.exp(-24*t),t)*fall(t,0,.072,.003)
    save(out, "extrasensory_land", .46*falling + .48*clip(body,t,.95,band=(95,2050))*fall(t,.043,.069)
         + .24*hiss(rng,t,750,3600)*fall(t,.06,.03), .002, .06)

    rng = np.random.default_rng(566)
    t = clock(.422)
    suction = .52*clip(air,t,1.14,band=(250,2520))[::-1] * (.2+.8*np.sin(np.pi*t/.422)**2)
    suck = .49*tone(66+282*np.exp(-9*t),t)*fall(t,0,.145,.009)
    shut = .43*clip(body,t,1.35,band=(100,3700))*fall(t,.245,.029)
    save(out,"phantom_force_enter",suction+suck+shut,.003,.085,1.47)
    t = clock(.381)
    slash = .53*clip(air,t,1.25+2.5*t,.019,(170,7550))
    tear = .55*tone(68+674*(1-np.exp(-19*t)),t,1.2*tone(94,t))*fall(t,0,.071)
    save(out,"phantom_force_exit",slash+tear+.29*hiss(rng,t,1200,6500)*fall(t,.052,.044),.001,.062)
    t = clock(.247)
    save(out,"phantom_force_hit",.58*clip(body,t,1.42,band=(160,5650))*fall(t,0,.06)
         + .43*tone(82+231*np.exp(-58*t),t)*fall(t,0,.092)
         + .33*hiss(rng,t,2100,8300)*fall(t,.012,.035),.001,.051)

    rng = np.random.default_rng(413)
    t = clock(.677)
    drive = .62*clip(air,t,.71 + 1.62*t,.016,(155,4900))
    wings = .46*clip(air,t,1.36+.21*t,.047,(355,8530))
    wings *= .54 + .46*np.sin(TAU*(5.4*t+1.8*t*t))**2
    jet = .17*tone(741+427*np.sin(np.pi*t/.677),t)*fall(t,0,.14,.021)
    save(out,"brave_bird_release",drive+wings+jet,.003,.11)
    t = clock(.29)
    save(out,"brave_bird_hit",.60*clip(body,t,1.36,band=(130,3150))*np.exp(-10*t)
         + .39*tone(92+272*np.exp(-92*t),t)*fall(t,0,.046)
         + hiss(rng,t,1300,8200)*(.42*fall(t,0,.04)+.36*fall(t,.055,.032)+.27*fall(t,.13,.029)),.001,.064)
    t = clock(.245)
    save(out,"brave_bird_recoil",.44*clip(air,t,1.8,.009,(540,6800))
         +.62*tone(110+156*np.exp(-38*t),t)*fall(t,.013,.047)
         +.21*hiss(rng,t,2100,6700)*fall(t,0,.057,.007),.001,.056)

    rng = np.random.default_rng(223)
    t = clock(.465)
    scrape = .59*clip(air,t,1.15+1.7*t,.01,(207,5400))
    heel = .62*clip(stone,t,1.56,band=(130,2490))*fall(t,0,.053)
    save(out,"dynamic_punch_release",scrape+heel+.17*hiss(rng,t,670,4900)*np.exp(-5*t),.001,.069)
    t = clock(.445)
    explosive = .61*clip(stone,t,1.32-.48*t,band=(50,5600))*np.exp(-6*t)
    transient = .68*clip(body,t,.88,band=(90,6700))*fall(t,0,.064)
    sub = .89*tone(49+179*np.exp(-58*t),t)*fall(t,0,.138)
    grit = hiss(rng,t,1250,8400)
    save(out,"dynamic_punch_hit",explosive+transient+sub
         + grit*(.41*fall(t,0,.072)+.29*fall(t,.065,.041)+.14*fall(t,.145,.033)),.0007,.087,1.65)

    rng = np.random.default_rng(441)
    t = clock(.589)
    wet_mod = tone(17-11*t,t)
    wet = .42*tone(138+76*np.exp(-12*t)+28*wet_mod,t,.63*tone(53,t))
    breath = .45*clip(field,t,1.26-.50*t,.021,(200,2450)) + .21*hiss(rng,t,530,4700)
    tin = sum(.16*tone(f,t,.58*tone(1.42*f,t))*fall(t,w,.025) for f,w in [(1012,0),(1380,.08),(754,.16),(1740,.26)])
    save(out,"gunk_shot_release",(wet+breath)*np.exp(-1.8*t)+tin,.003,.102)
    t = clock(.31)
    splash = .65*clip(body,t,1.03,band=(92,4800))*fall(t,0,.089)
    splat = .55*tone(97+183*np.exp(-61*t),t,.38*tone(53,t))*fall(t,0,.061)
    ricochet = sum(.32*tone(f,t,.5*tone(f*1.59,t))*fall(t,w,.018) for f,w in [(1323,.016),(760,.065),(1632,.102),(906,.176)])
    save(out,"gunk_shot_hit",splash+splat+ricochet+.23*hiss(rng,t,650,5700)*fall(t,0,.088),.001,.069)

    rng = np.random.default_rng(463)
    t = clock(.737)
    rumble = .41*clip(stone,t,.84+.24*t,band=(42,820))
    flame = .52*clip(air,t,1.17+.5*t,.013,(260,5100))
    orbit = 13*t + 4*t*t
    heat = .24*hiss(rng,t,490,6400)*(.58+.42*np.sin(TAU*orbit))
    save(out,"magma_storm_release",rumble+flame+heat+.13*tone(112+58*t,t),.004,.116)
    t = clock(.362)
    save(out,"magma_storm_hit",.61*clip(stone,t,1.24,band=(50,4950))*fall(t,0,.126)
         +.65*tone(55+221*np.exp(-48*t),t)*fall(t,0,.119)
         +.41*hiss(rng,t,870,6900)*fall(t,.013,.071),.001,.07)
    t = clock(.555)
    fire = .42*clip(air,t,.9+.38*t,.003,(100,3380)) + .28*hiss(rng,t,350,4760)
    embers = .19*tone(123+19*tone(7,t),t) + .16*tone(165-12*tone(11,t),t)
    save(out,"magma_storm_bind",(fire+embers)*np.exp(-2.4*t),.006,.146)
    t = clock(.322)
    save(out,"magma_storm_tick",.47*tone(73+133*np.exp(-25*t),t)*fall(t,0,.127)
         +.44*clip(stone,t,1.45,band=(60,2600))*fall(t,0,.085)
         +.26*hiss(rng,t,1100,6300)*fall(t,.044,.058),.003,.081)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, default=DEFAULT_OUT)
    out = p.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    build(out)
