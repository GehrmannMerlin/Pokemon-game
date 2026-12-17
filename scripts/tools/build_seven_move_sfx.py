"""Rebuild seven move sound sets offline from the game's vetted CC0 layers."""
import argparse
from pathlib import Path

import numpy as np

from build_cc0_move_sfx import DEFAULT_OUT, clip, clock, save
from build_fang_hammer_discharge_sfx import fall, hiss, master, tone

PI2 = 2 * np.pi


def glide(t, hi, lo, k=10):
    return tone(lo + (hi-lo) * np.exp(-k*t),t)


def puff(rng, t, lo, hi, start, duration):
    return hiss(rng,t,lo,hi) * fall(t,start,duration,.005)


def ringing(t, notes, stretch=1.307):
    return sum(g * (tone(f,t) + .26*tone(stretch*f,t)) * fall(t,w,d,.004)
               for w,f,g,d in notes)


def render(out):
    field, air, rock, body = map(master, ("confusion_clash", "body_slam",
                                         "body_slam_land", "body_slam_impact"))

    rng = np.random.default_rng(225)
    t = clock(.684)
    breath = .56 * clip(air,t,1.05+.64*t,.013,(156,6200))
    modulation = .7 + .3 * tone(30-20*t,t)
    throat = .36 * glide(t,219,83,5) + .18 * tone(173+45*tone(24,t),t,.62*tone(137,t))
    save(out,"dragon_breath_release",breath+.36*puff(rng,t,460,4180,0,.2)+modulation*throat*fall(t,0,.26),.004,.11)
    t = clock(.291)
    save(out,"dragon_breath_hit",.54*clip(body,t,1.18,band=(129,2810))*fall(t,0,.083)
         + .51*glide(t,210,86,38)*fall(t,0,.071) + .45*puff(rng,t,460,6780,.014,.059),.001,.064)

    rng = np.random.default_rng(284)
    t = clock(.848)
    surge = .53*clip(rock,t,.68+.2*t,band=(44,1450)) + .42*glide(t,168,47,18)*fall(t,0,.28)
    bursting = sum(puff(rng,t,430,7180,w,d)*g for w,d,g in [(0,.081,.51),(.129,.09,.47),(.254,.096,.38),(.376,.12,.28)])
    save(out,"eruption_release",surge+bursting+.23*clip(air,t,1.0,.077,(420,6100)),.003,.136,1.46)
    t = clock(.423)
    save(out,"eruption_hit",.55*clip(rock,t,1.19,band=(43,4510))
         + .57*glide(t,192,46,44)*fall(t,0,.103) + .41*puff(rng,t,620,6630,.021,.109),.001,.078)

    rng = np.random.default_rng(264)
    t = clock(.672)
    charge = (.48*tone(77 + 103*t,t)+.23*tone(158 + 206*t,t,.65*tone(5,t)))*(.38+.62*np.sin(np.pi*t/.672)**2)
    save(out,"focus_punch_charge",charge+.39*clip(field,t,.7,.018,(98,2009))
         +.18*puff(rng,t,410,2980,.107,.11),.006,.122)
    t = clock(.286)
    save(out,"focus_punch_release",.54*clip(air,t,1.56,.018,(177,5900))
         + .37*glide(t,189,89,17)*fall(t,.023,.079)+.19*puff(rng,t,780,3700,.005,.043),.001,.072)
    t = clock(.343)
    save(out,"focus_punch_hit",.66*clip(body,t,1.12,band=(75,5800))*fall(t,0,.106)
         + .68*glide(t,284,53,57)*fall(t,0,.098)+.39*puff(rng,t,1100,8200,.022,.061),.001,.067,1.62)
    t = clock(.189)
    save(out,"focus_punch_interrupt",.50*glide(t,370,111,33)*fall(t,0,.068)
         +.49*clip(field,t,1.48,band=(465,4140))*fall(t,0,.073)+.29*puff(rng,t,1910,6400,.024,.034),.002,.054)

    rng = np.random.default_rng(525)
    t = clock(.514)
    split = .52*clip(air,t,.85+1.3*t,.013,(205,5620))
    split += .53*glide(t,530,115,12)*fall(t,.056,.1) + .27*puff(rng,t,1890,7700,.055,.079)
    save(out,"dragon_tail_release",split,.003,.084)
    t = clock(.243)
    save(out,"dragon_tail_hit",.72*clip(body,t,1.3,band=(95,3900))*fall(t,0,.06)
         +.54*glide(t,236,74,57)*fall(t,0,.067)+.22*puff(rng,t,1590,5900,.016,.048),.001,.051)
    t = clock(.365)
    save(out,"dragon_tail_switch",.54*clip(air,t,1.68,.034,(330,4900))
         +.39*glide(t,934,199,14)*fall(t,0,.115)+.22*glide(t,1561,340,20)*fall(t,.045,.078),.002,.092)

    rng = np.random.default_rng(577)
    t = clock(.493)
    save(out,"draining_kiss_release",.19*clip(field,t,.87,band=(610,3830))
         +ringing(t,[(0,587,.52,.105),(.082,784,.40,.13),(.175,988,.28,.123)])
         +.21*puff(rng,t,2670,7220,.012,.061),.004,.115)
    t = clock(.318)
    save(out,"draining_kiss_hit",.34*glide(t,423,250,18)*fall(t,0,.092)
         +ringing(t,[(0,1109,.52,.078),(.067,988,.37,.109),(.149,784,.34,.067)])
         +.22*clip(field,t,1.07,band=(552,2700)),.002,.085)
    t = clock(.427)
    save(out,"draining_kiss_heal",ringing(t,[(0,523,.39,.115),(.054,659,.58,.127),(.116,784,.43,.095),(.169,1047,.31,.108)])
         +.20*puff(rng,t,680,3870,.019,.08),.006,.116)

    rng = np.random.default_rng(309)
    t = clock(.564)
    save(out,"meteor_mash_release",.42*clip(air,t,1.43,.021,(285,6870))
         +.28*puff(rng,t,1290,6240,.023,.119)
         +ringing(t,[(0,973,.39,.117),(.102,1429,.26,.111),(.218,1617,.22,.107)],1.612),.003,.106)
    t = clock(.359)
    save(out,"meteor_mash_hit",.63*clip(rock,t,1.49,band=(80,6500))*fall(t,0,.093)
         +.57*glide(t,219,57,67)*fall(t,0,.081)
         +ringing(t,[(0,997,.42,.079),(.031,1673,.29,.085),(.08,2145,.19,.066)],1.732)
         +.22*puff(rng,t,1720,10500,.005,.043),.001,.067)
    t = clock(.346)
    save(out,"meteor_mash_attack_up",ringing(t,[(0,330,.47,.071),(.052,495,.42,.085),(.106,660,.39,.108),(.155,991,.24,.077)],1.499)
         +.20*clip(field,t,1.56,band=(690,4130))*fall(t,0,.081),.004,.08)

    rng = np.random.default_rng(595)
    t = clock(.584)
    spiral = .45*clip(air,t,.81+.9*t,.022,(260,6100))
    shiver = tone(14+12*t,t)
    save(out,"mystical_fire_release",spiral*(.75+.25*shiver)
         + .37*glide(t,275,133,4)*fall(t,0,.26)
         +ringing(t,[(0,907,.29,.108),(.093,1058,.28,.122),(.187,857,.22,.102)])
         +.21*puff(rng,t,530,4600,.09,.117),.004,.112)
    t = clock(.335)
    save(out,"mystical_fire_hit",.53*clip(body,t,1.17,band=(102,3800))*fall(t,0,.105)
         + .59*puff(rng,t,660,7380,.006,.071)
         +ringing(t,[(0,940,.30,.102),(.045,1417,.34,.083),(.092,1820,.19,.073)]),.001,.087)
    t = clock(.292)
    save(out,"mystical_fire_sp_attack_down",.53*glide(t,847,290,9)*fall(t,0,.102)
         +.32*glide(t,1390,409,10)*fall(t,.04,.081)+.28*puff(rng,t,810,5300,.009,.07),.004,.081)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    directory = parser.parse_args().out
    directory.mkdir(parents=True, exist_ok=True)
    render(directory)
