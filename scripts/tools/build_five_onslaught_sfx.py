"""Build 13 original 44.1 kHz game SFX clips. No third-party samples."""
import argparse
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

HZ = 44100
TAU = 2 * np.pi
OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx/move_cc0"


def clock(duration):
    return np.arange(round(HZ * duration), dtype=np.float64) / HZ


def oscillator(t, freq, phase_mod=0):
    phase = TAU * np.cumsum(np.broadcast_to(freq, t.shape)) / HZ
    return np.sin(phase + phase_mod)


def env(t, at, decay, attack=0.002):
    u = np.maximum(t - at, 0)
    return np.minimum(u / attack, 1) ** 1.25 * np.exp(-u / decay)


def noise(rng, t, lo, hi):
    filt = butter(2, (lo, hi), btype="bandpass", fs=HZ, output="sos")
    data = sosfilt(filt, rng.normal(size=t.size))
    return data / max(1e-9, np.std(data))


def chirp(t, start, end, rate):
    return start + (end - start) * (1 - np.exp(-rate * t))


def write(out, key, t, signal, peak=0.76):
    t_end = t[-1]
    fade_in = np.minimum(t / 0.002, 1)
    fade_out = np.minimum((t_end - t) / min(t_end / 3, 0.044), 1)
    y = np.tanh(np.asarray(signal) * 0.84) * fade_in * fade_out
    y *= peak / np.max(np.abs(y))
    pcm = np.rint(y * 32767).astype("<i2").tobytes()
    with wave.open(str(out / (key + ".wav")), "wb") as file:
        file.setparams((1, 2, HZ, 0, "NONE", "not compressed"))
        file.writeframes(pcm)


def stone_edge(out):
    rng = np.random.default_rng(444)
    t = clock(.276)
    grit = noise(rng, t, 148, 1650)
    grind = grit * sum(v * env(t, a, d, .010) for a, v, d in [
        (.006,.49,.042),(.045,.63,.052),(.093,.74,.053),(.147,.86,.056)])
    low = .57 * oscillator(t, 50+25*t/.276) * env(t, .030, .110, .045)
    write(out, "stone_edge_cast", t, .47*grind + low, .65)

    t = clock(.340)
    body = .87 * oscillator(t, chirp(t, 96, 44, 55)) * env(t, 0, .075)
    triple = sum(v * oscillator(t, f) * env(t, a, d) for a,v,d,f in [
        (0,.19,.055,211),(.029,.27,.061,391),(.078,.27,.046,678)])
    split = .82 * noise(rng,t,470,6200) * (env(t,.004,.023) + .43*env(t,.032,.019))
    tail = .32 * noise(rng,t,170,1750) * (env(t,.048,.082,.021)+.65*env(t,.139,.044,.011))
    write(out, "stone_edge_impact", t, body + triple + split + tail, .81)


def tri_attack(out):
    rng = np.random.default_rng(161)
    t = clock(.246)
    # Three differently filtered paths share the same note onset (not three bullet sounds).
    ember = .44 * noise(rng,t,240,3350) * env(t,.003,.069,.009)
    crystal = .72*oscillator(t,chirp(t,1097,1477,12))+.37*oscillator(t,2269)
    crystal *= env(t,.002,.072,.007)
    carrier = oscillator(t,chirp(t,493,713,17), .71*oscillator(t,179))
    electric = carrier*env(t,.004,.058,.008)
    write(out,"tri_attack_release",t,ember+.43*crystal+.43*electric,.72)

    t=clock(.296)
    white = oscillator(t,chirp(t,273,92,43)) * env(t,0,.057)
    chime = np.zeros_like(t)
    for f,v,d in [(723,.41,.107),(1087,.29,.095),(1461,.24,.082),(2163,.17,.069)]:
        chime += v * oscillator(t,f) * env(t,.009,d,.004)
    flashes = noise(rng,t,830,6250) * (env(t,0,.032)+.28*env(t,.057,.037))
    write(out,"tri_attack_impact",t,.59*white+chime+.51*flashes,.73)


