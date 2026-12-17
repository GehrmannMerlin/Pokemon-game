"""Rebuild five support move and six settlement cues from audited in-project CC0 layers."""
import argparse
from pathlib import Path

import numpy as np

from build_cc0_move_sfx import DEFAULT_OUT, clip, clock, save
from build_celestial_water_sfx import bell, bubbles, ocean
from build_fang_hammer_discharge_sfx import fall, hiss, master, tone


def heal_pulse(out, field):
    t = clock(.522)
    pulse = .14 * clip(field, t, .56, band=(230, 1650))[::-1]
    for start, pitch, gain in [(0, 440, .44), (.087, 554, .36), (.17, 659, .26), (.24, 880, .14)]:
        pulse += gain * bell(t, start, pitch, .15, .015)
    pulse += .20 * tone(174 + 226 * t, t) * fall(t, .015, .26, .04)
    save(out, "heal_pulse", pulse, .008, .13, 1.16)
    t = clock(.262)
    save(out, "heal_pulse_heal", .26 * clip(field, t, 1.04, band=(410, 2740))
         + .48 * bell(t, 0, 880, .096) + .32 * bell(t, .032, 1318, .145), .004, .08)


def aqua_ring(out, water):
    rng = np.random.default_rng(392)
    t = clock(.568)
    flow = .54 * clip(water, t, .94, .088, (231, 3390))
    flow *= .38 + .62 * np.sin(np.pi * t / .57) ** 1.25
    beads = bubbles(t, rng, 470)
    gulps = sum(.24 * tone(f + 240 * t, t) * fall(t, when, .051, .012)
                for when, f in [(0, 275), (.058, 370), (.134, 519), (.213, 630)])
    save(out, "aqua_ring", flow + .57 * beads + gulps, .01, .092, 1.15)
    t = clock(.196)
    drops = .49 * tone(470+320*(1-np.exp(-45*t)), t) * fall(t, 0, .047, .002)
    drops += .28 * tone(1022-490*np.exp(-55*t), t) * fall(t, .036, .044, .006)
    save(out, "aqua_ring_heal", .28 * clip(water, t, 1.3, .45, (500, 4200))
         + drops, .002, .086)


def roost(out, air):
    rng = np.random.default_rng(355)
    t = clock(.514)
    wind = .29 * clip(air, t, .77, .018, (220, 4010))
    feathers = hiss(rng, t, 890, 6100)
    rustle = sum(gain * fall(t, when, .029, .006)
                 for when, gain in [(0, .42), (.072, .30), (.128, .17), (.202, .07)])
    low = .27 * tone(284 - 112*(1-np.exp(-11*t)), t) * fall(t, .065, .17, .016)
    save(out, "roost", wind + feathers * rustle + low + .14 * bell(t, .105, 480, .12),
         .005, .105, 1.1)
    t = clock(.348)
    save(out, "roost_heal", .22 * clip(air, t, .67, .098, (550, 4300))
         + .50 * bell(t, 0, 523, .181, .012)
         + .29 * bell(t, .061, 784, .159, .016)
         + .19 * bell(t, .102, 1046, .133, .016), .009, .115, 1.12)


def light_screen(out, field, impact):
    rng = np.random.default_rng(113)
    t = clock(.378)
    glass = .38 * clip(field, t, 1.1, band=(340, 5400))
    glass += .42 * bell(t, 0, 759, .175, .001) + .32 * bell(t, .044, 1140, .143, .003)
    glass += .24 * bell(t, .086, 1640, .104, .004) + .18 * tone(228, t) * fall(t, 0, .093)
    save(out, "light_screen", glass, .003, .083, 1.2)
    t = clock(.178)
    save(out, "light_screen_mitigate", .26 * clip(field, t, 1.6, band=(720, 5500))
         + .49 * bell(t, 0, 1950, .044, .004) + .35 * bell(t, .012, 2927, .038, .005)
         + .24 * hiss(rng, t, 1630, 7060) * fall(t, 0, .027), .002, .064, 1.15)
    t = clock(.305)
    pieces = .29 * clip(impact, t, 1.47, band=(190, 4400)) * fall(t, 0, .091)
    grit = hiss(rng, t, 2250, 8500)
    for when, f, amp in [(0, 1760, .39), (.035, 2440, .31), (.071, 1935, .27),
                         (.098, 3371, .19), (.152, 2707, .14)]:
        pieces += amp * (bell(t, when, f, .055) + .42 * grit * fall(t, when, .019))
    save(out, "light_screen_break", pieces, .0015, .083, 1.35)


def protect(out, field, impact):
    rng = np.random.default_rng(182)
    t = clock(.289)
    seal = .51 * clip(field, t, 1.57, band=(220, 3700))
    seal += .54 * tone(118 + 339*np.exp(-19*t), t) * fall(t, 0, .088, .009)
    seal += .27 * tone(259 + 116*np.exp(-21*t), t, .55*tone(558, t)) * fall(t, .033, .073)
    save(out, "protect", seal, .003, .081, 1.28)
    t = clock(.252)
    thump = .55 * clip(impact, t, 1.04, band=(130, 4100)) * np.exp(-13*t)
    thump += .38 * tone(95+180*np.exp(-47*t), t) * fall(t, 0, .071)
    thump += .41 * bell(t, 0, 999, .076) + .26 * bell(t, .014, 1597, .058)
    thump += .50 * hiss(rng, t, 1760, 8200) * fall(t, 0, .018)
    save(out, "protect_block", thump, .001, .069, 1.35)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, default=DEFAULT_OUT)
    out = p.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    field, air, impact = [master(k) for k in ("confusion_clash", "body_slam", "body_slam_impact")]
    heal_pulse(out, field)
    aqua_ring(out, ocean())
    roost(out, air)
    light_screen(out, field, impact)
    protect(out, field, impact)
