#!/usr/bin/env python3
"""把原作招式音效接进试玩版：生成映射表、拷贝 WAV、写出对照 JSON。

映射规则（优先级从上到下）：

1. **同名常量**：`SE_M_<MOVE_NAME>` 在 `songs.h` 里存在时直接用它。
   招式名本身就是原作音效名，对应关系最直白，也最符合「文件名编号 = 那条 SE 的数值」。
   少数招式的原作动画借用了别的音效（火花用 `SE_M_FLAME_WHEEL` 之类），表里会注明。
2. **动画脚本**：没有同名常量时，取 `third_party/pokeemerald_source/data/battle_anim_scripts.s`
   里 `Move_<MOVE_NAME>:` 段落中第一个一次性音效（`panse / panse_adjustnone /
   playse / playsewithpan / playsound / createsoundtask`），循环音 `loopsewithpan` 放最后兜底。
3. **近似借用**：第四世代以后新增、绿宝石没有动画的招式，按动作语义借一条第三世代音效，
   写在 `ALIASES` 里，来源标 `alias`。
4. **属性兜底**：还没覆盖的招式按属性取一条代表音（`TYPE_FALLBACK`），来源标 `type-fallback`。
   这一层只保证「出招有声」，不求一一对应。

编号规则：`songs.h` 里 `SE_*` 的十进制值就是文件名里的十六进制编号，
例如 `SE_M_FLAMETHROWER = 146 = 0x92` → `emerald_0092.wav`。

用法：
    python scripts/tools/build_move_sfx_table.py            # 生成 + 拷贝
    python scripts/tools/build_move_sfx_table.py --check    # 只核对，不写文件
"""

from __future__ import annotations

import argparse
import array
import json
import os
import re
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOURCE_DIR = os.path.join(ROOT, "third_party", "pokeemerald_source")
ANIM_SCRIPTS = os.path.join(SOURCE_DIR, "data", "battle_anim_scripts.s")
SONGS_H = os.path.join(SOURCE_DIR, "include", "constants", "songs.h")
MOVES_SCRIPTS = [
    os.path.join(ROOT, "assets", "pokemon", "data", "hoenn_sv.gd"),
    os.path.join(ROOT, "assets", "pokemon", "data", "kanto.gd"),
    os.path.join(ROOT, "assets", "pokemon", "data", "johto.gd"),
]
WAV_SOURCE = os.path.join(
    ROOT, "Game Boy Advance - Pokemon Emerald - Miscellaneous - Sound Effects")
OUT_AUDIO = os.path.join(ROOT, "assets", "audio", "sfx", "move_emerald")
OUT_TABLE = os.path.join(ROOT, "scripts", "audio", "move_sfx_table.gd")
OUT_JSON = os.path.join(OUT_AUDIO, "move_sfx_map.json")

## 原作音效包里的 WAV 峰值普遍只有 0.12–0.38（约 −18 ~ −8 dBFS），
## 而渲染出来的 se_*.wav 已归一到 0.89。直接搬过来播，在战斗混音里几乎听不见，
## 所以拷贝时统一把峰值拉到 0.82，和库里的其它音效站在同一电平上。
## 低于 MIN_PEAK 才抬，已经够响的文件不动，重复运行也不会越推越大。
TARGET_PEAK = 0.82
MIN_PEAK = 0.70