def zap_cannon(out):
    rng = np.random.default_rng(192)
    t = clock(.250)
    duty = np.minimum(t/.198,1)**1.15
    winding = oscillator(t,126 + 154*duty, 1.1*oscillator(t,111+68*duty))
    sparks = noise(rng,t,1920,9010)*(.26+.55*oscillator(t,43+55*duty)**4)
    write(out,"zap_cannon_cast",t,(winding*.56+sparks*.32)*duty,.66)

    t = clock(.327)
    hard_gate = env(t,0,.064,.004)
    blast = oscillator(t,chirp(t,173,49,36),.29*oscillator(t,127))*hard_gate
    burst = noise(rng,t,505,7790)*(env(t,.001,.025)+.29*env(t,.044,.051))
    trail = oscillator(t,chirp(t,483,184,17),.85*oscillator(t,218)) * env(t,.023,.083,.008)
    write(out,"zap_cannon_release",t,.95*blast+.78*burst+.53*trail,.82)

    t = clock(.387)
    shockwave = oscillator(t,chirp(t,135,49,49))*env(t,0,.084,.004)
    crack = noise(rng,t,817,9700)*(env(t,0,.023)+.54*env(t,.036,.035)+.33*env(t,.097,.047))
    rail = oscillator(t,chirp(t,882,298,18),.9*oscillator(t,133)) * env(t,.009,.079,.009)
    write(out,"zap_cannon_impact",t,1.0*shockwave+.52*crack+.43*rail,.83)

    t = clock(.184)
    ticks = sum(env(t,w,.013) * v for w,v in [(0,.39),(.034,.64),(.077,.31)])
    local_arc = noise(rng,t,1850,7580)
    snap = oscillator(t,chirp(t,608,274,23),.65*oscillator(t,229))
    write(out,"zap_cannon_status",t,(.55*local_arc+.49*snap)*ticks,.56)


def outrage(out):
    rng = np.random.default_rng(200)
    t = clock(.376)
    f = chirp(t,102,73,11)+3*oscillator(t,24)
    throat = sum(oscillator(t,f*i)/i**.62 for i in range(1,10))
    throat *= env(t,0,.114,.025)+.43*env(t,.089,.053,.016)
    wind = noise(rng,t,300,4420)*env(t,.003,.087,.019)
    scale = noise(rng,t,1100,8960)*(.68*env(t,.044,.016)+.45*env(t,.106,.021))
    write(out,"outrage_release",t,.65*throat+.58*wind+.35*scale,.78)

    t = clock(.297)
    slam = oscillator(t,chirp(t,167,50,58))*env(t,0,.075)
    rip = noise(rng,t,554,7400)*(env(t,.006,.023)+.41*env(t,.068,.052))
    growl = oscillator(t,chirp(t,350,114,18),.82*oscillator(t,96))*env(t,.016,.068)
    write(out,"outrage_impact",t,.94*slam+.55*rip+.33*growl,.81)

    t = clock(.313)
    wobble = oscillator(t,18.7)
    tone = oscillator(t,chirp(t,436,235,17)+20*wobble,.86*oscillator(t,82))
    second = oscillator(t,chirp(t,662,407,21)-43*wobble)
    envelope = env(t,.009,.114,.018)*(0.77+.23*wobble)
    write(out,"outrage_status",t,(.70*tone+.36*second)*envelope,.65)


def rock_blast(out):
    rng = np.random.default_rng(350)
    # Short separate impacts remain countable at 7 ticks per projectile.
    t = clock(.108)
    flick = noise(rng,t,680,4300)*env(t,0,.022,.004)
    down = oscillator(t,chirp(t,627,311,40))*env(t,0,.035,.003)
    stone = oscillator(t,chirp(t,198,120,42))*env(t,.009,.024)
    write(out,"rock_blast_release",t,.48*flick+.37*down+.44*stone,.65)

    t = clock(.144)
    knock = oscillator(t,chirp(t,173,66,44))*env(t,0,.032)
    boulder = oscillator(t,367)*env(t,0,.027)
    chunks = noise(rng,t,275,4800)*(env(t,0,.020)+.45*env(t,.030,.029))
    write(out,"rock_blast_impact",t,.81*knock+.29*boulder+.62*chunks,.70)


def build(out):
    out.mkdir(parents=True,exist_ok=True)
    for moves in (stone_edge, tri_attack, zap_cannon, outrage, rock_blast):
        moves(out)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--out",type=Path,default=OUT)
    build(cli.parse_args().out)
