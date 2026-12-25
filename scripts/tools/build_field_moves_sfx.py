#!/usr/bin/env python3
"""Rebuild six field-battle sound sets. Original scores plus audited project CC0 recordings."""
import argparse
import math
import wave
from pathlib import Path
from build_starter_signature_sfx import (
    RATE, TAU, BASE, Mix, ease, load_masters, sample_into, master, mark_forward_loop,
)

# IDs here are semantic events, not animation timings. Seeds never make a body-hit sound.
SCORES = {
    "vine_whip_cast": (.43,22), "vine_whip_hit": (.24,2201),
    "giga_drain_cast": (.61,202), "giga_drain_hit": (.43,2021),
    "life_return": (.40,7302), "liquid_ooze_return": (.29,7304),
    "leech_seed_cast": (.43,73), "leech_seed_plant": (.43,7301), "leech_seed_tick": (.21,7303),
    "wood_hammer_cast": (.61,452), "wood_hammer_hit": (.53,4521), "wood_hammer_recoil": (.24,4522),
    "fire_spin_cast": (.60,83), "fire_spin_hit": (.39,8301), "fire_spin_tick": (.31,8302),
    "whirlpool_cast": (.68,250), "whirlpool_hit": (.45,2501), "whirlpool_tick": (.37,2502),
}
CLASH = {"giga_drain_clash":202, "leech_seed_clash":73, "fire_spin_clash":83, "whirlpool_clash":250}

def score(name, length, seed, bases):
    m=Mix(length,seed); t=m.tone; w=m.wind; b=m.bell; d=m.drum; q=m.bubble
    # Keep foley filtered and underneath the independently synthesized foreground.
    def source(key, at, dur, speed, gain, lo, pos=.008):
        sample_into(m.x,bases[key],at,dur,pos,speed,gain,lo)
    if name=="vine_whip_cast":
        w(0,.27,.63,340,3800,.054,9,sweep=.70)
        t(.006,.32,.39,275,518,6,.018,mod=.51)
        # Rustling tip straightens but does not make the hit accent.
        w(.14,.26,.43,1350,6200,.04,11,sweep=-.62)
        source("body_slam",.10,.19,1.31,.42,5600)
    elif name=="vine_whip_hit":
        w(0,.081,1.05,1500,10400,.0009,48,sweep=-.65)
        w(.016,.15,.47,380,3300,.002,20)
        t(.002,.09,.38,691,175,30,.0015); b(.024,.14,.2,351,(1,.36),decay=24)
        source("body_slam_impact",0,.12,1.66,.43,5900)
    elif name=="giga_drain_cast":
        # Blooming low resonator, circular suction; avoid a 'healed' bright cadence at launch.
        t(0,.54,.62,215,157,2,.067,mod=.4); t(.018,.52,.36,359,280,3,.086,vibrato=.34)
        w(.001,.56,.54,305,3010,.13,4,sweep=-.60,trem=.59)
        source("confusion_clash",.043,.34,.66,.33,2100)
    elif name=="giga_drain_hit":
        w(0,.40,.43,300,3050,.011,6,sweep=-.72)
        for j,f in enumerate((685,525,398,305)):
            t(j*.046,.17,.28,f,f*.59,12,.004,mod=.26)
        source("confusion_clash",.023,.21,.98,.37,2300)
    elif name=="life_return":
        # A single reusable return score for both Giga Drain and Leech Seed ticks.
        for a,f,v in ((0,392,.29),(.064,584,.37),(.127,782,.44)):
            b(a,.255,v,f,(1,.24,.065),decay=10)
            t(a,.13,.18,f*.82,f,14,.009)
        w(.02,.30,.21,740,4100,.052,10,sweep=.51)
        source("confusion_clash",.085,.19,1.19,.17,2800)
    elif name=="liquid_ooze_return":
        # Dark, inharmonic downward answer replaces the heal cue, never stacks with it.
        t(0,.24,.45,298,132,11,.007,mod=1.2,ratio=1.37)
        t(.029,.21,.24,450,198,12,.005,vibrato=.5)
        w(.01,.20,.24,240,2360,.016,12,sweep=-.5)
        source("confusion_clash",.02,.18,.74,.27,1500)
    elif name=="leech_seed_cast":
        # Pod pops from the caster, followed by airborne seeds; no planting sound here.
        b(.0,.092,.38,443,(1,.42,.22),decay=38); w(.008,.29,.46,790,4150,.014,8)
        for j,f in enumerate((790,944,1090)):
            t(.041+j*.066,.13,.22,f,f*.78,19,.011)
        source("body_slam",.012,.13,1.48,.24,3830)
    elif name=="leech_seed_plant":
        d(0,.14,.39,170); w(.02,.17,.30,660,3500,.016,15)
        for j,f in enumerate((360,480,634)):
            b(.034+j*.074,.16,.31-.038*j,f,(1,.36,.14),decay=20)
        source("body_slam_land",.0,.14,1.47,.26,2630)
    elif name=="leech_seed_tick":
        # A muffled sap draw, used when HP actually drops but cannot be returned.
        t(0,.16,.41,230,154,13,.003); w(.002,.18,.38,520,2400,.018,19,sweep=-.5)
        source("body_slam_impact",0,.075,1.6,.15,1700)
    elif name=="wood_hammer_cast":
        # Large lever under tension followed by a broad descending swing.
        b(0,.23,.48,162,(1,.49,.18),decay=13)
        for j in range(5):
            t(.01+j*.037,.09,.19,345+j*26,202+j*28,17,.01,mod=1.45)
        w(.14,.43,.65,90,2470,.148,7,sweep=-.38)
        source("body_slam",.161,.35,.71,.57,2950)
    elif name=="wood_hammer_hit":
        d(.002,.47,.90,73); b(0,.31,.61,128,(1,.46,.29),decay=13)
        source("body_slam_land",.002,.31,.72,.64,3770)
        for j in range(7):
            b(.012+j*.025,.084,.30-j*.022,405+m.rng.randrange(450),(1,.32),decay=42)
        w(.019,.35,.46,185,4100,.005,13,sweep=-.65)
    elif name=="wood_hammer_recoil":
        t(0,.18,.46,106,64,17,.003,mod=.8); b(.012,.13,.24,264,(1,.43),decay=26)
        source("body_slam_impact",.003,.13,.88,.41,1660)
    elif name=="fire_spin_cast":
        t(0,.51,.37,107,73,4,.023,mod=.8,ratio=.7)
        for j in range(3):
            w(.006+j*.138,.26,.59+.09*j,125,1640+j*685,.047,7,trem=.32,sweep=.39)
        for j in range(5): w(.13+j*.073,.033,.22,2400,7600,.0008,74)
        source("body_slam",.12,.32,1.07,.41,2580)
    elif name=="fire_spin_hit":
        d(0,.25,.42,92); w(0,.31,.69,145,5600,.004,10,sweep=-.62)
        for j in range(4): w(.049+j*.069,.056,.23,1800,7300,.0013,45)
        source("body_slam_land",.01,.19,1.16,.34,2800)
    elif name=="fire_spin_tick":
        w(0,.25,.65,195,3680,.014,12,trem=.46,sweep=-.37)
        t(0,.24,.30,136,90,11,.006,mod=.45); w(.064,.052,.32,2350,7500,.0008,60)
        source("body_slam",.015,.11,1.43,.19,2780)
    elif name=="whirlpool_cast":
        w(.001,.63,.59,155,3640,.086,4,trem=.63,sweep=-.2)
        for j in range(13):
            q(.021+j*.042,.105,.15+.06*math.sin(j*.86),437+m.rng.randrange(680))
        t(.022,.54,.26,243,118,3,.064,mod=.77)
        source("body_slam",.067,.29,.87,.34,3350)
    elif name=="whirlpool_hit":
        d(0,.26,.44,117); w(0,.35,.75,220,5700,.004,9,sweep=-.61)
        for j in range(8): q(.014+j*.039,.093,.25-.015*j,470+m.rng.randrange(820))
        source("body_slam_impact",0,.153,1.07,.26,2600)
    elif name=="whirlpool_tick":
        w(0,.28,.55,230,3460,.03,10,trem=.4)
        for j in range(5): q(.01+j*.047,.091,.27-.026*j,660+m.rng.randrange(590))
        source("body_slam",.015,.14,1.22,.2,2330)
    return m.x