# 绿宝石没有这些招式的动画（第四世代以后新增），按动作语义借一条同代音效。
# 注释写清借的是哪一招，方便以后换。
ALIASES = {
    "seed_bomb": ("SE_M_GIGA_DRAIN", "借 终极吸取：草属性能量弹"),
    "power_whip": ("SE_M_BIND", "借 绑紧：缠绕抽打"),
    "energy_ball": ("SE_M_ABSORB_2", "借 吸取：草属性能量球"),
    "leaf_storm": ("SE_M_RAZOR_WIND", "借 镰鼬：飞叶风暴的斩击风暴"),
    "disarming_voice": ("SE_M_CHARM", "借 撒娇：魅惑之声的甜腻音波"),
    "dazzling_gleam": ("SE_M_MORNING_SUN", "借 晨光：魔法闪耀的光爆"),
    "psyshock": ("SE_M_PSYBEAM2", "借 幻象光线（变体）：精神冲击"),
    "aura_sphere": ("SE_M_SKY_UPPERCUT", "借 冲天拳：波导弹的冲击波"),
    "force_palm": ("SE_M_BRICK_BREAK", "借 劈瓦：发劲的推掌"),
    "vacuum_wave": ("SE_M_VITAL_THROW", "借 借力摔：真空波"),
    "low_sweep": ("SE_M_VITAL_THROW2", "借 借力摔（变体）：下盘踢"),
    "close_combat": ("SE_M_MEGA_KICK", "借 百万吨重踢：近身战的连打"),
    "x_scissor": ("SE_M_CUT", "借 居合斩：十字剪"),
    "night_slash": ("SE_M_CUT", "借 居合斩：暗袭要害"),
    "dragon_pulse": ("SE_M_DRAGON_RAGE", "借 龙之怒：龙之波动"),
    "flame_charge": ("SE_M_FLAME_WHEEL2", "借 火焰轮（变体）：蓄能焰袭"),
    "flare_blitz": ("SE_M_SACRED_FIRE", "借 神圣之火：闪焰冲锋"),
    "aqua_tail": ("SE_M_WATERFALL", "借 攀瀑：水流尾"),
    "liquidation": ("SE_M_WHIRLPOOL", "借 潮旋：水流裂破"),
    "bulldoze": ("SE_M_DIG", "借 挖洞：重踏"),
    "high_horsepower": ("SE_M_TAKE_DOWN", "借 猛撞：十万马力"),
    "water_shuriken": ("SE_M_BUBBLE2", "借 泡沫（变体）：飞水手里剑"),
    "water_shuriken_ash": ("SE_M_BUBBLE2", "借 泡沫（变体）：飞水手里剑"),
    "golden_shuriken": ("SE_M_BUBBLE3", "借 泡沫（变体）：黄金水手里剑"),
    "dark_pulse": ("SE_M_FAINT_ATTACK", "借 出奇一击：恶之波动"),
    "hone_claws": ("SE_M_SCRATCH", "借 抓：磨爪"),
    "snowscape": ("SE_M_HAIL", "借 冰雹：雪景"),
}

## 还剩没有专属动画的招式（基本都是第四世代以后新增的），按属性兜一条同代代表音。
## 这一层只保证「出招有声」，不求一一对应；细分见 ALIASES。
TYPE_FALLBACK = {
    "normal": "SE_M_HEADBUTT",
    "fire": "SE_M_EMBER",
    "water": "SE_M_BUBBLE",
    "electric": "SE_M_THUNDERBOLT",
    "grass": "SE_M_ABSORB",
    "ice": "SE_M_ICY_WIND",
    "fighting": "SE_M_BRICK_BREAK",
    "poison": "SE_M_TOXIC",
    "ground": "SE_M_DIG",
    "flying": "SE_M_WING_ATTACK",
    "psychic": "SE_M_PSYBEAM",
    "bug": "SE_M_STRING_SHOT",
    "rock": "SE_M_ROCK_THROW",
    "ghost": "SE_M_LICK",
    "dragon": "SE_M_DRAGON_RAGE",
    "dark": "SE_M_FAINT_ATTACK",
    "steel": "SE_M_HARDEN",
    "fairy": "SE_M_CHARM",
}

SOUND_MACRO = re.compile(
    r"(?:panse_adjustnone|panse|playsewithpan|playse|playsound)\s+(SE_[A-Za-z0-9_]+)")
