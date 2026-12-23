#!/usr/bin/env python3
"""Extract side-facing overworld trainer sprites for the two battle sidelines.

Source images stay untouched in ``美术资源归档/历代训练家``. A single left-facing
idle cell is copied into ``assets/trainers/battle_field/sprites`` for each trainer
in the runtime Endless NPC catalog plus the player trainer profile (佑树).
"""
from __future__ import annotations

import csv
import json
from collections import OrderedDict, deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ARCHIVE = ROOT / "美术资源归档/历代训练家"
SELECTION = ARCHIVE / "图册预览选图.csv"
PAIRING = ARCHIVE / "角色配对.csv"
ENDLESS_CATALOG = ROOT / "assets/trainers/endless/npcs.json"
OUT_DIR = ROOT / "assets/trainers/battle_field"
SPRITES = OUT_DIR / "sprites"
CONFIG = OUT_DIR / "map_sprites.json"
PREVIEW = ROOT / "previews/battle_field_trainers_sheet.png"

WORLD_HEIGHT = 170.0

# A side-on idle cell facing left. The battle scene mirrors it for the player
# standing on the left edge so both trainers face inward.
def frame_plan(source: str, width: int, height: int) -> tuple[int, int, int] | None:
    if source in {"RogueNPC", "Rogue", "Project", "HnS"} and width == 144 and height == 32:
        return 16, 32, 2
    if source == "Rogue" and width == 48 and height == 32:
        return 16, 32, 2
    if source == "HGSS" and width == 32 and height == 512:
        return 32, 32, 8
    if source == "BW2" and width == 32 and height == 384:
        return 32, 32, 6
    if source == "BW2" and width == 32 and height == 224:
        return 32, 32, 4
    return None


def frame_metrics(cell: Image.Image) -> dict | None:
    alpha = cell.getchannel("A")
    bbox = alpha.getbbox()
    if bbox is None:
        return None
    width, height = cell.size
    foot_y = float(bbox[3])
    band = max(1, round((bbox[3] - bbox[1]) * 0.12))
    xs: list[int] = []
    px = alpha.load()
    for y in range(max(bbox[1], bbox[3] - band), bbox[3]):
        for x in range(bbox[0], bbox[2]):
            if px[x, y] > 0:
                xs.append(x)
    if not xs:
        return None
    return {
        "frame_size": [width, height],
        "bbox": [bbox[0], bbox[1], bbox[2], bbox[3]],
        "foot_anchor": [(min(xs) + max(xs)) * 0.5, foot_y],
    }


def strip_solid_background(image: Image.Image, tolerance: int = 8) -> Image.Image:
    """Remove opaque single-colour palettes that some archive map cells carry."""
    width, height = image.size
    px = image.load()
    corners = [px[0, 0], px[width - 1, 0], px[0, height - 1], px[width - 1, height - 1]]
    if not all(c[3] == 255 for c in corners):
        return image
    if max(abs(corners[0][i] - c[i]) for c in corners for i in range(3)) > tolerance:
        return image
    bg = corners[0][:3]
    seen: set[tuple[int, int]] = set()
    queue: deque[tuple[int, int]] = deque()
    for x in range(width):
        queue.extend(((x, 0), (x, height - 1)))
    for y in range(height):
        queue.extend(((0, y), (width - 1, y)))
    while queue:
        x, y = queue.popleft()
        if (x, y) in seen or x < 0 or y < 0 or x >= width or y >= height:
            continue
        seen.add((x, y))
        r, g, b, a = px[x, y]
        if a == 0 or max(abs(r - bg[0]), abs(g - bg[1]), abs(b - bg[2])) > tolerance:
            continue
        px[x, y] = (0, 0, 0, 0)
        queue.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    return image


def main() -> None:
    SPRITES.mkdir(parents=True, exist_ok=True)
    for old_sprite in SPRITES.glob("*.png"):
        old_sprite.unlink()
    endless = json.loads(ENDLESS_CATALOG.read_text(encoding="utf-8"))
    needed: list[str] = []
    for asset in endless["assets"]:
        name = str(asset["name"])
        if name not in needed:
            needed.append(name)
    if "佑树" not in needed:
        needed.insert(0, "佑树")
    with PAIRING.open(encoding="utf-8-sig", newline="") as handle:
        pairing = {row["中文名"]: row for row in csv.DictReader(handle)}
    with SELECTION.open(encoding="utf-8-sig", newline="") as handle:
        selections = {row["角色"]: row for row in csv.DictReader(handle)}

    entries: list[dict] = []
    skipped: list[str] = []
    for name in needed:
        pair_row = pairing.get(name)
        selection = selections.get(name)
        if pair_row is None or selection is None:
            skipped.append(f"{name} (缺少配对或选图)")
            continue
        pid = pair_row["人物ID"]
        source_path = ARCHIVE / selection["预览地图"]
        with Image.open(source_path).convert("RGBA") as source:
            plan = frame_plan(selection["图源"], source.width, source.height)
            if plan is None:
                skipped.append(f"{name} ({source.width}x{source.height} {selection['图源']})")
                continue
            cell_w, cell_h, frame_index = plan
            cols = source.width // cell_w
            rows = source.height // cell_h
            if cols * rows <= frame_index:
                skipped.append(f"{name} (帧索引越界)")
                continue
            if rows == 1:
                cell = source.crop((frame_index * cell_w, 0, (frame_index + 1) * cell_w, cell_h))
            else:
                cell = source.crop((0, frame_index * cell_h, cell_w, (frame_index + 1) * cell_h))
            cell = strip_solid_background(cell)
            metrics = frame_metrics(cell)
            if metrics is None:
                skipped.append(f"{name} (侧帧为空)")
                continue
            output_path = SPRITES / f"{pid}.png"
            cell.save(output_path)
        entries.append(OrderedDict(
            id=pid,
            name=name,
            source=selection["图源"],
            source_path=str(source_path.relative_to(ROOT)).replace("\\", "/"),
            file=f"res://assets/trainers/battle_field/sprites/{pid}.png",
            frame_index=frame_index,
            source_facing="left",
            order=len(entries) + 1,
            **metrics,
        ))

    config = OrderedDict(schema=1, world_height=WORLD_HEIGHT, entries=entries)
    CONFIG.write_text(json.dumps(config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    build_contact_sheet(entries)
    print(f"battle field trainer catalog: {len(entries)} side sprites; "
          f"required {len(needed)}; world_height {WORLD_HEIGHT}")
    if skipped:
        print("skipped:", ", ".join(skipped))


def build_contact_sheet(entries: list[dict]) -> None:
    cols, cell_w, cell_h, label_h = 12, 64, 96, 16
    rows = (len(entries) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell_w, rows * (cell_h + label_h)), "#cfd8e5")
    draw = ImageDraw.Draw(sheet)
    for index, entry in enumerate(entries):
        x = (index % cols) * cell_w
        y = (index // cols) * (cell_h + label_h)
        draw.rectangle((x, y, x + cell_w - 1, y + cell_h + label_h - 1),
                       fill="#eef2f7", outline="#aab4c4")
        draw.text((x + 3, y + 2), f"{entry['id'][:11]}", fill="#17253a")
        with Image.open(ROOT / entry["file"].removeprefix("res://")).convert("RGBA") as image:
            thumb = image.resize((image.width * 3, image.height * 3), Image.Resampling.NEAREST)
            px = x + (cell_w - thumb.width) // 2
            py = y + label_h + (cell_h - label_h - thumb.height) // 2
            sheet.paste(thumb, (px, py), thumb)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW)


if __name__ == "__main__":
    main()
