#!/usr/bin/env python3
"""Build the runtime trainer catalog used by the Endless Challenge.

The existing free-battle opponent sheets stay untouched. This script merges those
86 animated sheets with static NPC front portraits from the read-only
``美术资源归档/历代训练家`` archive (deduplicated by Chinese display name), so the
Endless Challenge can draw from the full set of named NPCs already available in
the project.
"""
from __future__ import annotations

import csv
import json
from collections import OrderedDict
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
EXISTING_CONFIG = ROOT / "assets/trainers/entrance/trainers.json"
ARCHIVE = ROOT / "美术资源归档/历代训练家"
PAIRINGS = ARCHIVE / "角色配对.csv"
OUT_DIR = ROOT / "assets/trainers/endless"
PORTRAITS = OUT_DIR / "portraits"
CONFIG = OUT_DIR / "npcs.json"
PREVIEW = ROOT / "previews/endless_trainers_sheet.png"

WORLD_HEIGHT = 190.0
BANNER_HOLD_SECONDS = 0.20

# A few wide front strips do not have a square single-frame file. Prefer a
# readable frame from the front animation instead of cutting a partial pose.
STRIP_FRAME_OVERRIDES = {
    "cheryl": 2,
}
# These two only have palette-damaged animation-strip portraits in the archive
# (near-black silhouettes); leave them out rather than shipping a broken portrait.
EXCLUDED_IDS = {"janine", "shadowtriad"}


def image_metrics(path: Path, frame_size: tuple[int, int], frame_count: int) -> dict:
    image = Image.open(path).convert("RGBA")
    width, height = image.size
    if width != frame_size[0] * frame_count or height != frame_size[1]:
        raise ValueError(f"{path}: {width}x{height} does not match {frame_size} x {frame_count}")
    frames = []
    for index in range(frame_count):
        frame = image.crop((index * frame_size[0], 0, (index + 1) * frame_size[0], height))
        bbox = frame.getchannel("A").getbbox()
        if bbox is None:
            raise ValueError(f"{path}: frame {index} is empty")
        frames.append(bbox)
    union = (min(b[0] for b in frames), min(b[1] for b in frames),
             max(b[2] for b in frames), max(b[3] for b in frames))
    # Stable foot anchor: midpoint of opaque pixels in the lowest band of the union.
    band = max(1, round((union[3] - union[1]) * 0.06))
    xs: list[int] = []
    for index in range(frame_count):
        frame = image.crop((index * frame_size[0], 0, (index + 1) * frame_size[0], height))
        px = frame.load()
        for y in range(max(union[1], union[3] - band), union[3]):
            for x in range(union[0], min(frame_size[0], union[2] + 1)):
                if px[x, y][3] > 0:
                    xs.append(x)
    if not xs:
        raise ValueError(f"{path}: no opaque foot pixels")
    foot_x = (min(xs) + max(xs)) * 0.5
    return {
        "image_size": [width, height],
        "frame_size": [frame_size[0], frame_size[1]],
        "frame_count": frame_count,
        "distinct_frames": len({image.crop((i * frame_size[0], 0, (i + 1) * frame_size[0], height)).tobytes()
                                for i in range(frame_count)}),
        "frame_bboxes": [list(b) for b in frames],
        "bbox": list(union),
        "foot_anchor": [foot_x, float(union[3])],
        "anchor_in_bbox": [foot_x - union[0], float(union[3] - union[1])],
        "visible_height": union[3] - union[1],
    }


def choose_portrait(folder: Path) -> tuple[Path, tuple[int, int, int, int] | None] | None:
    files = []
    for path in sorted(folder.glob("*.png")):
        if not path.is_file():
            continue
        with Image.open(path) as image:
            size = image.size
            alpha = image.convert("RGBA").getchannel("A")
            nonempty = alpha.getbbox() is not None
        if nonempty:
            files.append((path, size))
    if not files:
        return None
    squares = [(p, s) for p, s in files if s[0] == s[1] and s[0] <= 128]
    if squares:
        def score(item: tuple[Path, tuple[int, int]]) -> tuple[int, int, str]:
            path, size = item
            name = path.name.lower()
            return (
                100 if size == (64, 64) else 0,
                50 if "rogue" in name else 0,
                40 if "front_pic" in name else 0,
                20 if "原包" not in name else 0,
                name,
            )
        path, _ = max(squares, key=score)
        return path, None
    # Fall back to a full-height square crop from a horizontal animation strip.
    candidates = [(p, s) for p, s in files if s[0] >= s[1]]
    if not candidates:
        return None
    path, (width, height) = max(candidates, key=lambda item: item[1][0])
    pid = folder.parent.name.split("_", 1)[0]
    override = STRIP_FRAME_OVERRIDES.get(pid)
    if override is not None:
        x = override * height
        if x + height <= width:
            return path, (x, 0, x + height, height)
    return path, (0, 0, height, height)


