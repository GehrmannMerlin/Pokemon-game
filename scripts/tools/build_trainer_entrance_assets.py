#!/usr/bin/env python3
"""Build the runtime trainer-entrance resource set from the archived candidate list.

The reference archive under docs/reference/... is read-only. Runtime PNGs are copied
into assets/trainers/entrance/opponents/, analyzed frame by frame, and described by
assets/trainers/entrance/trainers.json.
"""
from __future__ import annotations

import csv
import json
import math
import shutil
from collections import OrderedDict, deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
CANDIDATES = ROOT / "docs/自由对战登场候选.csv"
MANIFEST = ROOT / "docs/reference/eeveeexpo_1667_animated_trainer_intros/清单/资源清单_manifest.csv"
OUT_DIR = ROOT / "assets/trainers/entrance"
OPP_DIR = OUT_DIR / "opponents"
BRENDAN_SRC = (ROOT / "docs/reference/eeveeexpo_1667_animated_trainer_intros/资源文件/第3世代_GBA/"
               "红宝石·蓝宝石·绿宝石(RSE)/POKEMONTRAINER_Brendan/正面立绘_单帧/POKEMONTRAINER_Brendan.png")
BRENDAN_DST = OUT_DIR / "brendan.png"
CONFIG = OUT_DIR / "trainers.json"
PREVIEW_DIR = ROOT / "previews/trainer_entrance"

# Simplified Chinese display names verified against official/common Pokémon references.
NAMES = {
    "BOSSTRAINER_Benga": "蕃石郎",
    "CHAMPION_Alder": "阿戴克",
    "CHAMPION_Cynthia": "竹兰",
    "CHAMPION_Iris": "艾莉丝",
    "CHAMPION_Steven": "大吾",
    "ELITEFOUR_Bertha": "菊野",
    "ELITEFOUR_Bruno": "希巴",
    "ELITEFOUR_Caitlin": "嘉德丽雅",
    "ELITEFOUR_Flint": "大叶",
    "ELITEFOUR_Grimsley": "越橘",
    "ELITEFOUR_Karen": "梨花",
    "ELITEFOUR_Lance": "渡",
    "ELITEFOUR_Lucian": "悟松",
    "ELITEFOUR_Marshal": "连武",
    "ELITEFOUR_Shauntal": "婉龙",
    "ELITEFOUR_Will": "一树",
    "FRONTIERBRAIN_Argenta": "青葙",
    "FRONTIERBRAIN_Dahlia": "大丽",
    "FRONTIERBRAIN_Darach": "石兰",
    "FRONTIERBRAIN_Palmer": "桄榔",
    "FRONTIERBRAIN_Thorton": "捩木",
    "GALACTICBOSS": "赤日",
    "LEADER_Blaine": "夏伯",
    "LEADER_Brawly": "藤树",
    "LEADER_Brock": "小刚",
    "LEADER_Brycen": "哈奇库",
    "LEADER_Bugsy": "阿笔",
    "LEADER_Burgh": "亚堤",
    "LEADER_Byron": "东瓜",
    "LEADER_Candice": "小菘",
    "LEADER_Cheren": "黑连",
    "LEADER_Chili": "伯特",
    "LEADER_Chuck": "阿四",
    "LEADER_Cilan": "天桐",
    "LEADER_Clair": "小椿",
    "LEADER_Clay": "菊老大",
    "LEADER_Cress": "寇恩",
    "LEADER_Drayden": "夏卡",
    "LEADER_Elesa2": "小菊儿",
    "LEADER_Erika": "莉佳",
    "LEADER_Falkner": "阿速",
    "LEADER_Fantina": "梅丽莎",
    "LEADER_Flannery": "亚莎",
    "LEADER_Gardenia": "菜种",
    "LEADER_Giovanni": "坂木",
    "LEADER_Jasmine": "阿蜜",
    "LEADER_Juan": "亚当",
    "LEADER_Lenora": "芦荟",
    "LEADER_Liza": "南",
    "LEADER_Maylene": "阿李",
    "LEADER_Misty": "小霞",
    "LEADER_Morty": "松叶",
    "LEADER_Norman": "千里",
    "LEADER_Pryce": "柳伯",
    "LEADER_Roark": "瓢太",
    "LEADER_Roxanne": "杜娟",
    "LEADER_Roxie": "霍米加",
    "LEADER_Sabrina": "娜姿",
    "LEADER_Skyla": "风露",
    "LEADER_Surge": "马志士",
    "LEADER_Tate": "枫",
    "LEADER_Volkner": "电次",
    "LEADER_Wake": "吉宪",
    "LEADER_Wallace": "米可利",
    "LEADER_Wattson": "铁旋",
    "LEADER_Whitney": "小茜",
    "LEADER_Winona": "娜琪",
    "PLASMABOSS2": "魁奇思",
    "POKEMONTRAINER_Barry2": "阿驯",
    "POKEMONTRAINER_Bianca": "白露",
    "POKEMONTRAINER_Bianca2": "白露",
    "POKEMONTRAINER_Buck": "麦可",
    "POKEMONTRAINER_Cheren": "黑连",
    "POKEMONTRAINER_Colress": "阿克罗玛",
    "POKEMONTRAINER_Hugh": "阿修",
    "POKEMONTRAINER_Marley": "米依",
    "POKEMONTRAINER_Mira": "麦儿",
    "POKEMONTRAINER_N": "N",
    "POKEMONTRAINER_Red": "赤红",
    "POKEMONTRAINER_Riley": "亚玄",
    "POKEMONTRAINER_Silver": "银",
    "ROCKETBOSS": "坂木",
    "SUBWAYBOSS_Emmet": "南厦",
    "SUBWAYBOSS_Ingo": "北尚",
    "TEAMPLASMA_Rood": "罗德",
    "TEAMPLASMA_Zinzolin": "维奥",
}

