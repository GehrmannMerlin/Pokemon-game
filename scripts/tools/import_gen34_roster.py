"""Build normal-form Hoenn and Sinnoh species data from PokeAPI source tables."""
from __future__ import annotations

import csv
import json
import re
import time
import urllib.error
import urllib.request
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".godot" / "gen34_source_cache"
DATA_OUT = ROOT / "assets" / "pokemon" / "data" / "gen34.gd"
ROSTER_PLAN = ROOT / "roster_plan.json"
ROSTER_DUMP = ROOT / "roster_dump.json"
DOC_OUT = ROOT / "docs" / "第三第四世代试玩数据.md"
ABILITY_IDS_OUT = ROOT / "assets" / "pokemon" / "data" / "ability_ids.gd"
CSV_NAMES = ("pokemon.csv", "pokemon_species.csv", "pokemon_species_names.csv", "pokemon_stats.csv",
             "pokemon_types.csv", "pokemon_abilities.csv", "pokemon_moves.csv", "pokemon_evolution.csv",
             "moves.csv", "move_names.csv", "abilities.csv", "ability_names.csv", "types.csv", "type_names.csv",
             "growth_rates.csv", "items.csv", "item_names.csv")
BASE = "https://raw.githubusercontent.com/PokeAPI/pokeapi/master/data/v2/csv/"
SHOWDOWN_POKEDEX = "https://raw.githubusercontent.com/smogon/pokemon-showdown/master/data/pokedex.ts"
REGIONS = {**{i: (3, "Pokémon Emerald") for i in range(252, 387)},
           **{i: (4, "Pokémon Platinum") for i in range(387, 494)}}
VERSION_GROUP = {"sv": 25, "bdsp": 23, "emerald": 6, "platinum": 9}
TYPE_IDS = {"normal": 1, "fighting": 2, "flying": 3, "poison": 4, "ground": 5, "rock": 6,
            "bug": 7, "ghost": 8, "steel": 9, "fire": 10, "water": 11, "grass": 12,
            "electric": 13, "psychic": 14, "ice": 15, "dragon": 16, "dark": 17, "fairy": 18}
OLD_FILES = ("hoenn_sv.gd", "starters_sv.gd", "kanto.gd", "evolution_descendants.gd", "johto.gd")
FALLBACK_POWER = {"physical": 60, "special": 60, "status": 0}


def fetch(name: str) -> str:
    path = CACHE / name
    if path.exists() and path.stat().st_size > 100:
        return path.read_text(encoding="utf-8-sig")
    request = urllib.request.Request(BASE + name, headers={"User-Agent": "PokemonGame source-table importer"})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                text = response.read().decode("utf-8-sig")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8", newline="")
            return text
        except (urllib.error.URLError, TimeoutError, OSError):
            if attempt == 4:
                raise
            time.sleep(attempt + 1)
    raise RuntimeError(name)


def table(name: str) -> list[dict[str, str]]:
    return list(csv.DictReader(fetch(name).splitlines()))


def showdown_sprite_ids() -> dict[int, str]:
    cache = CACHE / "showdown_pokedex.ts"
    if not cache.exists():
        request = urllib.request.Request(SHOWDOWN_POKEDEX, headers={"User-Agent": "PokemonGame roster importer"})
        with urllib.request.urlopen(request, timeout=60) as response:
            cache.write_bytes(response.read())
    source = cache.read_text(encoding="utf-8")
    result: dict[int, str] = {}
    entries = re.finditer(r"(?m)^\t([a-z0-9]+): \{\n(.*?)(?=^\t[a-z0-9]+: \{\n|^\};)", source, re.S)
    for match in entries:
        slug, body = match.groups()
        number = re.search(r"(?m)^\t\tnum: (\d+),$", body)
        name = re.search(r'(?m)^\t\tname: "([^"]+)"[,]?$', body)
        if number and name:
            dex = int(number.group(1))
            if dex in REGIONS:
                result.setdefault(dex, slug)
    if any(dex not in result for dex in REGIONS):
        raise ValueError("Showdown Pokedex source did not identify every Gen 3/4 base-form slug")
    return result


def gd(value) -> str:
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"))


def species_objects(source: str) -> list[str]:
    array = re.search(r"const SPECIES[^\n]*=\s*\[", source)
    if not array:
        return []
    objects: list[str] = []
    array_depth = 1
    object_depth = 0
    object_start = -1
    quoted = False
    escaped = False
    for index in range(array.end(), len(source)):
        char = source[index]
        if quoted:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                quoted = False
            continue
        if char == '"':
            quoted = True
        elif char == "[":
            array_depth += 1
        elif char == "]":
            array_depth -= 1
            if array_depth == 0:
                break
        elif char == "{":
            if array_depth == 1 and object_depth == 0:
                object_start = index
            object_depth += 1
        elif char == "}":
            object_depth -= 1
            if array_depth == 1 and object_depth == 0 and object_start >= 0:
                objects.append(source[object_start:index + 1])
                object_start = -1
    return objects