## 循环音（loopsewithpan）多是动画期间的持续音，一次性播放会截断，放在最后兜底。
LOOP_MACRO = re.compile(r"loopsewithpan\s+(SE_[A-Za-z0-9_]+)")
SOUND_TASK = re.compile(r"createsoundtask\s+\w+\s*,\s*(SE_[A-Za-z0-9_]+)")


def load_se_ids() -> dict[str, int]:
    text = open(SONGS_H, encoding="utf-8", errors="replace").read()
    return {name: int(value) for name, value in
            re.findall(r"#define\s+(SE_[A-Za-z0-9_]+)\s+(\d+)", text)}


def load_anim_sections() -> dict[str, str]:
    """Move_xxx: 标签 → 段落正文（到下一个顶格标签为止）。"""
    text = open(ANIM_SCRIPTS, encoding="utf-8", errors="replace").read()
    labels = [(m.start(), m.group(1)) for m in re.finditer(
        r"^([A-Za-z_][A-Za-z0-9_]*):", text, re.M)]
    sections: dict[str, str] = {}
    for index, (offset, name) in enumerate(labels):
        end = labels[index + 1][0] if index + 1 < len(labels) else len(text)
        sections[name] = text[offset:end]
    return sections


def sounds_in(body: str) -> list[str]:
    """一段动画里的一次性音效，按出现顺序；循环音排在最后。"""
    return SOUND_MACRO.findall(body) + SOUND_TASK.findall(body) + LOOP_MACRO.findall(body)


def first_sound(sections: dict[str, str], move_name: str, depth: int = 0) -> str:
    """取一段动画里最先出现的一次性音效；段落自己没有就顺着 call / 两段式分支再找一层。"""
    body = sections.get("Move_" + move_name, "")
    if not body:
        return ""
    found = sounds_in(body)
    if found:
        return found[0]
    if depth >= 1:
        return ""
    callees: list[str] = re.findall(r"call\s+([A-Za-z_][A-Za-z0-9_]*)", body)
    for pair in re.findall(r"choosetwoturnanim\s+([A-Za-z_][A-Za-z0-9_]*)\s*,\s*([A-Za-z_][A-Za-z0-9_]*)",
                           body):
        callees.extend(pair)
    for callee in callees:
        found = sounds_in(sections.get(callee, ""))
        if found:
            return found[0]
    return ""


def load_moves() -> list[dict]:
    """三张招式表（丰缘 / 关都 / 城都）里的全部招式；键重复时以先出现的为准。"""
    moves: list[dict] = []
    seen: set[str] = set()
    for path in MOVES_SCRIPTS:
        text = open(path, encoding="utf-8").read()
        if "const MOVES := {" not in text:
            continue
        block = text.split("const MOVES := {", 1)[1]
        for match in re.finditer(r'\n\t"([a-z0-9_]+)": \{', block):
            key = match.group(1)
            if key in seen:
                continue
            # 双格式：丰缘/关都是多行带嵌套字典，城都是单行；统一按大括号配对取整条。
            start = block.index("{", match.end() - 1)
            depth = 0
            end = start
            for index in range(start, len(block)):
                if block[index] == "{":
                    depth += 1
                elif block[index] == "}":
                    depth -= 1
                    if depth == 0:
                        end = index
                        break
            body = block[start:end + 1]
            name = re.search(r'"name"\s*:\s*"([^"]+)"', body)
            kind = re.search(r'"type"\s*:\s*"([a-z]+)"', body)
            if not (name and kind):
                continue
            official = re.search(r'"official_move_id"\s*:\s*(\d+)', body)
            seen.add(key)
            moves.append({
                "key": key,
                "name": name.group(1),
                "type": kind.group(1),
                "official_move_id": int(official.group(1)) if official else None,
            })
    return moves