WORLD_HEIGHT = 190.0
BANNER_HOLD_SECONDS = 0.20

# 逐套人工核对后的覆盖项：首帧背身/被遮挡或片头未成形时，场边与横幅改用
# 可辨识的完整姿势，动作仍只播放有意义的完整帧段，避免把残缺帧带上舞台。
MANUAL_OVERRIDES = {
    "LEADER_Burgh": {
        "banner_frame": 16, "edge_frame": 16, "hold_frame": 16, "action_start": 6,
        "reason": "0-5 为背身起手，6 起转身展开，16 为正面收势",
    },
    "LEADER_Elesa2": {
        "banner_frame": 12, "edge_frame": 12, "hold_frame": 12, "action_start": 8,
        "reason": "0-7 被画面下缘和道具遮挡，8-12 为完整登场段",
    },
    "SUBWAYBOSS_Emmet": {
        "banner_frame": 12, "edge_frame": 12, "hold_frame": 12,
        "reason": "0-5 侧背身，12 为正面示意收势",
    },
    "SUBWAYBOSS_Ingo": {
        "banner_frame": 12, "edge_frame": 12, "hold_frame": 12,
        "reason": "0-5 侧背身，12 为正面示意收势",
    },
    "ELITEFOUR_Shauntal": {
        "banner_frame": 17, "edge_frame": 17, "hold_frame": 17,
        "reason": "0 起读书遮脸，17 为抬头正面姿势",
    },
    "LEADER_Gardenia": {
        "banner_frame": 13, "edge_frame": 13, "hold_frame": 13, "action_start": 3,
        "reason": "0-2 侧背持披肩，3 起旋转展开，13 为正面收势",
    },
    "LEADER_Brycen": {
        "banner_frame": 19, "edge_frame": 19, "hold_frame": 19,
        "reason": "0-12 侧背披风，19 为完整动作收势",
    },
}