def clash(move_id):
    # Cross-fade the noise across the cyclic seam; never loop the attack/hit score.
    n=int(.81*RATE); overlap=int(.08*RATE); m=Mix((n+overlap)/RATE,move_id)
    low,hi,base,gain={202:(290,1940,262,.39),73:(690,2960,493,.26),83:(116,2940,104,.19),250:(230,4460,248,.16)}[move_id]
    slow=fast=0.; y=m.x; l=1-math.exp(-TAU*low/RATE); h=1-math.exp(-TAU*hi/RATE)
    for i in range(len(y)):
        a=i/RATE; v=m.rng.uniform(-1,1);slow+=l*(v-slow);fast+=h*(v-fast)
        u=math.sin(TAU*(4.2 if move_id in (250,202) else 7.4)*a)
        carrier=math.sin(TAU*base*a+.43*u)+(0.27*math.sin(TAU*1.502*base*a))
        grit=(fast-slow)*(1.4 if move_id in (202,73) else 2.5)
        if move_id==250: carrier+=.68*math.sin(TAU*(708*a+13*a*a)+1.4*u)
        y[i]=carrier*gain+grit*(.78+.16*u)
    for i in range(overlap):
        f=ease(i/(overlap-1));y[i]=y[n+i]*(1-f)+y[i]*f
    for i in range(113):y[i]*=ease(i/112.)
    return y[:n]

def build(out):
    out.mkdir(parents=True,exist_ok=True);bases=load_masters()
    for name in list(SCORES)+list(CLASH):
        is_loop=name in CLASH
        x=clash(CLASH[name]) if is_loop else score(name,*SCORES[name],bases)
        file=out/(name+".wav")
        with wave.open(str(file),"wb") as f:
            f.setparams((1,2,RATE,0,"NONE","not compressed"));f.writeframes(master(x))
        if is_loop:mark_forward_loop(file,len(x))

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out",type=Path,default=BASE/"assets/audio/sfx/move_cc0/field_moves")
    build(p.parse_args().out)