def static_entry(asset_id: str, person_key: str, name: str, source: Path, output: Path,
                 crop: tuple[int, int, int, int] | None, order: int) -> dict:
    with Image.open(source).convert("RGBA") as image:
        if crop is not None:
            image = image.crop(crop)
        image = strip_solid_background(image)
        # Keep original pixels and frame size; display scales with nearest filtering.
        image.save(output)
    info = image_metrics(output, image.size, 1)
    return OrderedDict(
        id=asset_id,
        person_key=person_key,
        name=name,
        archive_name=source.name,
        version="历代训练家资源归档",
        source_path=str(source.relative_to(ROOT)).replace("\\", "/"),
        file=f"res://assets/trainers/endless/portraits/{output.name}",
        order=order,
        **info,
        action_frame_count=1,
        action_duration=1.1,
        banner_frame=0,
        edge_frame=0,
        action_start=0,
        action_end=0,
        hold_frame=0,
        manual_override="",
        flip_h=False,
        world_scale=round(WORLD_HEIGHT / max(1, info["visible_height"]), 6),
        throw_offset=[0.0, round(WORLD_HEIGHT * 0.40, 2)],
        hold_seconds=BANNER_HOLD_SECONDS,
    )


def strip_solid_background(image: Image.Image, tolerance: int = 6) -> Image.Image:
    """Remove the opaque, single-colour backdrop found on some archived portraits.

    Only pixels connected to the image border are removed, so same-coloured clothes
    or highlights inside the character are left intact. Transparent archive images
    are returned unchanged.
    """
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
        for y in (0, height - 1):
            queue.append((x, y))
    for y in range(height):
        for x in (0, width - 1):
            queue.append((x, y))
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
    PORTRAITS.mkdir(parents=True, exist_ok=True)
    for old_portrait in PORTRAITS.glob("*.png"):
        old_portrait.unlink()
    existing = json.loads(EXISTING_CONFIG.read_text(encoding="utf-8"))
    assets: list[dict] = [dict(a) for a in existing["assets"]]
    existing_names = {str(a["name"]) for a in assets}
    next_order = max(int(a.get("order", 0)) for a in assets) + 1

    with PAIRINGS.open(encoding="utf-8-sig", newline="") as handle:
        rows = list(csv.DictReader(handle))
    skipped: list[str] = []
    added: list[dict] = []
    for row in rows:
        if row.get("定位") != "NPC" or row["中文名"] in existing_names:
            continue
        pid = row["人物ID"]
        if pid in EXCLUDED_IDS:
            skipped.append(f"{row['中文名']} ({pid}, 立绘色板异常)")
            continue
        folder = ARCHIVE / row["目录"] / "立绘"
        picked = choose_portrait(folder) if folder.exists() else None
        if picked is None:
            skipped.append(f"{row['中文名']} ({pid})")
            continue
        source, crop = picked
        asset_id = f"endless_{pid}"
        entry = static_entry(asset_id, f"endless:{pid}", row["中文名"], source,
                             PORTRAITS / f"{pid}.png", crop, next_order)
        next_order += 1
        added.append(entry)
        assets.append(entry)

    config = OrderedDict(schema=1, world_height=WORLD_HEIGHT,
                         persons=[
                             OrderedDict(key=a["person_key"], name=a["name"])
                             for a in OrderedDict((a["person_key"], a) for a in assets).values()
                         ],
                         assets=assets)
    CONFIG.write_text(json.dumps(config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    build_contact_sheet(added)
    print(f"endless trainer catalog: {len(assets)} assets, "
          f"{len({a['person_key'] for a in assets})} people; "
          f"existing {len(assets) - len(added)}, archived additions {len(added)}")
    if skipped:
        print("skipped without usable front portrait:", ", ".join(skipped))


def build_contact_sheet(entries: list[dict]) -> None:
    if not entries:
        return
    cols = 8
    cell = 92
    label_h = 18
    rows = (len(entries) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (cell + label_h)), "#d7dde7")
    draw = ImageDraw.Draw(sheet)
    for index, entry in enumerate(entries):
        x = (index % cols) * cell
        y = (index // cols) * (cell + label_h)
        draw.rectangle((x, y, x + cell - 1, y + cell + label_h - 1), fill="#eef2f7", outline="#aab4c4")
        draw.text((x + 3, y + 2), f"{entry['order']:03d} {entry['id']}", fill="#17253a")
        with Image.open(ROOT / entry["file"].removeprefix("res://")).convert("RGBA") as image:
            scale = min(80.0 / image.width, 80.0 / image.height)
            size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
            thumb = image.resize(size, Image.Resampling.NEAREST)
            px = x + (cell - size[0]) // 2
            py = y + label_h + (cell - label_h - size[1]) // 2
            sheet.paste(thumb, (px, py), thumb)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW)


if __name__ == "__main__":
    main()