def resolve(move: dict, sections: dict[str, str], ids: dict[str, int]) -> dict:
    upper = move["key"].upper()
    anim_se = first_sound(sections, upper)
    named_se = "SE_M_" + upper if "SE_M_" + upper in ids else ""
    se = ""
    source = ""
    note = ""
    # 同名 SE 优先：招式名本身就是原作音效名时，这个对应关系最直白，
    # 也最符合「文件名编号 = 源码里那条 SE」的直觉（火花 → SE_M_EMBER → 0x97）。
    if named_se:
        se, source = named_se, "name"
        if anim_se and anim_se != named_se:
            note = "原作动画里借用了 %s，这里仍用同名音效" % anim_se
    elif anim_se:
        se, source = anim_se, "anim"
    if not se and move["key"] in ALIASES:
        se, note = ALIASES[move["key"]]
        source = "alias"
    if not se and move["type"] in TYPE_FALLBACK:
        se = TYPE_FALLBACK[move["type"]]
        source = "type-fallback"
        note = "绿宝石没有这一招的动画，按%s属性兜一条代表音" % move["type"]
    entry = {
        "move_key": move["key"],
        "name": move["name"],
        "type": move["type"],
        "official_move_id": move["official_move_id"],
        "se": se,
        "se_id": ids.get(se),
        "wav": "",
        "source": source,
        "note": note,
    }
    if entry["se_id"] is not None:
        entry["wav"] = "emerald_%04X.wav" % entry["se_id"]
    return entry


def normalize_wav(source: str, destination: str, target_peak: float = TARGET_PEAK) -> float:
    """把 WAV 峰值归一到 target_peak，返回实际增益倍数。

    只做整段线性增益，不做压缩 / 限幅，原作包络与音色保持不变。
    """
    with wave.open(source, "rb") as handle:
        params = handle.getparams()
        frames = handle.readframes(handle.getnframes())
    if params.sampwidth != 2 or not frames:
        _copy_raw(source, destination)
        return 1.0
    samples = array.array("h")
    samples.frombytes(frames)
    peak = max(abs(value) for value in samples)
    if peak <= 0:
        _copy_raw(source, destination)
        return 1.0
    gain = 1.0
    if peak / 32768.0 < MIN_PEAK:
        gain = target_peak * 32768.0 / peak
        for index, value in enumerate(samples):
            samples[index] = max(-32767, min(32767, round(value * gain)))
    with wave.open(destination, "wb") as out:
        out.setparams(params)
        out.writeframes(samples.tobytes())
    return gain


