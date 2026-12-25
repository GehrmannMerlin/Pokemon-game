"""Build complete battle learnsets and runtime configs for free moves.

Sources (cached from PokeAPI data/v2/csv, see .godot/gen34_source_cache):
  * pokemon_moves.csv, moves.csv, move_names.csv
Species versions and forms are read from assets/pokemon/data/*.gd (the same
catalog used by Roster.all()). The script is deterministic and safe to rerun.
"""
from __future__ import annotations

import csv
import json
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".godot" / "gen34_source_cache"
DATA_DIR = ROOT / "assets" / "pokemon" / "data"
LEARNSET_OUT = DATA_DIR / "battle_learnsets.json"
MOVES_OUT = DATA_DIR / "battle_moves.json"
REPORT_OUT = ROOT / "docs" / "正式存档验收" / "对战招式池与占位特效.md"
DATA_REVISION = "pokeapi-csv-cache-2026-12-14"
SOURCE_URL = "https://github.com/PokeAPI/pokeapi/tree/master/data/v2/csv"

VERSION_GROUPS = {
    23: "Brilliant Diamond/Shining Pearl",
    24: "Legends: Arceus",
    25: "Scarlet/Violet",
    30: "Legends: Z-A",
    20: "Sword/Shield",
}
VERSION_GROUP_BY_LABEL = {
    "Brilliant Diamond/Shining Pearl": 23,
    "Legends: Arceus": 24,
    "Scarlet/Violet": 25,
    "Legends: Z-A": 30,
    "Sword/Shield": 20,
}
DEFAULT_GROUP = 25
TYPE_NAMES = {"1": "normal", "2": "fighting", "3": "flying", "4": "poison", "5": "ground",
              "6": "rock", "7": "bug", "8": "ghost", "9": "steel", "10": "fire", "11": "water",
              "12": "grass", "13": "electric", "14": "psychic", "15": "ice", "16": "dragon",
              "17": "dark", "18": "fairy"}
CATEGORY_NAMES = {"1": "status", "2": "physical", "3": "special"}
STAT_NAMES = {"attack": "物攻", "defense": "物防", "special_attack": "特攻",
              "special_defense": "特防", "speed": "速度", "accuracy": "命中", "evasion": "闪避"}
NAME_OVERRIDES = {195: "灭亡之歌", 261: "鬼火", 12: "断头钳", 663: "DD金勾臂"}