def analyze_strip(path: Path, frame_size: int, frame_count: int) -> dict:
    image = Image.open(path).convert("RGBA")
    width, height = image.size
    if height != frame_size or width != frame_size * frame_count:
        raise ValueError(f"{path.name}: {width}x{height} does not match {frame_size}x{frame_count}")
    frames = []
    distinct = set()
    union = None
    bottom_points: list[tuple[int, int]] = []
    for index in range(frame_count):
        frame = image.crop((index * frame_size, 0, (index + 1) * frame_size, frame_size))
        alpha = frame.getchannel("A")
        bbox = alpha.getbbox()
        if bbox is None:
            raise ValueError(f"{path.name}: frame {index} is empty")
        frames.append(bbox)
        distinct.add(frame.tobytes())
        union = bbox if union is None else (min(union[0], bbox[0]), min(union[1], bbox[1]),
                                           max(union[2], bbox[2]), max(union[3], bbox[3]))
    # Stable foot anchor: midpoint of the opaque silhouette in the lowest band of
    # the whole strip's union box. Same anchor is used for every frame.
    bottom = union[3]
    band = max(1, round((union[3] - union[1]) * 0.06))
    xs = []
    for index in range(frame_count):
        frame = image.crop((index * frame_size, 0, (index + 1) * frame_size, frame_size))
        px = frame.load()
        for y in range(max(union[1], bottom - band), bottom):
            for x in range(union[0], min(frame_size, union[2] + 1)):
                if px[x, y][3] > 0:
                    xs.append(x)
    if not xs:
        raise ValueError(f"{path.name}: no opaque foot pixels")
    foot_x = (min(xs) + max(xs)) * 0.5
    foot_y = float(bottom)
    return {
        "image_size": [width, height],
        "frame_size": [frame_size, frame_size],
        "frame_count": frame_count,
        "distinct_frames": len(distinct),
        "frame_bboxes": [list(b) for b in frames],
        "bbox": list(union),
        "foot_anchor": [foot_x, foot_y],
        "anchor_in_bbox": [foot_x - union[0], foot_y - union[1]],
        "visible_height": union[3] - union[1],
    }


