"""从归档索引生成战斗音效。需要 numpy 和 soundfile（支持 MP3）。"""
from pathlib import Path
import csv
import re
import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[2]
archive = ROOT / "音效资源归档/第一至第七世代招式音效"
output = ROOT / "assets/audio/sfx/move_gen7"
output.mkdir(parents=True, exist_ok=True)
sources = {}
with (archive / "音效索引.csv").open(encoding="utf-8-sig") as handle:
    for folder, name, english, filename, path, checksum in list(csv.reader(handle))[1:]:
        if name and Path(filename).stem in (english, english + " 2hits"):
            sources.setdefault(name, {})[Path(filename).stem] = (english, path)

by_id = {}
by_name = {}
report = []


def cue(key, samples, rate, start, end, attack, decay):
    """按录音秒数截取音效；两端淡入、淡出，保留原声道。"""
    clip = samples[round(start * rate):round(end * rate)].copy()
    a, b = round(attack * rate), round(decay * rate)
    clip[:a] *= np.linspace(0, 1, a)[:, None]
    clip[-b:] *= np.linspace(1, 0, b)[:, None]
    sf.write(output / (key + ".wav"), clip * (0.82 / np.max(np.abs(clip))), rate, subtype="PCM_16")


for table in ("hoenn_sv", "kanto", "johto", "gen34"):
    data = (ROOT / f"assets/pokemon/data/{table}.gd").read_text(encoding="utf8").split("const MOVES :=")[1]
    for key, body in re.findall(r'^\t"(\w+)":\s*\{(.*?)(?=^\t"\w+":|^})', data, re.S | re.M):
        # 第三、四世代表中接入破坏光线及四种场地。
        if table == "gen34" and key != "hyper_beam" and not key.endswith("_terrain"):
            continue
        name = re.search(r'"name":\s*"([^"]+)', body)[1]
        if name in by_name:
            continue
        if key in ("body_slam", "confusion"):
            report.append([name, key, "改用 CC0（见 docs/move_sfx_mapping.md）", ""])
            continue
        if name not in sources:
            report.append([name, key, "保留旧音效", ""])
            continue
        # 每次释放只播放一次。优先完整录音，只有分击录音时取双击版。
        english, path = min(sources[name].values(), key=lambda item: len(item[1]))
        assert re.sub("[^a-z0-9]", "", english.lower()) == key.replace("_", ""), name
        audio, rate = sf.read(archive / path, dtype="float32", always_2d=True)
        level = np.max(np.abs(audio), axis=1)
        active = np.flatnonzero(level > level.max() * 0.003)
        start = max(0, active[0] - rate // 100)
        end = active[-1] + rate // 20
        clip = audio[start:end]
        if key == "hyper_beam":
            # 两个录音不能直接拼接。起手用 part 1 的短上升段，真实释放时才切入完整版的主音。
            rise, hz = sf.read(archive / Path(path).with_name("Hyper Beam part 1.mp3"),
                               dtype="float32", always_2d=True)
            cue(key, rise, hz, .716, .966, .130, .010)
            cue("hyper_beam_blast", audio, rate, 3.178, 3.978, .004, .100)
            # 对波持续声独立正向循环（.wav.import），不重复启动音。
            cue("hyper_beam_clash", audio, rate, 3.52, 4.16, .006, .009)
        else:
            sf.write(output / (key + ".wav"), clip * (0.82 / np.max(np.abs(clip))), rate, subtype="PCM_16")
            if key == "play_rough":
                cue("play_rough_impact", clip, rate, 1.787, 1.915, .003, .054)
        by_name[name] = key
        number = re.search(r'"official_move_id":\s*(\d+)', body)
        if number:
            assert by_id.setdefault(int(number[1]), name) == name
        report.append([name, key, "已替换", path])

lines = ["extends RefCounted", "# 由 scripts/tools/build_gen7_sfx.py 生成", "const BY_NAME := {"]
for name, key in sorted(by_name.items()):
    lines.append(f'\t"{name}": preload("res://assets/audio/sfx/move_gen7/{key}.wav"),')
lines += ["}", "", "const BY_ID := {"]
for number, name in sorted(by_id.items()):
    lines.append(f'\t{number}: BY_NAME["{name}"],')
lines.append("}")
(ROOT / "scripts/audio/gen7_sfx.gd").write_text("\n".join(lines) + "\n", encoding="utf8")
with (archive / "游戏招式音效对照.csv").open("w", encoding="utf-8-sig", newline="") as handle:
    writer = csv.writer(handle)
    writer.writerow(["招式", "游戏键名", "状态", "归档相对路径"])
    writer.writerows(report)
print(len(report), len(by_name), len(by_id))