def read_csv(name: str):
    with (CACHE / name).open(encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def species_blocks(source: str):
    marker = "const SPECIES"
    start = source.find(marker)
    if start < 0:
        return []
    start = source.find("= [", start)
    start = source.find("[", start) if start >= 0 else -1
    blocks, depth, obj_start = [], 0, -1
    in_string = False
    escape = False
    for index in range(start, len(source)):
        char = source[index]
        if in_string:
            if escape:
                escape = False
            elif char == "\\":
                escape = True
            elif char == '"':
                in_string = False
            continue
        if char == '"':
            in_string = True
            continue
        if char == "{":
            if depth == 0:
                obj_start = index
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0 and obj_start >= 0:
                blocks.append(source[obj_start:index + 1])
                obj_start = -1
        elif char == "]" and depth == 0:
            break
    return blocks


def parse_species():
    entries = []
    for filename in ["gen34.gd", "hoenn_sv.gd", "starters_sv.gd", "kanto.gd",
                     "johto.gd", "evolution_descendants.gd"]:
        source = (DATA_DIR / filename).read_text(encoding="utf-8")
        for block in species_blocks(source):
            def num(field):
                match = re.search(r'"%s":\s*(-?\d+)' % field, block)
                return int(match.group(1)) if match else None
            def text(field):
                match = re.search(r'"%s":\s*"([^"]*)"' % field, block)
                return match.group(1) if match else ""
            form = num("form") or 0
            visible = '"catalog_visible": false' not in block
            if not visible or form != 0:
                continue
            entries.append({"id": num("id"), "name": text("name"),
                            "version": text("version"), "form": form})
    # Roster.all() keeps the first normal form for 252-493 and all forms for others.
    unique = {}
    for item in entries:
        unique.setdefault((int(item["id"]), int(item["form"])), item)
    return sorted(unique.values(), key=lambda row: row["id"])


def load_move_tables():
    moves = {int(row["id"]): row for row in read_csv("moves.csv")}
    names = {}
    for row in read_csv("move_names.csv"):
        if row["local_language_id"] == "12":
            names[int(row["move_id"])] = row["name"]
    return moves, names


def move_key_from_info(info: dict) -> str:
    return re.sub(r"[^a-z0-9]+", "_", info["identifier"]).strip("_")


def iter_move_bodies(source: str):
    marker = source.find("const MOVES")
    if marker < 0:
        return
    start = source.find("{", marker)
    depth, index, n = 0, start, len(source)
    key, key_start, body_start = None, -1, -1
    in_string = False
    escape = False
    while index < n:
        ch = source[index]
        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            index += 1
            continue
        if ch == '"':
            in_string = True
        elif ch == "{":
            depth += 1
            if depth == 2 and key is not None:
                body_start = index + 1
        elif ch == "}":
            if depth == 2 and body_start > 0:
                yield key, source[body_start:index]
                key, body_start = None, -1
            depth -= 1
            if depth == 0:
                break
        elif depth == 1 and ch == '"':
            pass
        if depth == 1 and not in_string and ch == '"' and key is None:
            # handled below by pre-scan
            pass
        index += 1


def parse_move_table(source: str) -> dict[str, str]:
    marker = source.find("const MOVES")
    if marker < 0:
        return {}
    start = source.find("{", marker)
    depth, index, n = 0, start, len(source)
    in_string = False
    escape = False
    key, body_start = None, -1
    result = {}
    while index < n:
        ch = source[index]
        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_string = False
            index += 1
            continue
        if ch == '"':
            if depth == 1 and key is None:
                cursor = index + 1
                text = []
                while cursor < n:
                    c = source[cursor]
                    if c == "\\":
                        cursor += 2
                        continue
                    if c == '"':
                        break
                    text.append(c)
                    cursor += 1
                key = "".join(text)
                index = cursor + 1
                continue
            in_string = True
        elif ch == "{":
            depth += 1
            if depth == 2 and key is not None:
                body_start = index + 1
        elif ch == "}":
            if depth == 2 and body_start > 0 and key is not None:
                result[key] = source[body_start:index]
                key, body_start = None, -1
            depth -= 1
            if depth == 0:
                break
        index += 1
    return result


def existing_move_keys():
    """Map official_move_id -> existing local key from the .gd move tables."""
    result = {}
    for filename in ["hoenn_sv.gd", "kanto.gd", "johto.gd", "gen34.gd"]:
        source = (DATA_DIR / filename).read_text(encoding="utf-8")
        for key, body in parse_move_table(source).items():
            official = re.search(r'"official_move_id"\s*:\s*(\d+)', body)
            if official:
                result.setdefault(int(official.group(1)), key)
    terrain = (ROOT / "scripts" / "playtest" / "terrain_moves.gd").read_text(encoding="utf-8")
    for key, body in parse_move_table(terrain).items():
        official = re.search(r'"official_move_id"\s*:\s*(\d+)', body)
        if official:
            result.setdefault(int(official.group(1)), key)
    return result


# Effects for moves missing from the hand-authored tables. Keys are PokeAPI identifiers.
# Fields other than text are copied into the generated move definition.
EFFECTS = {
    # ---- status moves ----
    "swords-dance": {"self_stages": {"attack": 2}},
    "flash": {"target_stages": {"accuracy": -1}},
    "dragon-cheer": {"self_stages": {"attack": 1, "special_attack": 1}, "text": "单打适配：提高自身物攻与特攻各 1 级。"},
    "tail-whip": {"target_stages": {"defense": -1}},
    "leer": {"target_stages": {"defense": -1}},
    "roar": {"status_effect": "force_out", "text": "清除目标的能力阶级变化。"},
    "sing": {"ailment": "睡眠"},
    "supersonic": {"ailment": "混乱"},
    "disable": {"ailment": "定身法"},
    "mist": {"status_effect": "mist", "text": "5 秒内保护自身不受对手的能力下降效果影响。"},
    "poison-powder": {"ailment": "中毒", "powder": True},
    "sleep-powder": {"ailment": "睡眠", "powder": True},
    "hypnosis": {"ailment": "睡眠"},
    "teleport": {"self_stages": {"evasion": 1}, "text": "单打适配：提高自身闪避 1 级。"},
    "mimic": {"status_effect": "mimic"},
    "recover": {"heal_fraction": 0.5, "healing": True},
    "minimize": {"self_stages": {"evasion": 2}},
    "confuse-ray": {"ailment": "混乱"},
    "withdraw": {"self_stages": {"defense": 1}},
    "haze": {"status_effect": "haze"},
    "reflect": {"status_effect": "screen", "screen": "反射壁"},
    "focus-energy": {"status_effect": "focus_energy"},
    "metronome": {"status_effect": "random_stage", "stage_amount": 1},
    "kinesis": {"target_stages": {"accuracy": -1}},
    "soft-boiled": {"heal_fraction": 0.5, "healing": True},
    "glare": {"ailment": "麻痹"},
    "poison-gas": {"ailment": "中毒"},
    "lovely-kiss": {"ailment": "睡眠"},
    "spore": {"ailment": "睡眠", "powder": True},
    "acid-armor": {"self_stages": {"defense": 2}},
    "rest": {"healing": True, "status_effect": "rest"},
    "conversion": {"status_effect": "conversion"},
    "substitute": {},
    "sketch": {"status_effect": "mimic"},
    "mind-reader": {"status_effect": "lock_on"},
    "conversion-2": {"self_stages": {"defense": 1}, "text": "单打适配：提高自身物防 1 级。"},
    "spite": {"ailment": "怨恨"},
    "scary-face": {"target_stages": {"speed": -2}},
    "sweet-kiss": {"ailment": "混乱"},
    "spikes": {"status_effect": "hazard", "hazard": "spikes"},
    "perish-song": {},
    "detect": {"status_vfx": "protect"},
    "lock-on": {"status_effect": "lock_on"},
    "endure": {"status_effect": "endure"},
    "milk-drink": {"heal_fraction": 0.5, "healing": True},
    "mean-look": {"ailment": "黑色目光"},
    "attract": {
        "ailment": "着迷",
        "bypass_substitute": True,
        "text": "只有异性目标会陷入着迷；同性、无性别或免疫时失败。可穿过替身。",
    },
    "sleep-talk": {"status_effect": "sleep_talk"},
    "heal-bell": {"status_effect": "heal_bell"},
    "pain-split": {"status_effect": "pain_split"},
    "morning-sun": {"heal_fraction": 0.5, "healing": True},
    "moonlight": {"heal_fraction": 0.5, "healing": True},
    "psych-up": {"status_effect": "psych_up"},
    "stockpile": {"self_stages": {"defense": 1, "special_defense": 1}, "text": "单打简化：提高自身物防与特防各 1 级。"},
    "swallow": {"heal_fraction": 0.33, "healing": True, "text": "单打简化：回复自身最大 HP 的 1/3。"},
    "torment": {"ailment": "无理取闹"},
    "flatter": {"target_stages": {"special_attack": 1}, "ailment": "混乱"},
    "will-o-wisp": {"ailment": "灼伤"},
    "memento": {"target_stages": {"attack": -2, "special_attack": -2}, "text": "大幅降低目标物攻与特攻各 2 级。"},
    "follow-me": {"self_stages": {"defense": 1}, "text": "单打适配：提高自身物防 1 级。"},
    "taunt": {"ailment": "挑衅"},
    "helping-hand": {"self_stages": {"special_attack": 1}, "text": "单打适配：提高自身特攻 1 级。"},
    "trick": {"status_effect": "trick"},
    "role-play": {"status_effect": "role_play"},
    "wish": {"heal_fraction": 0.25, "healing": True, "text": "单打试调：立即回复自身最大 HP 的 1/4。"},
    "magic-coat": {"status_effect": "magic_coat"},
    "recycle": {"status_effect": "recycle"},
    "yawn": {"ailment": "瞌睡"},
    "skill-swap": {"status_effect": "skill_swap"},
    "imprison": {},
    "grudge": {"ailment": "怨恨", "text": "单打简化：减少目标最近使用招式的 2 点 PP。"},
    "tail-glow": {"self_stages": {"special_attack": 3}},
    "feather-dance": {"target_stages": {"attack": -2}},
    "teeter-dance": {"ailment": "混乱"},
    "slack-off": {"heal_fraction": 0.5, "healing": True},
    "aromatherapy": {"status_effect": "heal_bell"},
    "fake-tears": {"target_stages": {"special_defense": -2}},
    "tickle": {"target_stages": {"attack": -1, "defense": -1}},
    "cosmic-power": {"self_stages": {"defense": 1, "special_defense": 1}},
    "block": {"ailment": "黑色目光"},
    "howl": {"self_stages": {"attack": 1}},
    "bulk-up": {"self_stages": {"attack": 1, "defense": 1}},
    "dragon-dance": {"self_stages": {"attack": 1, "speed": 1}},
    "gravity": {"status_effect": "gravity"},
    "healing-wish": {"heal_fraction": 0.5, "healing": True},
    "tailwind": {"self_stages": {"speed": 2}},
    "acupressure": {"status_effect": "random_stage", "stage_amount": 2},
    "psycho-shift": {"status_effect": "psycho_shift"},
    "power-trick": {"self_stages": {"attack": 1, "defense": 1}, "text": "单打简化：提高自身物攻与物防各 1 级。"},
    "power-swap": {"status_effect": "power_swap"},
    "guard-swap": {"status_effect": "guard_swap"},
    "toxic-spikes": {"status_effect": "hazard", "hazard": "toxic_spikes"},
    "heart-swap": {"status_effect": "heart_swap"},
    "magnet-rise": {"self_stages": {"evasion": 1}, "text": "单打适配：提高自身闪避 1 级。"},
    "rock-polish": {"self_stages": {"speed": 2}},
    "switcheroo": {"status_effect": "trick"},
    "nasty-plot": {"self_stages": {"special_attack": 2}},
    "trick-room": {"self_stages": {"speed": 1}, "text": "单打简化：提高自身速度 1 级。"},
    "stealth-rock": {"status_effect": "hazard", "hazard": "stealth_rock"},
    "defend-order": {"self_stages": {"defense": 1, "special_defense": 1}},
    "lunar-dance": {"heal_fraction": 0.5, "healing": True, "status_effect": "heal_bell"},
    "dark-void": {"ailment": "睡眠"},
    "wide-guard": {"status_vfx": "protect"},
    "guard-split": {"status_effect": "guard_split"},
    "power-split": {"status_effect": "power_split"},
    "wonder-room": {"self_stages": {"special_defense": 1}, "text": "单打简化：提高自身特防 1 级。"},
    "autotomize": {"self_stages": {"speed": 2}},
    "rage-powder": {"self_stages": {"defense": 1}, "text": "单打适配：提高自身物防 1 级。"},
    "magic-room": {"target_stages": {"special_attack": -1}, "text": "单打简化：降低目标特攻 1 级。"},
    "quiver-dance": {"self_stages": {"special_attack": 1, "special_defense": 1, "speed": 1}},
    "soak": {"status_effect": "soak"},
    "coil": {"self_stages": {"attack": 1, "defense": 1, "accuracy": 1}},
    "simple-beam": {"target_stages": {"special_defense": -1}, "text": "单打简化：降低目标特防 1 级。"},
    "after-you": {"self_stages": {"speed": 1}, "text": "单打适配：提高自身速度 1 级。"},
    "quick-guard": {"status_vfx": "protect"},
    "ally-switch": {"self_stages": {"evasion": 1}, "text": "单打适配：提高自身闪避 1 级。"},
    "quash": {"target_stages": {"speed": -1}},
    "reflect-type": {"status_effect": "reflect_type"},
    "work-up": {"self_stages": {"attack": 1, "special_attack": 1}},
    "cotton-guard": {"self_stages": {"defense": 3}},
    "noble-roar": {"target_stages": {"attack": -1, "special_attack": -1}},
    "parting-shot": {"target_stages": {"attack": -1, "special_attack": -1}},
    "flower-shield": {"self_stages": {"defense": 1}},
    "play-nice": {"target_stages": {"attack": -1}},
    "confide": {"target_stages": {"special_attack": -1}},
    "spiky-shield": {"status_vfx": "protect"},
    "aromatic-mist": {"self_stages": {"special_defense": 1}},
    "eerie-impulse": {"target_stages": {"special_attack": -2}},
    "venom-drench": {"target_stages": {"attack": -1, "special_attack": -1, "speed": -1}},
    "magnetic-flux": {"self_stages": {"defense": 1, "special_defense": 1}},
    "baby-doll-eyes": {"target_stages": {"attack": -1}},
    "strength-sap": {"heal_fraction": 0.5, "healing": True, "target_stages": {"attack": -1}},
    "laser-focus": {"status_effect": "focus_energy"},
    "aurora-veil": {"status_effect": "screen", "screen": "极光幕"},
    "tearful-look": {"target_stages": {"attack": -1, "special_attack": -1}},
    "stuff-cheeks": {"heal_fraction": 0.5, "healing": True, "self_stages": {"defense": 1}},
    "court-change": {"self_stages": {"defense": 1}, "text": "单打简化：提高自身物防 1 级。"},
    "life-dew": {"heal_fraction": 0.25, "healing": True},
    "coaching": {"self_stages": {"attack": 1, "defense": 1}},
    "power-shift": {"self_stages": {"attack": 1, "defense": 1}, "text": "单打简化：提高自身物攻与物防各 1 级。"},
    "lunar-blessing": {"heal_fraction": 0.5, "healing": True, "status_effect": "heal_bell"},
    "shed-tail": {"self_stages": {"speed": 1}, "text": "单打简化：提高自身速度 1 级。"},
    "chilly-reception": {"weather": "snow", "status_effect": "weather"},
    "tidy-up": {"self_stages": {"attack": 1, "speed": 1}},
    # ---- physical moves ----
    "pay-day": {},
    "vice-grip": {},
    "guillotine": {"ohko": True},
    "bind": {"ailment": "束缚", "primary_ailment": True, "effect_chance": 100},
    "horn-drill": {"ohko": True},
    "submission": {"recoil_fraction": 0.25},
    "low-kick": {"low_kick_power": True},
    "seismic-toss": {"fixed_level_damage": True},
    "strength": {},
    "fissure": {"ohko": True, "grounded_target": True},
    "skull-bash": {"self_stages": {"defense": 1}, "stage_chance": 100, "text": "造成伤害后提高自身物防 1 级。"},
    "bonemerang": {"contact_hits": 2, "accuracy": 90},
    "super-fang": {"half_current_hp": True},
    "triple-kick": {"contact_hits": 3, "text": "连续攻击 3 次，每次威力 10。"},
    "reversal": {"flail_power": True},
    "bone-rush": {"official_secondary": {"min_hits": 2, "max_hits": 5}},
    "present": {"power": 40, "text": "单打试调：造成 40 威力伤害。"},
    "sacred-fire": {"ailment": "灼伤", "effect_chance": 50},
    "rapid-spin": {"self_stages": {"speed": 1}, "stage_chance": 100},
    "vital-throw": {"always_hits": True},
    "extreme-speed": {},
    "beat-up": {"power": 60, "text": "单打试调：造成 60 威力伤害。"},
    "revenge": {},
    "arm-thrust": {"official_secondary": {"min_hits": 2, "max_hits": 5}},
    "ice-ball": {},
    "icicle-spear": {"kind": "projectile", "width": 24, "speed": 2500, "aerial": True,
                      "hit_weights": {2: 35, 3: 35, 4: 15, 5: 15}, "shot_interval": 5},
    "volt-tackle": {"recoil_fraction": 0.33333333333333, "ailment": "麻痹", "effect_chance": 10},
    "gyro-ball": {"gyro_ball_power": True},
    "fling": {"power": 60, "text": "单打试调：造成 60 威力伤害。"},
    "bullet-punch": {},
    "crush-grip": {"crush_grip_power": True},
    "storm-throw": {"always_crit": True},
    "circle-throw": {},
    "dual-chop": {"contact_hits": 2},
    "heat-crash": {"weight_ratio_power": True},
    "icicle-crash": {"official_secondary": {"flinch_chance": 30}},
    "nuzzle": {"ailment": "麻痹", "effect_chance": 100},
    "power-up-punch": {"self_stages": {"attack": 1}, "stage_chance": 100},
    "first-impression": {},
    "spirit-shackle": {"ailment": "黑色目光", "primary_ailment": True, "effect_chance": 100},
    "darkest-lariat": {},
    "brutal-swing": {},
    "stomping-tantrum": {},
    "body-press": {"uses_defense_for_attack": True},
    "drum-beating": {"target_stages": {"speed": -1}, "stage_chance": 100},
    "pyro-ball": {"ailment": "灼伤", "effect_chance": 10},
    "breaking-swipe": {"target_stages": {"attack": -1}, "stage_chance": 100},
    "branch-poke": {},
    "meteor-assault": {"kind": "projectile", "recharge_frames": 90, "text": "造成伤害后需回气 1.5 秒，不能行动或主动换人。"},
    "psyshield-bash": {"self_stages": {"defense": 1}, "stage_chance": 100},
    "stone-axe": {"sets_hazard": "stealth_rock", "text": "造成伤害后在对手场地布置隐形岩（单打简化：对手换人时受伤）。"},
    "barb-barrage": {"ailment": "中毒", "effect_chance": 50},
    "raging-bull": {"breaks_screens": True, "text": "造成伤害并破坏对手的反射壁、光墙与极光幕。"},
    "hyper-drill": {},
    "rage-fist": {},
    "comeuppance": {"power": 60, "text": "单打试调：造成 60 威力伤害。"},
    "aqua-cutter": {"official_secondary": {"crit_rate": 1}},
    # ---- special moves ----
    "smog": {"ailment": "中毒", "effect_chance": 40},
    "bubble": {"target_stages": {"speed": -1}, "stage_chance": 10},
    "aeroblast": {"official_secondary": {"crit_rate": 1}},
    "octazooka": {"target_stages": {"accuracy": -1}, "stage_chance": 50},
    "spit-up": {"power": 60, "text": "单打试调：造成 60 威力伤害。"},
    "overheat": {"self_attack_stages_on_hit": {"special_attack": -2}, "text": "造成伤害后自身特攻大幅下降 2 级。"},
    "sheer-cold": {"ohko": True},
    "grass-knot": {"low_kick_power": True},
    "ominous-wind": {"self_stages": {"attack": 1, "defense": 1, "special_attack": 1,
                                      "special_defense": 1, "speed": 1}, "stage_chance": 10},
    "electro-ball": {"electro_ball_power": True},
    "stored-power": {"stored_power": True},
    "electroweb": {"target_stages": {"speed": -1}, "stage_chance": 100},
    "psystrike": {"uses_physical_defense": True},
    "fairy-wind": {},
    "infestation": {"ailment": "束缚", "primary_ailment": True, "effect_chance": 100},
    "sparkling-aria": {},
    "snipe-shot": {"official_secondary": {"crit_rate": 1}},
    "steel-beam": {"self_hp_cost_fraction": 0.5, "text": "造成伤害后损失自身最大 HP 的 50%。"},
    "twin-beam": {"kind": "projectile", "width": 24, "speed": 2500, "aerial": True,
                  "hit_weights": {2: 100}, "shot_interval": 5},
}


# Effect descriptions for generated status moves whose engine branch is keyed by
# existing move name or a generic status effect. They document the single-battle
# adaptation actually implemented by battle.gd.
STATUS_TEXT = {
    "mimic": "复制目标最近使用的招式，替换自身当前招式。",
    "haze": "清除场上双方所有能力变化。",
    "focus-energy": "集中精神，提高自身击中要害的概率。",
    "metronome": "单打试调：随机提高自身一项能力 1 级。",
    "rest": "陷入睡眠并回复全部 HP 与异常状态。",
    "conversion": "将自身属性变为自身第一个招式的属性。",
    "substitute": "消耗自身最大 HP 的 1/4 制造替身，替身承受伤害直到消失。",
    "sketch": "单打适配：复制目标最近使用的招式，替换自身当前招式。",
    "mind-reader": "单打适配：锁定目标并提高自身命中 1 级。",
    "spikes": "在对手场地撒下撒菱，使换入的对手受伤（最多 3 层）。",
    "perish-song": "使场上全部宝可梦陷入灭亡之歌，倒计时结束后倒下。",
    "detect": "短暂保护自身，抵挡对手的攻击。",
    "lock-on": "单打适配：锁定目标并提高自身命中 1 级。",
    "endure": "短时间内受到致命伤害时保留 1 HP。",
    "sleep-talk": "睡眠中回复自身最大 HP 的 25%（单打简化）。",
    "heal-bell": "治愈自身与同伴的异常状态。",
    "pain-split": "将自身与目标的当前 HP 平均化。",
    "psych-up": "复制目标的能力变化。",
    "trick": "交换自身与目标的携带物。",
    "role-play": "复制目标的特性。",
    "magic-coat": "短时间内将对手以自身为目标的反射类变化招式反弹回去。",
    "recycle": "回收自身最近消耗的携带物。",
    "skill-swap": "交换自身与目标的特性。",
    "imprison": "封印对手与自身都学会的招式，使对手无法使用。",
    "aromatherapy": "治愈自身与同伴的异常状态。",
    "gravity": "单打适配：提高自身命中 1 级。",
    "acupressure": "单打适配：随机大幅提高自身一项能力 2 级。",
    "psycho-shift": "将自身的异常状态转移给目标。",
    "power-swap": "交换自身与目标的物攻与特攻能力变化。",
    "guard-swap": "交换自身与目标的物防与特防能力变化。",
    "toxic-spikes": "在对手场地撒下毒菱，使换入的对手陷入中毒（2 层为剧毒）。",
    "heart-swap": "交换自身与目标的全部能力变化。",
    "switcheroo": "交换自身与目标的携带物。",
    "stealth-rock": "在对手场地布置隐形岩，使换入的对手受到伤害。",
    "wide-guard": "单打适配：短时间内保护自身，抵挡对手的攻击。",
    "guard-split": "将自身与目标的物防与特防能力变化取平均后平分。",
    "power-split": "将自身与目标的物攻与特攻能力变化取平均后平分。",
    "soak": "将目标的属性变为水属性。",
    "quick-guard": "单打适配：短时间内保护自身，抵挡对手的攻击。",
    "reflect-type": "将自身属性变为目标的第一个属性。",
    "spiky-shield": "单打适配：短时间内保护自身，抵挡对手的攻击。",
    "laser-focus": "集中精神，提高自身击中要害的概率。",
}


def stat_summary(stages: dict) -> str:
    parts = []
    for stat, amount in stages.items():
        if amount:
            parts.append("%s %+d 级" % (STAT_NAMES.get(stat, stat), amount))
    return "、".join(parts)


def compose_text(entry: dict) -> str:
    if entry.get("text"):
        return entry["text"]
    category = entry["category"]
    pieces = []
    if category == "status":
        if entry.get("heal_fraction"):
            pieces.append("回复自身最大 HP 的 %d%%。" % round(entry["heal_fraction"] * 100))
        affect = entry.get("target_stages")
        if affect and entry.get("self_stages"):
            pieces.append("自身%s，目标%s。" % (stat_summary(entry["self_stages"]), stat_summary(affect)))
        elif affect:
            pieces.append("使目标%s。" % stat_summary(affect))
        elif entry.get("self_stages"):
            pieces.append("使自身%s。" % stat_summary(entry["self_stages"]))
        if entry.get("ailment") and entry["ailment"] not in ("束缚", "黑色目光", "怨恨"):
            chance = entry.get("effect_chance", 100)
            pieces.append("使目标陷入%s%s。" % (entry["ailment"],
                          "" if chance >= 100 else "（%d%%）" % chance))
        elif entry.get("ailment"):
            pieces.append("使目标陷入%s。" % entry["ailment"])
        if entry.get("status_effect") in ("screen",):
            pieces.append("展开%s。" % entry.get("screen", "屏障"))
        if entry.get("weather") == "snow":
            pieces.append("将天气变为下雪。")
        if not pieces:
            pieces.append("变化招式。")
        return "".join(pieces)
    if entry.get("fixed_level_damage"):
        pieces.append("伤害等于自身等级。")
    elif entry.get("half_current_hp"):
        pieces.append("造成目标当前 HP 一半的伤害。")
    elif entry.get("ohko"):
        pieces.append("一击必杀；命中率 30%，对等级高于自身的对手无效。")
    elif entry.get("low_kick_power"):
        pieces.append("威力随目标体重提高（20–120）。")
    elif entry.get("gyro_ball_power") or entry.get("electro_ball_power"):
        pieces.append("威力随双方速度差提高。")
    elif entry.get("stored_power"):
        pieces.append("威力随自身有利能力阶级提高。")
    elif entry.get("weight_ratio_power"):
        pieces.append("威力随自身相对目标体重提高。")
    elif entry.get("crush_grip_power"):
        pieces.append("威力随目标剩余 HP 提高。")
    elif entry.get("contact_hits"):
        pieces.append("连续攻击 %d 次。" % entry["contact_hits"])
    elif entry.get("hit_weights", {}).keys() == {2}:
        pieces.append("连续攻击 2 次。")
    elif "hit_weights" in entry:
        pieces.append("攻击 2–5 次。")
    elif entry.get("official_secondary", {}).get("max_hits") == 5:
        pieces.append("攻击 2–5 次。")
    if entry.get("drain_fraction"):
        pieces.append("回复造成伤害的 %d%%。" % round(entry["drain_fraction"] * 100))
    if entry.get("recoil_fraction"):
        pieces.append("自身承受造成伤害的 %d%% 作为反作用力。" % round(entry["recoil_fraction"] * 100))
    if entry.get("self_hp_cost_fraction"):
        pieces.append("损失自身最大 HP 的 %d%%。" % round(entry["self_hp_cost_fraction"] * 100))
    if entry.get("recharge_frames"):
        pieces.append("使用后回气 %.1f 秒。" % (entry["recharge_frames"] / 60.0))
    if entry.get("ailment"):
        chance = entry.get("effect_chance", 100)
        pieces.append("有 %d%% 概率使目标陷入%s。" % (chance, entry["ailment"]))
    hit_stages = entry.get("target_stages")
    if hit_stages:
        chance = entry.get("stage_chance", 100)
        pieces.append("有 %d%% 概率使目标%s。" % (chance, stat_summary(hit_stages)))
    self_hit = entry.get("self_stages") or entry.get("self_attack_stages_on_hit")
    if self_hit:
        chance = entry.get("stage_chance", 100)
        pieces.append("有 %d%% 概率使自身%s。" % (chance, stat_summary(self_hit)))
    if entry.get("official_secondary", {}).get("flinch_chance"):
        pieces.append("有 %d%% 概率使目标畏缩。" % entry["official_secondary"]["flinch_chance"])
    if entry.get("official_secondary", {}).get("crit_rate"):
        pieces.append("容易击中要害。")
    if entry.get("always_crit"):
        pieces.append("必定击中要害。")
    if entry.get("sets_hazard") == "stealth_rock":
        pieces.append("并在对手场地布置隐形岩。")
    if entry.get("breaks_screens"):
        pieces.append("并破坏对手的屏障。")
    if not pieces:
        pieces.append("造成伤害，无附加效果。")
    return "".join(pieces)


def build_learnsets(sp, moves, names):
    pokemon_moves = defaultdict(lambda: defaultdict(list))
    for row in read_csv("pokemon_moves.csv"):
        pokemon_moves[int(row["pokemon_id"])][int(row["version_group_id"])].append(row)
    existing = existing_move_keys()
    species_out = {}
    audit = []
    for row in sp:
        dex = int(row["id"])
        version = row["version"] or "Scarlet/Violet"
        group = VERSION_GROUP_BY_LABEL.get(version, DEFAULT_GROUP)
        records = []
        seen = set()
        for raw in pokemon_moves.get(dex, {}).get(group, []):
            mid = int(raw["move_id"])
            if mid not in moves:
                continue
            key = existing.get(mid) or move_key_from_info(moves[mid])
            method_id = raw["pokemon_move_method_id"]
            level = int(raw["level"] or 0)
            method = {"1": "level", "2": "egg", "3": "tutor", "4": "tm",
                      "13": "reminder", "6": "egg"}.get(method_id)
            extra = {}
            if method is None:
                method = "unverified_form_change" if method_id == "10" else "unverified"
            elif method == "level" and level == 0:
                method = "evolution"
            if method in ("level",) and (level < 1 or level > 100):
                extra["invalid_level"] = level
            if method == "unverified_form_change":
                extra["source_method_id"] = method_id
            unique_key = (key, method, level if method == "level" else 0)
            if unique_key in seen:
                continue
            seen.add(unique_key)
            record = {"move": key, "method": method, "version": version,
                      "source": "pokeapi_pokemon_moves_csv"}
            if method in ("level", "evolution"):
                record["level"] = level
            record.update(extra)
            records.append(record)
        species_out[str(dex)] = {
            "runtime_id": dex, "dex_id": dex, "form": 0, "name": row["name"],
            "version": version, "version_group_id": group,
            "source": "pokeapi_pokemon_moves_csv", "records": records,
        }
        free = set()
        for rec in records:
            if rec["method"] in ("level", "evolution", "reminder", "egg", "tutor"):
                if rec["method"] == "level" and not (1 <= rec.get("level", 0) <= 100) and "invalid_level" in rec:
                    continue
                free.add(rec["move"])
        audit.append((dex, row["name"], version, len(records), len(free)))
    data = {
        "schema_version": 1,
        "data_revision": DATA_REVISION,
        "default_version": "Scarlet/Violet",
        "sources": {
            "pokeapi_pokemon_moves_csv": {
                "url": SOURCE_URL + "/pokemon_moves.csv",
                "revision": DATA_REVISION,
                "fields": "pokemon_id, version_group_id, move_id, pokemon_move_method_id, level",
            },
            "pokeapi_moves_csv": {"url": SOURCE_URL + "/moves.csv", "revision": DATA_REVISION},
            "pokeapi_move_names_csv": {"url": SOURCE_URL + "/move_names.csv", "revision": DATA_REVISION},
            "project_versions": {
                "url": "res://assets/pokemon/data/*.gd",
                "revision": "roster-species-version-field-2026-12-22",
                "note": "Each visible normal form uses its declared version; blank defaults to Scarlet/Violet.",
            },
        },
        "species": species_out,
    }
    return data, audit


def build_missing_moves(moves, names, existing, learnset_data):
    free_moves = set()
    all_known_moves = set()
    method_tags = defaultdict(set)
    for species in learnset_data["species"].values():
        for rec in species["records"]:
            if rec["method"] == "unverified_form_change":
                continue
            if rec["method"] == "level" and "invalid_level" in rec:
                continue
            all_known_moves.add(rec["move"])
            if rec["method"] in ("level", "evolution", "reminder", "egg", "tutor"):
                free_moves.add(rec["move"])
                method_tags[rec["move"]].add(rec["method"])
    # Art-specific authored delivery/secondary mechanics are not recoverable from CSV.
    # Updates to power, PP, accuracy and source move metadata still flow from upstream.
    signatures = json.loads(Path(__file__).with_name("starter_signature_overrides.json").read_text(encoding="utf-8"))
    dedicated = json.loads(Path(__file__).with_name("voice_vacuum_speed_overrides.json").read_text(encoding="utf-8"))
    dedicated.update(json.loads(Path(__file__).with_name("kinetic_six_overrides.json").read_text(encoding="utf-8")))
    dedicated.update(json.loads(Path(__file__).with_name("starter_ultimate_overrides.json").read_text(encoding="utf-8")))
    out = {}
    missing = []
    for mid, info in moves.items():
        key = existing.get(mid) or move_key_from_info(info)
        if key not in all_known_moves:
            continue
        if mid in existing:
            continue
        category = CATEGORY_NAMES.get(info["damage_class_id"], "status")
        cfg = dict(EFFECTS.get(info["identifier"], {}))
        if category == "status" and info["identifier"] in STATUS_TEXT:
            cfg["text"] = STATUS_TEXT[info["identifier"]]
        entry = {
            "official_move_id": mid,
            "name": NAME_OVERRIDES.get(mid, names.get(mid, info["identifier"].replace("-", " ").title())),
            "type": TYPE_NAMES.get(info["type_id"], "normal"),
            "category": category,
            "power": int(cfg.get("power", info["power"] or 0)),
            "accuracy": int(info["accuracy"]) if info["accuracy"] else 0,
            "pp": int(info["pp"] or 1),
            "priority": int(info["priority"] or 0),
            "official_effect_id": int(info["effect_id"] or 0),
            "official_effect_chance": int(info["effect_chance"] or 0),
            "placeholder_fx": True,
            "source": "pokeapi_moves_csv+project_generic_runtime",
        }
        if entry["accuracy"] == 0 and category != "status":
            entry["always_hits"] = True
        if category == "status":
            entry["kind"] = "status"
            entry["windup"] = 0.24
            entry["recovery"] = 0.18
            entry["stamina"] = 8.0
        elif category == "physical":
            entry["kind"] = cfg.get("kind", "melee")
            power = entry["power"]
            entry["windup"] = round(min(0.42, 0.10 + power / 520.0), 3) if power else 0.16
            entry["recovery"] = round(min(0.34, 0.14 + power / 680.0), 3)
            entry["stamina"] = float(max(8, min(26, round(5 + power * 0.11))))
            if entry["kind"] in ("melee", "dash"):
                entry["reach"] = 60.0
                entry["width"] = 38.0
        else:
            entry["kind"] = cfg.get("kind", "projectile")
            power = entry["power"]
            entry["windup"] = round(min(0.48, 0.20 + power / 560.0), 3) if power else 0.24
            entry["recovery"] = round(min(0.32, 0.13 + power / 720.0), 3)
            entry["stamina"] = float(max(9, min(28, round(6 + power * 0.12))))
            entry["width"] = float(cfg.get("width", 28.0))
            entry["speed"] = float(cfg.get("speed", 2500.0))
            if entry["kind"] == "projectile":
                entry["aerial"] = True
        for key_name, value in cfg.items():
            if key_name in ("power", "kind", "width", "speed", "aerial", "text"):
                continue
            entry[key_name] = value
        if cfg.get("kind") == "projectile" and category == "special":
            entry["width"] = float(cfg.get("width", 28.0))
            entry["speed"] = float(cfg.get("speed", 2500.0))
            entry["aerial"] = True
        if cfg.get("kind") == "projectile" and category == "physical":
            entry["width"] = float(cfg.get("width", 28.0))
            entry["speed"] = float(cfg.get("speed", 2500.0))
            entry["aerial"] = True
        # Secondary-only container for flinch/crit/multi-hit fields.
        secondary = dict(entry.get("official_secondary", {}))
        if "flinch_chance" in cfg and "flinch_chance" not in secondary:
            secondary["flinch_chance"] = cfg["flinch_chance"]
        if "crit_rate" in cfg and "crit_rate" not in secondary:
            secondary["crit_rate"] = cfg["crit_rate"]
        if "min_hits" in cfg and "min_hits" not in secondary:
            secondary["min_hits"] = cfg["min_hits"]
        if "max_hits" in cfg and "max_hits" not in secondary:
            secondary["max_hits"] = cfg["max_hits"]
        if secondary:
            entry["official_secondary"] = secondary
        if category == "status" and (entry.get("accuracy", 0) > 0 or "target_stages" in entry
                                     or "ailment" in entry) and "reflectable" not in cfg:
            entry["reflectable"] = True
        entry["effect_text"] = compose_text({**entry, **cfg})
        if key in signatures:
            entry.pop("placeholder_fx", None)
            entry["source"] = "pokeapi_moves_csv+project_starter_signature"
            entry["starter_signature"] = True
            for param, value in signatures[key].items():
                if value is None:
                    entry.pop(param, None)
                else:
                    entry[param] = value
        if key in dedicated:
            entry.pop("placeholder_fx", None)
            entry["source"] = "pokeapi_moves_csv+project_voice_vacuum_speed"
            entry.update(dedicated[key])
            if entry.get("frenzy_enclosure") or entry.get("blast_burn_field"):
                # V2 uses an actual arena-local ring, never a linear projectile.
                entry.pop("speed", None)
                entry.pop("width", None)
        out[key] = entry
        if key in signatures or key in dedicated:
            continue  # The generated missing-effects report must not call these placeholders.
        missing.append((key, entry["name"], category, entry["kind"], entry["effect_text"]))
    return out, sorted(free_moves, key=lambda m: m), missing


def main():
    sp = parse_species()
    moves, names = load_move_tables()
    existing = existing_move_keys()
    learnset_data, audit = build_learnsets(sp, moves, names)
    LEARNSET_OUT.write_text(json.dumps(learnset_data, ensure_ascii=False, separators=(",", ":")),
                            encoding="utf-8")
    generated, free_moves, missing = build_missing_moves(moves, names, existing, learnset_data)
    MOVES_OUT.write_text(json.dumps({
        "schema_version": 1,
        "data_revision": DATA_REVISION,
        "generated_from": {"moves": "pokeapi_moves_csv", "names": "pokeapi_move_names_csv"},
        "moves": generated,
    }, ensure_ascii=False, indent=1), encoding="utf-8")
    lines = ["# 对战招式池与通用占位特效", "",
             "本文件由 `scripts/tools/build_battle_learnsets.py` 根据离线 PokeAPI CSV 缓存生成。",
             "数据修订 `%s`；来源 %s。" % (DATA_REVISION, SOURCE_URL), "",
             "- 目录条目：%d" % len(sp),
             "- 免费招式去重总数：%d" % len(free_moves),
             "- 生成或补齐运行时定义的缺少招式：%d（全部使用通用占位特效，不限制选择）" % len(generated), ""]
    lines.append("## 生成运行时定义的招式")
    lines.append("")
    for key, name, cat, kind, text in missing:
        lines.append("- `%s` %s  %s／%s  %s" % (key, name, cat, kind, text))
    lines.append("")
    lines.append("## 版本规则")
    lines.append("")
    lines.append("条目自身声明的版本取对应版本组；未声明版本默认《朱／紫》。升级 0 级条目记为进化招式，"
                 "回忆、遗传与教学均开放，仅招式机（TM）保持锁定，无法核实的途径单列不开放。")
    REPORT_OUT.parent.mkdir(parents=True, exist_ok=True)
    REPORT_OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("species", len(sp), "free_moves", len(free_moves), "generated", len(generated))
    print("learnset size", LEARNSET_OUT.stat().st_size, "moves size", MOVES_OUT.stat().st_size)


if __name__ == "__main__":
    main()