def _copy_raw(source: str, destination: str) -> None:
    with open(source, "rb") as handle:
        payload = handle.read()
    with open(destination, "wb") as handle:
        handle.write(payload)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="只核对，不写文件")
    args = parser.parse_args()

    ids = load_se_ids()
    sections = load_anim_sections()
    moves = load_moves()
    entries = [resolve(move, sections, ids) for move in moves]

    available = set(os.listdir(WAV_SOURCE)) if os.path.isdir(WAV_SOURCE) else set()
    for entry in entries:
        entry["file_exists"] = bool(entry["wav"]) and entry["wav"] in available

    mapped = [e for e in entries if e["se"] and e["se_id"] is not None]
    usable = [e for e in mapped if e["file_exists"]]
    for entry in mapped:
        if not entry["file_exists"]:
            print("缺少 WAV：%s → %s（%s）" % (entry["move_key"], entry["se"], entry["wav"]))
    for entry in entries:
        if not entry["se"]:
            print("未映射：%s（%s / %s）" % (entry["key"] if "key" in entry else entry["move_key"],
                                        entry["name"], entry["type"]))

    print("招式 %d 个：动画命中 %d、同名常量 %d、借用 %d、未映射 %d；可用文件 %d" % (
        len(entries),
        sum(1 for e in entries if e["source"] == "anim"),
        sum(1 for e in entries if e["source"] == "name"),
        sum(1 for e in entries if e["source"] == "alias"),
        sum(1 for e in entries if not e["se"]),
        len(usable)))

    if args.check:
        return

    os.makedirs(OUT_AUDIO, exist_ok=True)
    wanted = {entry["wav"] for entry in usable}
    gains: list[float] = []
    for entry in usable:
        gains.append(normalize_wav(os.path.join(WAV_SOURCE, entry["wav"]),
                                   os.path.join(OUT_AUDIO, entry["wav"])))
    boosted = sum(1 for gain in gains if gain > 1.0)
    print("音效电平：%d 个文件按峰值 %.2f 归一，其中 %d 个被抬高，平均增益 ×%.2f" % (
        len(gains), TARGET_PEAK, boosted, sum(gains) / max(1, len(gains))))
    # 清掉映射变更后不再引用的旧文件（只动本目录）
    for name in os.listdir(OUT_AUDIO):
        if name.endswith(".wav") and name not in wanted:
            for suffix in ("", ".import"):
                stale = os.path.join(OUT_AUDIO, name + suffix)
                if os.path.exists(stale):
                    os.remove(stale)
            print("清理未引用音效：%s" % name)

    streams = sorted({(e["se_id"], e["wav"]) for e in usable})
    lines = [
        "class_name MoveSfxTable",
        "extends RefCounted",
        "## 由 scripts/tools/build_move_sfx_table.py 生成，不要手改。",
        "##",
        "## 每个常量对应 promote 到 assets/audio/sfx/move_emerald/ 的原作音效，",
        "## 文件名里的十六进制编号就是 third_party/pokeemerald_source/include/constants/songs.h",
        "## 里对应 SE_* 的十进制值（例如 SE_M_FLAMETHROWER = 146 = 0x92）。",
        "## 招式 → 音效的推导过程见 assets/audio/sfx/move_emerald/move_sfx_map.json。",
        "",
    ]
    for se_id, wav in streams:
        lines.append('const EMERALD_%04X := preload("res://assets/audio/sfx/move_emerald/%s")'
                     % (se_id, wav))
    lines.append("")
    lines.append("## 图鉴招式编号（official_move_id）→ 音效。运行时优先查这张表。")
    lines.append("const BY_MOVE_ID := {")
    emitted_ids: set[int] = set()
    for entry in usable:
        if entry["official_move_id"] is None or entry["official_move_id"] in emitted_ids:
            continue
        emitted_ids.add(entry["official_move_id"])
        lines.append("\t%d: EMERALD_%04X,  # %s %s（%s）" % (
            entry["official_move_id"], entry["se_id"], entry["name"], entry["move_key"], entry["source"]))
    lines.append("}")
    lines.append("")
    lines.append("## 招式中文名 → 音效。没有图鉴编号的自定义招式（黄金水手里剑等）靠这张表。")
    lines.append("const BY_NAME := {")
    emitted_names: set[str] = set()
    for entry in usable:
        if entry["name"] in emitted_names:
            continue
        emitted_names.add(entry["name"])
        lines.append('\t"%s": EMERALD_%04X,  # %s（%s）' % (
            entry["name"], entry["se_id"], entry["move_key"], entry["source"]))
    lines.append("}")
    lines.append("")
    open(OUT_TABLE, "w", encoding="utf-8", newline="\n").write("\n".join(lines))

    with open(OUT_JSON, "w", encoding="utf-8", newline="\n") as handle:
        json.dump({
            "source": "pret/pokeemerald data/battle_anim_scripts.s + include/constants/songs.h",
            "wav_source": "Game Boy Advance - Pokemon Emerald - Miscellaneous - Sound Effects",
            "id_rule": "文件名十六进制编号 == songs.h 里 SE_* 的十进制值",
            "moves": entries,
        }, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    print("已写出 %s、%s，并拷贝 %d 个 WAV 到 %s" % (
        os.path.relpath(OUT_TABLE, ROOT), os.path.relpath(OUT_JSON, ROOT),
        len(usable), os.path.relpath(OUT_AUDIO, ROOT)))


if __name__ == "__main__":
    main()
