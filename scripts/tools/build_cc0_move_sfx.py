"""Rebuild only moves 34 and 93. Python 3 + NumPy + SciPy + FFmpeg.
Input: one directory holding the six original CC0 files (see docs/move_sfx_mapping.md).
Output: 44.1 kHz PCM16, ready for Godot; preserve the clash .import loop setting.
"""
from hashlib import sha256
from pathlib import Path
import argparse
import subprocess
import wave
import numpy as np
from scipy.signal import butter, sosfilt

HZ = 44100
DEFAULT_OUT = Path(__file__).resolve().parents[2] / "assets/audio/sfx/move_cc0"
SOURCES = {
    "whoosh2_0.wav": "d3fbff5bb78b289af16b2dfa29083f07ef83b0cbaff4514c48dfda16d082b468",
    "qubodupImpactStone.flac": "c882a6cff88a297099928a0c46e7146b311342d14319a17eca9c19719d5b237d",
    "qubodupImpactMeat02.flac": "c97ec34ab509cff9c43d8a5a43306e500ba235d9cc3d6be021cbc7b25218b3fe",
    "lowFrequency_explosion_001.ogg": "cdda50600a4928f2f1b8371224d53c171ac799c1cf2c30b11999508985250b3b",
    "forceField_002.ogg": "051b0eafc479695af4ca3607d41fd4be41bae7c21f4f9508d004722b09f1bd63",
    "laserLarge_001.ogg": "e678aca631495b7dfef4ac625f0349875ccac81a60f538d530e072241af3e4bd",
}


def source(path):
    if sha256(path.read_bytes()).hexdigest() != SOURCES[path.name]:
        raise ValueError("Expected the unmodified source: " + path.name)
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1",
                                   "-ar", str(HZ), "-f", "f32le", "-"])
    return np.frombuffer(raw, dtype="<f4").astype(float)


def scale(x):
    return x / np.max(np.abs(x))


def clip(src, t, speed, start=0, band=(30, 9000)):
    # Low-pass before upward transposition, and remove DC below the audible band.
    filtered = sosfilt(butter(3, band, "bandpass", fs=HZ, output="sos"), src)
    time = start * HZ + np.cumsum(np.broadcast_to(speed, t.shape))
    return scale(np.interp(time, np.arange(len(src)), filtered, left=0, right=0))


def clock(seconds):
    return np.arange(round(seconds * HZ)) / HZ


def save(dest, name, x, attack=.001, decay=.035, drive=1.6):
    n, m = round(attack * HZ), round(decay * HZ)
    x = np.tanh(x * drive)
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    frames = np.rint(scale(x) * (.82 * 32767)).astype("<i2")
    with wave.open(str(dest / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, HZ, 0, "NONE", ""))
        stream.writeframes(frames.tobytes())
    onset = np.flatnonzero(abs(frames) > 328)[0] / HZ
    print(f"{name:22} {len(x)/HZ:.3f}s  onset(−40dBFS) {1000*onset:.2f}ms")
    if onset > .010:
        raise ValueError("Late onset: " + name)


def build(folder, dest):
    air, stone, body, rumble, field, laser = [source(folder / name) for name in SOURCES]
    dest.mkdir(parents=True, exist_ok=True)

    # 35 airborne frames: small foot push, rushing air going up, then a second
    # reverse swell toward the floor. No landing or opponent transient in this cue.
    t = clock(.58)
    up = clip(air, t, 1.12 + 1.75*t, 1.15, (135, 6750))
    down = clip(air, t, 1.14 - .55*t, 1.75, (90, 4000))
    toe = clip(stone, t, 1.55, band=(90, 5700))
    save(dest, "body_slam", .65*up + .8*down*(t/.58)**3 + .44*toe, .001, .025)

    # Ground contact is deliberately separate: it survives an opponent's dodge.
    t = clock(.65)
    earth = clip(rumble, t, 1.17 - 1.05*t, .033, (43, 540))
    rock = clip(stone, t, .78, band=(44, 4400))
    dust = clip(air, t, 1.38, 1.22, (300, 5200))
    save(dest, "body_slam_land", .97*earth + .78*rock + .31*dust, .0006, .085)
    t = clock(.227)
    thud = clip(body, t, .96 - .84*t, .002, (53, 6400)) * np.exp(-7*t)
    crunch = clip(stone, t, 1.23, band=(260, 6200))
    save(dest, "body_slam_impact", .96*thud + .75*crunch, .0005, .06, 2)

    # Launch is a unidirectional sweep, not several repeated shots.
    t = clock(.665)
    wave_speed = 1.76 - .96*t + .065*np.sin(2*np.pi*8*t)
    core = clip(field, t, wave_speed, .046)
    edge = clip(field, t, 1.5*wave_speed, .036)
    wake = clip(field, t, 1.04 + .095*np.sin(2*np.pi*8*t), .016)[::-1]
    spark = clip(laser, t, 1.35, band=(290, 5800))
    save(dest, "confusion", .53*core + .23*edge + .57*spark + .34*wake, .002, .08, 1.25)

    # Alternate bends decaying at 12 Hz; short enough not to sound like
    # a second status trigger. No body-damage cue in the release or clash.
    t = clock(.239)
    bend = 1.32 + 1.15*np.exp(-17*t) + .62*np.sin(2*np.pi*15*t)*np.exp(-3*t)
    wobble = clip(field, t, bend, .068)
    hit = clip(laser, t, .92, band=(90, 4000))
    save(dest, "confusion_impact", .88*wobble + .48*hit, .0008, .078, 1.22)

    # Same timbre, no laser attack. Crossfade across the seam, so repeated
    # clash pulses change gain rather than re-triggering the shot.
    t = clock(.34)
    bed = clip(field, t, 1.14 + .07*np.sin(2*np.pi*5*t), .025)
    n = round(.08*HZ)
    overlap = np.linspace(0, 1, n)
    bed[:n] = bed[-n:]*(1-overlap) + bed[:n]*overlap
    save(dest, "confusion_clash", bed[:-n], .001, .001, 1.05)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("originals", type=Path)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    args = parser.parse_args()
    build(args.originals, args.out)