def main() -> None:
    OPP_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    with CANDIDATES.open(encoding="utf-8-sig", newline="") as handle:
        rows = list(csv.DictReader(handle))
    with MANIFEST.open(encoding="utf-8-sig", newline="") as handle:
        manifest = {(r["原始文件名"], r["具体游戏"]): r for r in csv.DictReader(handle)}
    assert len(rows) == 86, len(rows)
    assert len({r["人物抽签键"] for r in rows}) == 83

    assets = []
    for order, row in enumerate(rows, 1):
        asset_id = row["素材ID"]
        if asset_id not in NAMES:
            raise KeyError(f"missing Chinese name for {asset_id}")
        frame_size = int(row["单帧边长"])
        frame_count = int(row["帧数"])
        source = ROOT / row["项目相对路径"]
        target = OPP_DIR / f"{asset_id}.png"
        shutil.copyfile(source, target)
        info = analyze_strip(target, frame_size, frame_count)
        if info["frame_count"] != frame_count or info["distinct_frames"] != int(row["不同帧数"]):
            raise ValueError(f"{asset_id}: manifest mismatch {info}")
        # Check archived original dimensions match this runtime copy.
        m = manifest.get((source.name, row["版本"]))
        if m is not None and (int(m["宽度px"]), int(m["高度px"])) != tuple(info["image_size"]):
            raise ValueError(f"{asset_id}: archive manifest size mismatch")
        override = MANUAL_OVERRIDES.get(asset_id, {})
        banner_frame = int(override.get("banner_frame", 0))
        edge_frame = int(override.get("edge_frame", 0))
        action_start = int(override.get("action_start", 0))
        action_end = int(override.get("action_end", frame_count - 1))
        hold_frame = int(override.get("hold_frame", frame_count - 1))
        played_frames = action_end - action_start + 1
        # Long action strips play every source frame before the camera cuts away.
        action_duration = max(0.8, played_frames / 10.0)
        assets.append(OrderedDict(
            id=asset_id,
            person_key=row["人物抽签键"],
            name=NAMES[asset_id],
            archive_name=row["归档名称（非UI文案）"],
            version=row["版本"],
            source_path=row["项目相对路径"],
            file=f"res://assets/trainers/entrance/opponents/{asset_id}.png",
            order=order,
            **info,
            action_frame_count=played_frames,
            action_duration=round(action_duration, 4),
            banner_frame=banner_frame,
            edge_frame=edge_frame,
            action_start=action_start,
            action_end=action_end,
            hold_frame=hold_frame,
            manual_override=override.get("reason", ""),
            flip_h=False,
            world_scale=round(WORLD_HEIGHT / info["visible_height"], 6),
            throw_offset=[0.0, round(WORLD_HEIGHT * 0.40, 2)],
            hold_seconds=BANNER_HOLD_SECONDS,
        ))

    shutil.copyfile(BRENDAN_SRC, BRENDAN_DST)
    brendan = analyze_strip(BRENDAN_DST, 64, 1)
    config = OrderedDict(
        schema=1,
        player=OrderedDict(
            id="Brendan", person_key="Brendan", name="佑树",
            archive_name="POKEMONTRAINER_Brendan", version="红宝石·蓝宝石·绿宝石(RSE)",
            source_path=str(BRENDAN_SRC.relative_to(ROOT)).replace("\\", "/"),
            file="res://assets/trainers/entrance/brendan.png",
            **brendan,
            world_scale=round(WORLD_HEIGHT / brendan["visible_height"], 6),
            flip_h=False,
            throw_offset=[0.0, round(WORLD_HEIGHT * 0.40, 2)],
        ),
        world_height=WORLD_HEIGHT,
        persons=[OrderedDict(key=k, name=NAMES[next(r["素材ID"] for r in rows if r["人物抽签键"] == k)])
                 for k in OrderedDict.fromkeys(r["人物抽签键"] for r in rows)],
        assets=assets,
    )
    CONFIG.write_text(json.dumps(config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    build_contact_sheets(assets)
    print(f"runtime assets: {len(assets)} sheets, {len(config['persons'])} people")
    shortest = min(assets, key=lambda a: a["action_frame_count"])
    longest = max(assets, key=lambda a: a["action_frame_count"])
    print("shortest:", shortest["id"], shortest["action_frame_count"], "played frames",
          shortest["action_duration"], "s")
    print("longest:", longest["id"], longest["action_frame_count"], "played frames",
          longest["action_duration"], "s")


def build_contact_sheets(assets: list[dict]) -> None:
    """First / peak / last frame per asset, for human visual QA of orientation and anchors."""
    cell_w, cell_h, label_h = 252, 160, 20
    cols, rows_per_sheet = 6, 5
    for sheet_index in range(0, len(assets), cols * rows_per_sheet):
        chunk = assets[sheet_index:sheet_index + cols * rows_per_sheet]
        rows = math.ceil(len(chunk) / cols)
        sheet = Image.new("RGB", (cols * cell_w, rows * (cell_h + label_h)), "#f4f1e8")
        draw = ImageDraw.Draw(sheet)
        for i, asset in enumerate(chunk):
            cx = (i % cols) * cell_w
            cy = (i // cols) * (cell_h + label_h)
            draw.text((cx + 4, cy + 4), f"{asset['order']:02d} {asset['id']} {asset['frame_count']}f", fill="#17283c")
            src = Image.open(ROOT / asset["file"].removeprefix("res://")).convert("RGBA")
            fs = asset["frame_size"][0]
            picks = sorted({0, asset["hold_frame"], (asset["frame_count"] - 1) // 2})
            scale = min(0.82, (cell_w / 3 - 6) / fs, (cell_h - 6) / fs)
            for j, frame_index in enumerate(picks):
                fr = src.crop((frame_index * fs, 0, (frame_index + 1) * fs, fs))
                size = max(1, int(fs * scale))
                fr = fr.resize((size, size), Image.NEAREST)
                x = cx + 4 + j * (cell_w // 3)
                draw.rectangle((x, cy + label_h, x + size, cy + label_h + size), fill="#d9d2c2")
                sheet.paste(fr, (x, cy + label_h), fr)
        out = PREVIEW_DIR / f"contact_{sheet_index // (cols * rows_per_sheet) + 1:02d}.png"
        sheet.save(out)


if __name__ == "__main__":
    main()