def update_ability_ids(required: set[int], labels: dict[int, str]) -> dict[int, str]:
    source = ABILITY_IDS_OUT.read_text(encoding="utf-8")
    block = re.search(r"const NAMES := \{(.*?)\n\}", source, re.S)
    if not block:
        raise ValueError("Could not find AbilityIds.NAMES dictionary")
    current = {int(number): label for number, label in re.findall(r'(?m)^\s*(\d+):\s*"([^"]+)"', block.group(1))}
    for ability_id in sorted(required):
        if ability_id not in current and labels.get(ability_id):
            current[ability_id] = labels[ability_id]
    body = "\n".join(f"\t{ability_id}: {gd(label)}," for ability_id, label in sorted(current.items()))
    updated = source[:block.start(1)] + "\n" + body + source[block.end(1):]
    ABILITY_IDS_OUT.write_text(updated, encoding="utf-8", newline="\n")
    return current


def nonempty_number(value: str, fallback=0) -> int:
    return int(value) if value not in (None, "") else fallback


def write_docs(rows: list[dict], move_table: dict[int, dict], move_names: dict[int, str],
               chain_by_id: dict[int, int], external_moves: dict[int, set[int]],
               species_names: dict[int, str]) -> None:
    docs = [
        "# 第三、第四世代试玩数据",
        "",
        "本次将全国图鉴 #0252–0493 的 242 个常规形态统一接入 `gen34.gd`，覆盖此前散落在丰缘、御三家和后续进化数据模块中的条目。本文件逐项记录数据版本、来源、游戏内配招和仍待核内容。",
        "",
        "## 来源和适用版本",
        "",
        "PokeAPI 作为可追溯到游戏版本组的社区数据提取来源。种族值、属性、经验、成长组和特性来自 `pokemon.csv`、`pokemon_stats.csv`、`pokemon_types.csv`、`pokemon_species.csv`、`pokemon_abilities.csv` 与 `growth_rates.csv`。物种名与招式名使用 `pokemon_species_names.csv` 和 `move_names.csv` 的简体中文字段。逐种官方图鉴可按表内链接核对。",
        "",
        "招式按 `pokemon_moves.csv` 的等级习得记录筛选。优先取《朱／紫》版本组 25；没有该组记录时，丰缘采用《绿宝石》组 6，神奥优先《晶灿钻石／明亮珍珠》组 23，再采用《白金》组 9。只取等级习得且 100 级前可学的招式，记录原习得等级。动态威力招式不自动固化为普通威力招式。战斗飞行能力按同一版本组是否可学“飞翔”确定，并与飞行属性、战斗中的实际离地状态分开记录。进化条件来自 `pokemon_evolution.csv`，按对应版本组提取；土居忍士的特殊进化条件由 [Bulbapedia 社区条目](https://bulbapedia.bulbagarden.net/wiki/Shedinja)补足，且按选用版本组注明精灵球条件。其余无法从来源确认的复杂条件标记“待核”。",
        "",
        "配招为试玩起始四招。选择时按图鉴进化链优先选本链尚未分配的合法等级招式，再按种族属性、原始威力和习得等级排序。若该形态没有攻击型等级招式，才选用招式原始分类对应的变化招式。物理／特殊类别、招式属性、威力、命中率、PP、原作招式编号、附加效果编号和附加效果触发率保存在 `gen34.gd`。原作效果优先映射到游戏已有的能力阶级与状态效果；尚未实现的效果保留来源编号，试玩效果待后续接入。即时动作类别及前后摇、射程、命中区域和体力消耗按试玩版共享类别基线配置，专属调整值尚未单独试调。",
        "",
        "## 精灵图标、叫声与动作帧",
        "",
        "选角列表图标取自 [Pokémon Showdown 图标雪碧图](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)，每格 40×30 像素并按全国图鉴号裁切。进场叫声取自 [Pokémon Showdown cries](https://play.pokemonshowdown.com/audio/cries/)。选角中央动态立绘沿用 Showdown Gen 5 风格 GIF 导入脚本。",
        "",
        "局内八向动作取自 [PMD Sprite Repository](https://sprites.pmdcollab.org/) 的对应物种标准形态，依据动作 XML 和影子图定位、等比转换为项目 128×128 单帧及共享脚底锚点图集。逐物种作者、帧动作列表和链接保存在 `美术资源归档/SpriteCollab第三第四世代/sprite/<图鉴号>/credits.json`。SpriteCollab 原创素材按 CC BY-NC 4.0 署名并仅用于非商业试玩。作品中的 Chunsoft 原作素材沿用原始权利归属。",
        "",
        "数据表来源链接为 [PokeAPI CSV 数据仓库](https://github.com/PokeAPI/pokeapi/tree/master/data/v2/csv) 和 [Pokémon API 文档](https://pokeapi.co/docs/v2)。数值提取日期为 2026-12-14。",
        "",
        "## 全国图鉴 #0252–0493 常规形态",
        "",
        "| 图鉴 | 宝可梦／形态 | 资料版本 | 属性 | 飞行能力 | HP／攻击／防御／特攻／特防／速度 | 特性／隐藏特性 | 成长组／基础经验 | 进化条件 | 起始招式（习得等级） | 来源 |",
        "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    type_cn = {"normal":"一般","fighting":"格斗","flying":"飞行","poison":"毒","ground":"地面","rock":"岩石","bug":"虫","ghost":"幽灵","steel":"钢","fire":"火","water":"水","grass":"草","electric":"电","psychic":"超能力","ice":"冰","dragon":"龙","dark":"恶","fairy":"妖精"}
    move_cn = {re.sub(r"[^a-z0-9]+", "_", item["identifier"]).strip("_"): move_names.get(int(move_id), item["identifier"])
               for move_id, item in move_table.items()}
    for row in rows:
        dex = int(row["id"])
        stats = "／".join(map(str, row["base_stats"]))
        types = "／".join(type_cn.get(kind, kind) for kind in row["types"])
        flight = "可学飞翔" if row.get("can_fly", False) else "不可学飞翔"
        abilities = row.get("ability", "待核")
        if row.get("alternate_ability"):
            abilities += "／" + row["alternate_ability"]
        abilities += "／" + row.get("hidden_ability", "无")
        evolution = "无前身"
        if row.get("evolves_from"):
            evolution = f"由 #{int(row['evolves_from']):04d} 进化（{row.get('evolution_condition', '待核')}）"
        if row.get("evolutions"):
            evolution += "；" if evolution != "—" else ""
            evolution += "／".join(f"→ #{int(item['id']):04d}（{item['condition']}）" for item in row["evolutions"])
        learns = "；".join(f"{move_cn.get(key, key)}（{level}）" for key, level in zip(row.get("moves", []), row.get("learn", []))) or "无可用等级攻击招式"
        version = row.get("version", "待核")
        pokemon_link = f"[#{dex:04d} 官方图鉴](https://www.pokemon.com/us/pokedex/{dex:04d})"
        pokeapi_link = f"[PokeAPI](https://pokeapi.co/api/v2/pokemon/{dex}/)"
        docs.append(f"| {dex:04d} | {row['name']} | {version} | {types} | {flight} | {stats} | {abilities} | {row['growth_group']}／{row['base_exp']} | {evolution} | {learns} | {pokemon_link} · {pokeapi_link} |")
    slug_to_move = {re.sub(r"[^a-z0-9]+", "_", item["identifier"]).strip("_"): move_id
                    for move_id, item in move_table.items()}
    uses: dict[int, dict[int, list[int]]] = defaultdict(lambda: defaultdict(list))
    species_by_id = {int(row["id"]): row for row in rows}
    target_chains = {chain_by_id[dex] for dex in species_by_id}
    for dex, move_ids in external_moves.items():
        if dex in REGIONS or chain_by_id.get(dex) not in target_chains:
            continue
        chain = chain_by_id.get(dex)
        if chain is not None:
            for move_id in move_ids:
                uses[chain][move_id].append(dex)
    for row in rows:
        dex = int(row["id"])
        chain = chain_by_id[dex]
        for key in row.get("moves", []):
            move_id = slug_to_move.get(key)
            if move_id is not None:
                uses[chain][move_id].append(dex)
    repeated = [(chain, move_id, sorted(set(dexes))) for chain, moves in uses.items()
                for move_id, dexes in moves.items()
                if len(set(dexes)) > 1 and any(dex in species_by_id for dex in dexes)]
    repeated_chains = sorted({chain for chain, _, _ in repeated})
    docs.extend(["", "## 同进化链招式重合核对", "",
                 f"选择时优先使用同链未分配的等级习得招式，再按威力、属性和等级排序；同时计入试玩数据中已存在的跨世代同链成员。共检查 {len(target_chains)} 条含本次收录形态的进化链，其中 {len(target_chains) - len(repeated_chains)} 条本次配招没有重复，{len(repeated_chains)} 条仍受可学招式池限制而重复。"])
    for chain, move_id, dexes in repeated:
        docs.append("- 同链在 " + "、".join(
            f"#{dex:04d} {species_by_id[dex]['name'] if dex in species_by_id else species_names.get(dex, '待核')}" for dex in dexes)
                    + f"之间重复了 {move_names.get(move_id, move_table[move_id]['identifier'])}。")
    docs.append("")
    DOC_OUT.parent.mkdir(parents=True, exist_ok=True)
    DOC_OUT.write_text("\n".join(docs) + "\n", encoding="utf-8", newline="\n")


def read_existing() -> tuple[set[int], dict[int, set[int]]]:
    move_name_to_id: dict[str, int] = {}
    sources = {filename: (ROOT / "assets" / "pokemon" / "data" / filename).read_text(encoding="utf-8")
               for filename in OLD_FILES}
    for filename in OLD_FILES:
        source = sources[filename]
        move_name_to_id.update({key: int(value) for key, value in re.findall(
            r'"([a-z0-9_]+)"\s*:\s*\{[^{}]*?"official_move_id"\s*:\s*(\d+)', source, re.S)})
    old_species_moves: dict[int, set[int]] = defaultdict(set)
    data_ids: set[int] = set()
    for source in sources.values():
        for obj in species_objects(source):
            match = re.search(r'"id"\s*:\s*(\d+)', obj)
            if not match:
                continue
            dex = int(match.group(1))
            data_ids.add(dex)
            moves_match = re.search(r'"moves"\s*:\s*\[([^\]]*)\]', obj, re.S)
            if moves_match:
                for key in re.findall(r'"([a-z0-9_]+)"', moves_match.group(1)):
                    if key in move_name_to_id:
                        old_species_moves[dex].add(move_name_to_id[key])
    return data_ids, old_species_moves


RANGED_NOTES = {
    "solar_beam": "晴天直接发射。其他天气先聚能，冷却后再按释放，期间锁定其他招式。换下取消聚能。",
    "water_spout": "喷出高压水柱。发射时剩余 HP 越多威力越大，最高 150，最低 1。",
    "muddy_water": "掀起浑浊的宽幅水浪扫过地面。可跳过；命中后有 30% 概率降低对手 1 级命中率。",
    "aurora_beam": "七彩光束追踪目标。命中后有 10% 概率降低对手 1 级物攻。",
    "moonblast": "头顶升起满月，月光持续照射，结算一次。命中后有 30% 概率降低对手 1 级特攻。",
}


def apply_realtime_move(entry: dict, key: str) -> None:
    """Convert selected imported moves without replacing stats, PP or typed damage."""
    if key in RANGED_NOTES:
        entry.update({"five_style": key, "playtest_note": RANGED_NOTES[key]})
        if key == "solar_beam":
            entry["charge_windup"] = 0.5
        elif key == "water_spout":
            entry["cooldown_power"] = 150
        else:
            stat = {"aurora_beam": "attack", "moonblast": "special_attack", "muddy_water": "accuracy"}[key]
            chance = 10 if key == "aurora_beam" else 30
            entry.update({"target_stages": {stat: -1}, "stage_chance": chance,
                          "official_secondary": {"stat_chance": chance}})
            if key == "muddy_water":
                # Match the playable Surf's geometry, not its accuracy, PP or secondary effects.
                entry.pop("speed", None)
                entry.pop("aerial", None)
                entry.update({"kind": "ground", "width": 380.0, "wave_speed": 1600.0,
                              "windup": 0.39, "recovery": 0.23})
        return
    if key == "discharge":
        entry.pop("speed")
        entry.pop("width")
        entry.update({"kind": "ground", "discharge_fx": True, "reach": 300.0,
                      "official_secondary": {"meta_ailment_id": 1, "ailment_chance": 30},
                      "playtest_note": "自身周围半径 300，一次电击，覆盖空中目标；30% 麻痹。"})
        return
    entry.update({"kind": "dash", "locked_dash": True, "dash_speed": 2050.0,
                  "requires_height_contact": True, "contact": True,
                  "directional_rush_fx": key, "dash_style": key, "close_vfx": key})
    if key == "ice_fang":
        entry.update({"windup": 0.13, "bite": True,
                      "official_secondary": {"meta_ailment_id": 3, "ailment_chance": 10, "flinch_chance": 10},
                      "playtest_note": "全场索敌突进咬击；冰冻和畏缩各独立判定 10%。"})
    elif key == "zen_headbutt":
        entry.update({"windup": 0.18, "official_secondary": {"flinch_chance": 20},
                      "playtest_note": "全场索敌突进，以前额撞击；20% 畏缩。"})
    elif key == "head_smash":
        entry.update({"windup": 0.28, "recoil_fraction": 0.5,
                      "playtest_note": "全场索敌突进；承受实际造成伤害的一半作为反伤。"})


def main() -> None:
    existing_ids, old_moves = read_existing()
    target_ids = sorted(REGIONS)
    csvs = {name: table(name) for name in CSV_NAMES}
    species = {int(r["id"]): r for r in csvs["pokemon_species.csv"]}
    pokemon = {int(r["species_id"]): r for r in csvs["pokemon.csv"] if r["is_default"] == "1"}
    chinese = {int(r["pokemon_species_id"]): r["name"] for r in csvs["pokemon_species_names.csv"]
               if r["local_language_id"] == "12"}
    species_names = {int(r["id"]): r["identifier"] for r in csvs["pokemon_species.csv"]}
    growth = {int(r["id"]): r["identifier"].replace("_", "_") for r in csvs["growth_rates.csv"]}
    growth_map = {"medium-slow": "medium_slow", "erratic": "erratic", "fluctuating": "fluctuating",
                  "medium": "medium", "fast": "fast", "slow": "slow"}
    stats = defaultdict(dict)
    for r in csvs["pokemon_stats.csv"]:
        stats[int(r["pokemon_id"])][int(r["stat_id"])] = int(r["base_stat"])
    types_by_id = {int(r["id"]): r["identifier"] for r in csvs["types.csv"]}
    type_names = {int(r["type_id"]): r["name"] for r in csvs["type_names.csv"] if r["local_language_id"] == "12"}
    abilities = {int(r["id"]): r["identifier"] for r in csvs["abilities.csv"]}
    ability_names = {int(r["ability_id"]): r["name"] for r in csvs["ability_names.csv"] if r["local_language_id"] == "12"}
    ability_rows = defaultdict(list)
    for r in csvs["pokemon_abilities.csv"]:
        dex = int(r["pokemon_id"])
        if dex in REGIONS:
            ability_rows[dex].append((int(r["slot"]), r["is_hidden"] == "1", int(r["ability_id"])))
    required_abilities = {ability_id for dex in REGIONS for _, _, ability_id in ability_rows[dex]}
    registered_ability_names = update_ability_ids(required_abilities, ability_names)
    type_rows = defaultdict(list)
    for r in csvs["pokemon_types.csv"]:
        dex = int(r["pokemon_id"])
        if dex in REGIONS:
            type_rows[dex].append((int(r["slot"]), types_by_id[int(r["type_id"])]))
    move_table = {int(r["id"]): r for r in csvs["moves.csv"]}
    move_names = {int(r["move_id"]): r["name"] for r in csvs["move_names.csv"] if r["local_language_id"] == "12"}
    items = {int(r["id"]): r["identifier"] for r in csvs["items.csv"]}
    item_names = {int(r["item_id"]): r["name"] for r in csvs["item_names.csv"] if r["local_language_id"] == "12"}
    evos: dict[int, list[dict]] = defaultdict(list)
    evo_rows_by_child = defaultdict(list)
    for row in csvs["pokemon_evolution.csv"]:
        child = int(row["evolved_species_id"])
        if child in species:
            evo_rows_by_child[child].append(row)
    pokemon_moves = defaultdict(lambda: defaultdict(list))
    for row in csvs["pokemon_moves.csv"]:
        dex = int(row["pokemon_id"])
        if dex in REGIONS:
            pokemon_moves[dex][int(row["version_group_id"])].append(row)
    chosen_group: dict[int, int] = {}
    for dex in target_ids:
        gen, _ = REGIONS[dex]
        candidates = (25, 23, 9, 6) if gen == 4 else (25, 23, 6, 9)
        chosen_group[dex] = next((group for group in candidates if pokemon_moves[dex].get(group)), 9 if gen == 4 else 6)
    for child, species_row in species.items():
        parent = nonempty_number(species_row.get("evolves_from_species_id"), 0)
        if child not in target_ids and parent not in target_ids:
            continue
        if child in target_ids:
            gen = REGIONS[child][0]
            preferred = chosen_group[child]
        else:
            gen = REGIONS[parent][0]
            preferred = 25
        wanted = ([preferred, 25, 23, 9, 10, 8, 6, 5, 7] if gen == 4
                  else [preferred, 25, 23, 6, 5, 7, 9, 10, 8])
        evo = next((row for group in wanted for row in evo_rows_by_child[child] if int(row["version_group_id"] or 0) == group), None)
        condition = "待核"
        if evo:
            trigger = int(evo["evolution_trigger_id"])
            clauses: list[str] = []
            if evo.get("minimum_level"):
                clauses.append(f"等级达到 {evo['minimum_level']}")
            if evo.get("minimum_happiness"):
                clauses.append(f"亲密度达到 {evo['minimum_happiness']}")
            if evo.get("minimum_beauty"):
                clauses.append(f"美丽度达到 {evo['minimum_beauty']}")
            if evo.get("minimum_affection"):
                clauses.append(f"友好度达到 {evo['minimum_affection']}")
            if evo.get("party_species_id"):
                member_id = int(evo["party_species_id"])
                clauses.append(f"队伍中有{chinese.get(member_id, species_names.get(member_id, str(member_id)))}")
            if evo.get("party_type_id"):
                clauses.append(f"队伍中有{type_names.get(int(evo['party_type_id']), '指定属性')}属性宝可梦")
            if evo.get("known_move_id"):
                move_id = int(evo["known_move_id"])
                clauses.append(f"习得{move_names.get(move_id, move_table.get(move_id, {}).get('identifier', '指定招式'))}")
            if evo.get("known_move_type_id"):
                clauses.append(f"习得{type_names.get(int(evo['known_move_type_id']), '指定属性')}属性招式")
            if evo.get("held_item_id"):
                item = int(evo["held_item_id"])
                clauses.append(f"携带{item_names.get(item, items.get(item, '道具'))}")
            if evo.get("used_move_id"):
                move_id = int(evo["used_move_id"])
                clauses.append(f"使用{move_names.get(move_id, move_table.get(move_id, {}).get('identifier', '指定招式'))}")
            if evo.get("minimum_move_count"):
                clauses.append(f"使用招式达到 {evo['minimum_move_count']} 次")
            if evo.get("minimum_steps"):
                clauses.append(f"行走 {evo['minimum_steps']} 步")
            if evo.get("minimum_damage_taken"):
                clauses.append(f"累计承受 {evo['minimum_damage_taken']} 点伤害")
            if evo.get("turn_upside_down") == "1":
                clauses.append("倒置设备时升级")
            if evo.get("needs_multiplayer") == "1":
                clauses.append("多人状态下升级")
            if evo.get("trigger_item_id"):
                item = int(evo["trigger_item_id"])
                clauses.append(f"对其使用{item_names.get(item, items.get(item, '进化道具'))}")
            if evo.get("time_of_day"):
                time_labels = {"day": "白天", "night": "夜间", "dusk": "黄昏"}
                time_value = str(evo["time_of_day"])
                clauses.append(time_labels.get(time_value, time_value) + "时段")
            if evo.get("gender_id"):
                clauses.append({"1": "雌性", "2": "雄性"}.get(evo["gender_id"], "指定性别"))
            if evo.get("needs_overworld_rain") == "1":
                clauses.append("雨天升级")
            if evo.get("near_special_rock") == "1":
                clauses.append("在特殊岩石附近升级")
            if evo.get("relative_physical_stats"):
                clauses.append("攻击与防御数值满足版本比例条件")
            if evo.get("percentage_chance"):
                clauses.append(f"{evo['percentage_chance']}% 概率")
            if trigger == 1 and clauses:
                condition = "升级时" + "且".join(clauses)
            elif trigger == 1 and not clauses:
                condition = "待核"
            elif trigger == 2:
                trade = "通信交换"
                if evo.get("trade_species_id"):
                    trade_id = int(evo["trade_species_id"])
                    trade += f"并交换{chinese.get(trade_id, species_names.get(trade_id, str(trade_id)))}"
                if evo.get("held_item_id"):
                    trade += "（" + "且".join(clauses) + "）"
                condition = trade
            elif trigger == 3 and evo.get("trigger_item_id"):
                item_name = item_names.get(int(evo["trigger_item_id"]), items.get(int(evo["trigger_item_id"]), "进化道具"))
                gender = {"1": "雌性", "2": "雄性"}.get(evo.get("gender_id", ""), "")
                condition = f"{gender}宝可梦使用{item_name}" if gender else f"对其使用{item_name}"
            elif trigger == 4 and child == 292:
                condition = "升至 20 级并进化时队伍有空位"
                if preferred in {8, 9, 10, 23}:
                    condition += "且持有普通精灵球"
            evos[parent].append({"id": child, "condition": condition})

    chain_by_id = {dex: int(row["evolution_chain_id"]) for dex, row in species.items()
                   if row.get("evolution_chain_id")}
    used_moves: dict[int, set[int]] = defaultdict(set)
    for dex, moves in old_moves.items():
        if dex not in REGIONS and dex in chain_by_id:
            used_moves[chain_by_id[dex]].update(moves)

    chosen_moves: dict[int, list[int]] = {}
    move_learn_rows: dict[int, list[dict]] = {}
    for dex in sorted(target_ids):
        group = chosen_group[dex]
        candidates = [r for r in pokemon_moves[dex].get(group, [])
                      if r["pokemon_move_method_id"] == "1" and int(r["level"] or 0) <= 100
                      and int(r["move_id"]) in move_table and move_table[int(r["move_id"])].get("power") is not None]
        candidates = sorted(candidates, key=lambda r: (int(r["level"] or 0), int(r["move_id"])))
        chain = chain_by_id[dex]
        picks: list[dict] = []
        seen: set[int] = set()
        while candidates and len(picks) < 4:
            options = []
            for row in candidates:
                mid = int(row["move_id"])
                if mid in seen:
                    continue
                move = move_table[mid]
                type_id = int(move["type_id"])
                mon_types = {TYPE_IDS[t] for _, t in type_rows[dex]}
                power = nonempty_number(move.get("power"), 0)
                level = nonempty_number(row.get("level"), 1)
                score = power + (22 if type_id in mon_types else 0) + min(level, 60) * 0.1
                if int(move["damage_class_id"]) == 1 and not picks:
                    score += 18
                options.append((score, row))
            if not options:
                break
            unused_options = [pair for pair in options if int(pair[1]["move_id"]) not in used_moves[chain]]
            selected = max(unused_options or options, key=lambda pair: pair[0])[1]
            picks.append(selected)
            seen.add(int(selected["move_id"]))
            candidates.remove(selected)
        chosen_moves[dex] = [int(row["move_id"]) for row in picks]
        move_learn_rows[dex] = picks
        used_moves[chain].update(chosen_moves[dex])

    species_rows: list[dict] = []
    defined_move_ids: set[int] = set()
    for dex in target_ids:
        base = pokemon[dex]
        gen, fallback_version = REGIONS[dex]
        group = chosen_group[dex]
        version = "Scarlet/Violet" if group == 25 else "Brilliant Diamond/Shining Pearl" if group == 23 else fallback_version
        abilities_sorted = sorted(ability_rows[dex])
        ordinary = [a for _, hidden, a in abilities_sorted if not hidden]
        hidden = next((a for _, is_hidden, a in abilities_sorted if is_hidden), None)
        typing = [kind for _, kind in sorted(type_rows[dex])]
        if not typing:
            raise ValueError(f"Missing type for #{dex:04d}")
        # Flight capability follows Fly move compatibility in this species' selected version group;
        # the type chart and the actor's moment-to-moment altitude remain independent.
        can_fly = any(int(move["move_id"]) == 19 for move in pokemon_moves[dex].get(group, []))
        moves = []
        learn = []
        for row in move_learn_rows[dex]:
            move_id = int(row["move_id"])
            move = move_table[move_id]
            name_id = move_names.get(move_id, move["identifier"].replace("-", " ").title())
            key = re.sub(r"[^a-z0-9]+", "_", move["identifier"]).strip("_")
            moves.append(key)
            learn.append("进化习得" if int(row["level"] or 0) == 0 else f"Lv.{int(row['level'])}")
            defined_move_ids.add(move_id)
        stat_ids = int(base["id"])
        base_stats = [stats[stat_ids].get(slot, 0) for slot in range(1, 7)]
        if len(base_stats) != 6 or min(base_stats) < 1:
            raise ValueError(f"Missing stats for #{dex:04d}")
        parent = nonempty_number(species[dex].get("evolves_from_species_id"), 0)
        growth_name = growth_map.get(growth.get(int(species[dex]["growth_rate_id"]), "medium-slow"), "medium_slow")
        stage = 1
        ancestor = parent
        while ancestor and ancestor in species and stage < 10:
            stage += 1
            ancestor = nonempty_number(species[ancestor].get("evolves_from_species_id"), 0)
        row = {"id": dex, "name": chinese.get(dex, species_names[dex].replace("-", " ").title()),
               "form": 0, "version": version, "types": typing, "base_stats": base_stats,
               "base_exp": nonempty_number(base.get("base_experience"), 0), "growth_group": growth_name, "stage": stage,
               "ability": registered_ability_names.get(ordinary[0], ability_names.get(ordinary[0], abilities.get(ordinary[0], "待核"))) if ordinary else "待核",
               "can_fly": can_fly, "moves": moves, "learn": learn}
        if parent:
            row["evolves_from"] = parent
            row["evolution_condition"] = next((e["condition"] for e in evos[parent] if e["id"] == dex), "进化条件待核")
        children = evos.get(dex, [])
        if children:
            row["evolutions"] = children
            if len(children) == 1:
                row["evolves_to"] = children[0]["id"]
                level_match = re.search(r"等级达到 (\d+)", children[0]["condition"])
                if level_match:
                    row["evolution_level"] = int(level_match.group(1))
        if len(ordinary) > 1:
            row["alternate_ability"] = registered_ability_names.get(ordinary[1], ability_names.get(ordinary[1], abilities.get(ordinary[1], "待核")))
        if hidden:
            row["hidden_ability"] = registered_ability_names.get(hidden, ability_names.get(hidden, abilities.get(hidden, "待核")))
        row["source"] = f"PokeAPI species data and {version} version-group learnset"
        species_rows.append(row)

    plan = json.loads(ROSTER_PLAN.read_text(encoding="utf-8"))
    showdown_ids = showdown_sprite_ids()
    for item in plan:
        dex = int(item["id"])
        if dex in showdown_ids and 252 <= dex <= 493:
            item["spriteid"] = showdown_ids[dex]
    planned_ids = {int(item["id"]) for item in plan}
    new_plan = [{"playtest_id": dex, "id": dex, "name": chinese.get(dex, species_names[dex]),
                 "spriteid": showdown_ids[dex], "dir": "", "asset_stem": f"{dex:04d}"}
                for dex in target_ids if dex not in planned_ids]
    plan.extend(new_plan)
    plan.sort(key=lambda item: (int(item["id"]), int(item["playtest_id"])))
    if len({int(item["playtest_id"]) for item in plan}) != len(plan):
        raise ValueError("roster_plan playtest IDs would not be unique")

    lines = ["extends RefCounted", "", "# Normal forms #0252–0493.",
             "# Source tables, versions, and move selection rules are recorded in docs/第三第四世代试玩数据.md.",
             "const SPECIES: Array[Dictionary] = ["]
    for row in species_rows:
        lines.append("\t" + gd(row) + ",")
    lines.extend(["]", "", "const MOVES := {"])
    for move_id in sorted(defined_move_ids):
        move = move_table[move_id]
        category = {1: "status", 2: "physical", 3: "special"}.get(int(move["damage_class_id"]), "status")
        power = nonempty_number(move.get("power"), 0)
        raw_accuracy = move.get("accuracy")
        accuracy = nonempty_number(raw_accuracy, 0)
        type_key = types_by_id[int(move["type_id"])]
        key = re.sub(r"[^a-z0-9]+", "_", move["identifier"]).strip("_")
        move_name = move_names.get(move_id, move["identifier"].replace("-", " ").title())
        kind = "status" if category == "status" else "projectile" if category == "special" else "melee"
        entry = {"name": move_name, "type": type_key, "category": category, "power": power,
                 "accuracy": accuracy, "pp": nonempty_number(move.get("pp"), 1), "official_move_id": move_id,
                 "official_effect_id": nonempty_number(move.get("effect_id"), 0),
                 "official_effect_chance": nonempty_number(move.get("effect_chance"), 0),
                 "kind": kind, "windup": 0.24 if category == "special" else 0.18,
                 "recovery": 0.20 if category == "special" else 0.22,
                 "stamina": 10.0 + min(power, 150) * 0.10}
        if kind == "projectile":
            entry.update({"speed": 2500.0, "width": 28.0, "aerial": True})
        elif kind == "melee":
            entry.update({"reach": 56.0, "width": 38.0})
        if category == "status":
            if move["identifier"] == "splash":
                entry["status_effect"] = "splash"
            stage_effects = {
                "swords-dance": ("self_stages", {"attack": 2}), "harden": ("self_stages", {"defense": 1}),
                "iron-defense": ("self_stages", {"defense": 2}), "amnesia": ("self_stages", {"special_defense": 2}),
                "agility": ("self_stages", {"speed": 2}), "rock-polish": ("self_stages", {"speed": 2}),
                "nasty-plot": ("self_stages", {"special_attack": 2}), "calm-mind": ("self_stages", {"special_attack": 1, "special_defense": 1}),
                "bulk-up": ("self_stages", {"attack": 1, "defense": 1}), "dragon-dance": ("self_stages", {"attack": 1, "speed": 1}),
                "growl": ("target_stages", {"attack": -1}), "tail-whip": ("target_stages", {"defense": -1}),
                "leer": ("target_stages", {"defense": -1}), "screech": ("target_stages", {"defense": -2}),
                "scary-face": ("target_stages", {"speed": -2}), "string-shot": ("target_stages", {"speed": -2}),
                "charm": ("target_stages", {"attack": -2}), "sand-attack": ("target_stages", {"accuracy": -1}),
                "flash": ("target_stages", {"accuracy": -1}), "smokescreen": ("target_stages", {"accuracy": -1}),
                "double-team": ("self_stages", {"evasion": 1}), "minimize": ("self_stages", {"evasion": 2}),
                "swagger": ("target_stages", {"attack": 2}),
            }
            if move["identifier"] in stage_effects:
                key_name, values = stage_effects[move["identifier"]]
                entry[key_name] = values
                if move["identifier"] == "string-shot":
                    entry["status_effect"] = "string_shot"
            entry["playtest_note"] = "实时效果按现有试玩版的能力阶级效果接入；前后摇按变化招式基线配置。"
        elif key in RANGED_NOTES or key in {"ice_fang", "zen_headbutt", "head_smash", "discharge"}:
            apply_realtime_move(entry, key)
        elif move_id == 63:
            # Keep the single-shot visual, base recovery and fixed real-time recharge.
            entry.update({"recovery": 0.75, "lens_beam_fx": "hyper_beam", "recharge_frames": 600})
            entry["playtest_note"] = "真实发射后回气 600 个战斗帧，不能主动行动。0.75 秒基础后摇和共用冷却并行计时，均保留原速度修正。"
        else:
            entry["playtest_note"] = "实时攻击类别按原始物理／特殊分类映射，冷却按威力与起手速度共享公式推导；射程、命中框和体力消耗采用试玩版类别基线。"
        lines.append(f"\t{gd(key)}: {gd(entry)},")
    lines.extend(["}", ""])
    DATA_OUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    write_docs(species_rows, move_table, move_names, chain_by_id,
               {dex: moves for dex, moves in old_moves.items() if dex not in REGIONS}, chinese)
    ROSTER_PLAN.write_text(json.dumps(plan, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    # Keep the human-readable roster manifest in sync with the selection list.
    dump = json.loads(ROSTER_DUMP.read_text(encoding="utf-8"))
    have_dump = {int(item["playtest_id"]) for item in dump}
    dump.extend({"playtest_id": item["playtest_id"], "id": item["id"], "name": item["name"],
                 "form": 0, "asset_stem": item["asset_stem"], "types": next(x["types"] for x in species_rows if x["id"] == item["id"])}
                for item in new_plan if int(item["playtest_id"]) not in have_dump)
    dump.sort(key=lambda item: int(item["playtest_id"]))
    ROSTER_DUMP.write_text(json.dumps(dump, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    print(f"Built {len(species_rows)} species and {len(new_plan)} selection entries; defined {len(defined_move_ids)} move records.")


if __name__ == "__main__":
    main()
