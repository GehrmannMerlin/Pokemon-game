"""Extract upright object cut-outs from the normalized Emerald tile maps.

The story map is still driven by its 2D grid. For the 2.5D presentation this
tool collects visual objects (trees, buildings, bushes, signs, cliffs...), cuts
their pixels out of the original composed map art, and writes one cut-out
sheet plus a small JSON description per overworld map. The runtime puts those
cut-outs on upright camera-facing quads and replaces their footprint with a
plain ground metatile. This keeps the original pixel art intact while giving
the map real vertical extent and depth occlusion.
"""
from __future__ import annotations

import argparse
import collections
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
EMERALD = ROOT / "assets" / "maps" / "emerald"
MAPS = EMERALD / "maps"
OUTPUT = EMERALD / "objects3d"
CELL = 16
ATLAS_COLUMNS = 16
WATER_BEHAVIORS = {
    "MB_POND_WATER", "MB_INTERIOR_DEEP_WATER", "MB_DEEP_WATER", "MB_WATERFALL",
    "MB_SOOTOPOLIS_DEEP_WATER", "MB_OCEAN_WATER", "MB_SEAWEED", "MB_SEAWEED_NO_SURFACING",
    "MB_WATER_DOOR", "MB_WATER_SOUTH_ARROW_WARP",
}
GRASS_BEHAVIORS = {
    "MB_TALL_GRASS", "MB_LONG_GRASS", "MB_LONG_GRASS_SOUTH_EDGE", "MB_ASHGRASS", "MB_SHORT_GRASS",
}
UPRIGHT_GRASS_BEHAVIORS = {
    "MB_TALL_GRASS", "MB_LONG_GRASS", "MB_LONG_GRASS_SOUTH_EDGE", "MB_ASHGRASS",
}
# Whole objects up to this size are kept as one cut-out. Larger components are
# split into local 4x4 tile chunks so huge forest or cliff walls do not become
# one map-sized sheet floating at the southern map edge.
MAX_WHOLE_WIDTH = 12
MAX_WHOLE_HEIGHT = 10
CHUNK_WIDTH = 4
CHUNK_HEIGHT = 4
GREEN_FRACTION = 0.6
OVERLAY_CLEAR_THRESHOLD = 0.15
SHEET_MAX_WIDTH = 2048


def load_json(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def load_image(path: Path) -> Image.Image:
    return Image.open(path).convert("RGBA")


def alpha_composite(base: np.ndarray, top: np.ndarray) -> np.ndarray:
    out = base.astype(np.float32) / 255.0
    over = top.astype(np.float32) / 255.0
    a = over[..., 3:4]
    out[..., :3] = over[..., :3] * a + out[..., :3] * (1.0 - a)
    out[..., 3:4] = over[..., 3:4] + out[..., 3:4] * (1.0 - a)
    return np.clip(out * 255.0 + 0.5, 0, 255).astype(np.uint8)


class MapArt:
    def __init__(self, map_data: dict):
        self.map_data = map_data
        self.width = int(map_data["width"])
        self.height = int(map_data["height"])
        tilesets = map_data["tilesets"]
        atlas_files = tilesets["atlas_files"]
        self.atlas = {
            name: load_image(EMERALD / relative_path)
            for name, relative_path in atlas_files.items()
        }
        self.atlas_arrays = {name: np.asarray(image) for name, image in self.atlas.items()}
        tile_index_path = EMERALD / tilesets["tile_id_map"]
        tile_index = load_json(tile_index_path)
        self.metatiles = {
            int(record["global_metatile_id"]): record
            for record in tile_index.get("metatiles", [])
            if isinstance(record, dict)
        }
        self.ground_detail = {}
        for entry in map_data.get("ground_detail", []) or []:
            if not isinstance(entry, dict):
                continue
            cell = entry.get("cell", {})
            self.ground_detail[(int(cell.get("x", -1)), int(cell.get("y", -1)))] = int(
                entry.get("metatile_id", -1)
            )
        self.animation_tiles = []
        self.animation_palettes = {}
        for animation in map_data.get("animation_refs", []) or []:
            if not isinstance(animation, dict) or animation.get("playback_status") != "resolved":
                continue
            sequence = animation.get("frame_sequence", [])
            frames = animation.get("frames", [])
            if not sequence or not frames:
                continue
            frame_index = int(sequence[0])
            frame = next((item for item in frames if int(item.get("index", -1)) == frame_index), None)
            if frame is None:
                continue
            palette_outputs = frame.get("palette_outputs", {}) or {}
            palette_images = {}
            for palette_id, relative_path in palette_outputs.items():
                path = EMERALD / relative_path
                if path.is_file():
                    palette_images[int(palette_id)] = np.asarray(load_image(path))
            if not palette_images:
                continue
            self.animation_tiles.append({
                "start": int(animation.get("tile_start", -1)),
                "count": int(animation.get("tile_count", 0)),
                "palettes": palette_images,
            })

    def cell_image(self, cell: dict, x: int, y: int) -> np.ndarray:
        metatile_id = int(cell.get("metatile_id", 0))
        atlas_x, atlas_y = (metatile_id % ATLAS_COLUMNS) * CELL, (metatile_id // ATLAS_COLUMNS) * CELL
        art = self.atlas_arrays["ground"][atlas_y:atlas_y + CELL, atlas_x:atlas_x + CELL].copy()
        overlay_name = "behind_entities" if int(cell.get("layer_type", 0)) == 1 else "foreground"
        overlay = self.atlas_arrays[overlay_name][atlas_y:atlas_y + CELL, atlas_x:atlas_x + CELL]
        art = alpha_composite(art, overlay)
        detail_id = self.ground_detail.get((x, y), -1)
        if 0 <= detail_id < 1024:
            dx, dy = (detail_id % ATLAS_COLUMNS) * CELL, (detail_id // ATLAS_COLUMNS) * CELL
            detail = self.atlas_arrays["ground"][dy:dy + CELL, dx:dx + CELL]
            art = alpha_composite(art, detail)
        # Animated tiles are composited with their first frame so doors,
        # screens and other decorations are present on the upright cut-outs.
        meta = self.metatiles.get(metatile_id, {})
        for entry_index, entry in enumerate(meta.get("tile_entries", [])):
            tile_id = int(entry.get("tile_id", -1))
            palette_id = int(entry.get("palette", 0))
            for animation in self.animation_tiles:
                if not animation["start"] <= tile_id < animation["start"] + animation["count"]:
                    continue
                frame = animation["palettes"].get(palette_id)
                if frame is None:
                    continue
                local_tile = tile_id - animation["start"]
                columns = frame.shape[1] // 8
                if columns <= 0:
                    break
                tx, ty = (local_tile % columns) * 8, (local_tile // columns) * 8
                if ty + 8 > frame.shape[0] or tx + 8 > frame.shape[1]:
                    break
                tile = frame[ty:ty + 8, tx:tx + 8].copy()
                if bool(entry.get("flip_h", False)):
                    tile = tile[:, ::-1]
                if bool(entry.get("flip_v", False)):
                    tile = tile[::-1, :]
                subcell = entry_index % 4
                px, py = (subcell % 2) * 8, (subcell // 2) * 8
                patch = art[py:py + 8, px:px + 8]
                art[py:py + 8, px:px + 8] = alpha_composite(patch, tile)
                break
        return art

    def overlay_coverage(self, cell: dict) -> float:
        metatile_id = int(cell.get("metatile_id", 0))
        atlas_x, atlas_y = (metatile_id % ATLAS_COLUMNS) * CELL, (metatile_id // ATLAS_COLUMNS) * CELL
        overlay_name = "behind_entities" if int(cell.get("layer_type", 0)) == 1 else "foreground"
        overlay = self.atlas_arrays[overlay_name][atlas_y:atlas_y + CELL, atlas_x:atlas_x + CELL]
        return float((overlay[..., 3] > 128).mean())


def green_fraction(image: np.ndarray) -> float:
    visible = image[..., 3] > 128
    total = int(visible.sum())
    if total == 0:
        return 0.0
    rgb = image[..., :3].astype(np.float32)
    green = (rgb[..., 1] > rgb[..., 0] * 1.05) & (rgb[..., 1] > rgb[..., 2] * 1.05) & visible
    return float(green.sum() / total)


def connected_components(cells: dict[tuple[int, int], dict]) -> list[list[tuple[int, int]]]:
    labels: dict[tuple[int, int], int] = {}
    components: list[list[tuple[int, int]]] = []
    for start in cells:
        if start in labels:
            continue
        category = cells[start]["plant"]
        component = []
        queue = collections.deque([start])
        labels[start] = len(components)
        while queue:
            x, y = queue.popleft()
            component.append((x, y))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                neighbour = (x + dx, y + dy)
                if neighbour in cells and neighbour not in labels and cells[neighbour]["plant"] == category:
                    labels[neighbour] = len(components)
                    queue.append(neighbour)
        components.append(component)
    return components


def split_component(component: list[tuple[int, int]]) -> list[list[tuple[int, int]]]:
    xs = [cell[0] for cell in component]
    ys = [cell[1] for cell in component]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    if x1 - x0 + 1 <= MAX_WHOLE_WIDTH and y1 - y0 + 1 <= MAX_WHOLE_HEIGHT:
        return [component]
    cell_set = set(component)
    pieces = []
    for chunk_y in range(y0, y1 + 1, CHUNK_HEIGHT):
        for chunk_x in range(x0, x1 + 1, CHUNK_WIDTH):
            piece = [
                cell for cell in component
                if chunk_x <= cell[0] < chunk_x + CHUNK_WIDTH and chunk_y <= cell[1] < chunk_y + CHUNK_HEIGHT
            ]
            if piece:
                pieces.append(piece)
    return pieces


def compose_piece_image(
    piece: list[tuple[int, int]], cell_images: dict[tuple[int, int], np.ndarray]
) -> tuple[Image.Image, int, int]:
    xs = [cell[0] for cell in piece]
    ys = [cell[1] for cell in piece]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    canvas = np.zeros(((y1 - y0 + 1) * CELL, (x1 - x0 + 1) * CELL, 4), dtype=np.uint8)
    for cell in piece:
        cx, cy = cell
        px, py = (cx - x0) * CELL, (cy - y0) * CELL
        existing = canvas[py:py + CELL, px:px + CELL]
        canvas[py:py + CELL, px:px + CELL] = alpha_composite(existing, cell_images[cell])
    image = Image.fromarray(canvas, "RGBA")
    bounds = image.getbbox()
    if bounds is None:
        return image, 0, 0
    cropped = image.crop(bounds)
    # bounds[3] is the exclusive bottom edge of the visible pixels, which is
    # exactly the ground line the upright cut-out stands on.
    return cropped, x0 * CELL + bounds[0], y0 * CELL + bounds[3]


def choose_fill_metatile(map_data: dict, overlay_coverages: dict[tuple[int, int], float]) -> int:
    counts = collections.Counter()
    fallback = collections.Counter()
    for y, row in enumerate(map_data.get("grid", [])):
        for x, cell in enumerate(row):
            behavior = str(cell.get("behavior_name", ""))
            if behavior in WATER_BEHAVIORS or int(cell.get("collision", 0)) != 0:
                continue
            metatile_id = int(cell.get("metatile_id", 0))
            fallback[metatile_id] += 1
            if behavior in GRASS_BEHAVIORS:
                continue
            if overlay_coverages.get((x, y), 0.0) > 0.05:
                continue
            counts[metatile_id] += 1
    if counts:
        return counts.most_common(1)[0][0]
    if fallback:
        return fallback.most_common(1)[0][0]
    return 0


def pack_sheet(images: list[Image.Image]) -> tuple[Image.Image, list[tuple[int, int]]]:
    order = sorted(range(len(images)), key=lambda index: (-images[index].height, images[index].width))
    positions: list[tuple[int, int]] = [(0, 0)] * len(images)
    x = y = row_height = sheet_width = 0
    for index in order:
        image = images[index]
        if x + image.width > SHEET_MAX_WIDTH and x > 0:
            x = 0
            y += row_height
            row_height = 0
        positions[index] = (x, y)
        x += image.width
        row_height = max(row_height, image.height)
        sheet_width = max(sheet_width, x)
    sheet_height = y + row_height
    sheet = Image.new("RGBA", (max(1, sheet_width), max(1, sheet_height)), (0, 0, 0, 0))
    for index, image in enumerate(images):
        sheet.paste(image, positions[index])
    return sheet, positions


def build_map(map_id: str) -> dict:
    map_data = load_json(MAPS / f"{map_id}.json")
    overworld = map_data.get("map_role") == "overworld"
    art = MapArt(map_data)
    cell_images: dict[tuple[int, int], np.ndarray] = {}
    overlay_coverages: dict[tuple[int, int], float] = {}
    candidates: dict[tuple[int, int], dict] = {}
    grass_coords: list[tuple[int, int]] = []
    for y, row in enumerate(map_data.get("grid", [])):
        for x, cell in enumerate(row):
            composed = art.cell_image(cell, x, y)
            cell_images[(x, y)] = composed
            coverage = art.overlay_coverage(cell)
            overlay_coverages[(x, y)] = coverage
            behavior = str(cell.get("behavior_name", ""))
            if behavior in WATER_BEHAVIORS:
                continue
            if behavior in UPRIGHT_GRASS_BEHAVIORS and int(cell.get("collision", 0)) == 0:
                grass_coords.append((x, y))
                continue
            visible = int((composed[..., 3] > 128).sum())
            if visible < 24:
                continue
            blocked = int(cell.get("collision", 0)) != 0
            if overworld:
                if not blocked and coverage <= OVERLAY_CLEAR_THRESHOLD:
                    continue
            elif not blocked:
                # Interior overlay-only tiles are usually floor mats, rugs or
                # wall trim. Only blocked cells (walls, counters, shelves and
                # furniture) become upright objects; floors stay on the plane.
                continue
            candidates[(x, y)] = {"plant": green_fraction(composed) >= GREEN_FRACTION}
    fill_metatile = choose_fill_metatile(map_data, overlay_coverages)
    components = connected_components(candidates)
    pieces: list[tuple[list[tuple[int, int]], bool]] = []
    kept_cells: set[tuple[int, int]] = set()
    for component in components:
        plant = candidates[component[0]]["plant"]
        for piece in split_component(component):
            pieces.append((piece, plant))
            kept_cells.update(piece)
    images: list[Image.Image] = []
    objects: list[dict] = []
    for piece, plant in pieces:
        image, base_x, base_z = compose_piece_image(piece, cell_images)
        if image.width == 0 or image.height == 0:
            continue
        images.append(image)
        min_x = min(cell[0] for cell in piece)
        max_x = max(cell[0] for cell in piece)
        min_y = min(cell[1] for cell in piece)
        max_y = max(cell[1] for cell in piece)
        objects.append({
            "x": float(base_x) + image.width * 0.5,
            "z": float(base_z),
            "w": image.width,
            "h": image.height,
            "kind": "plant" if plant else "structure",
            "footprint": [min_x, min_y, max_x - min_x + 1, max_y - min_y + 1],
        })
    # Tall-grass blades are separated from the flat ground underneath by
    # removing every colour that also exists in the plain fill tile. The
    # resulting transparent cut-out is repeated as an upright 16x16 tuft.
    grass_types: list[dict] = []
    grass_entries: list[list[int]] = []
    grass_type_lookup: dict[bytes, int] = {}
    base_x, base_y = (fill_metatile % ATLAS_COLUMNS) * CELL, (fill_metatile // ATLAS_COLUMNS) * CELL
    fill_colors = {
        tuple(int(value) for value in pixel[:3])
        for pixel in art.atlas_arrays["ground"][base_y:base_y + CELL, base_x:base_x + CELL].reshape(-1, 4)
    }
    for x, y in grass_coords:
        cell_image = cell_images[(x, y)].copy()
        blade = np.zeros_like(cell_image)
        kept = 0
        for py in range(CELL):
            for px in range(CELL):
                pixel = cell_image[py, px]
                if int(pixel[3]) <= 128:
                    continue
                if tuple(int(value) for value in pixel[:3]) in fill_colors:
                    continue
                blade[py, px] = pixel
                kept += 1
        if kept < 8 or kept > 220:
            continue
        signature = blade.tobytes()
        type_index = grass_type_lookup.get(signature)
        if type_index is None:
            type_index = len(grass_types)
            grass_type_lookup[signature] = type_index
            grass_types.append({
                "image": Image.fromarray(blade, "RGBA"),
                "w": CELL,
                "h": CELL,
            })
        grass_entries.append([x, y, type_index])
    grass_cells = {(entry[0], entry[1]) for entry in grass_entries}
    kept_cells.update(grass_cells)
    clear_cells = kept_cells
    if objects or grass_types:
        grass_images = [entry["image"] for entry in grass_types]
        images.extend(grass_images)
        sheet, positions = pack_sheet(images)
        OUTPUT.mkdir(parents=True, exist_ok=True)
        sheet.save(OUTPUT / f"{map_id}.png")
        for obj, position, image in zip(objects, positions, images):
            obj["atlas"] = [position[0], position[1], image.width, image.height]
        object_count = len(objects)
        for index, grass_type in enumerate(grass_types):
            position = positions[object_count + index]
            grass_type["atlas"] = [position[0], position[1], grass_type["w"], grass_type["h"]]
            grass_type.pop("image", None)
        metadata = {
            "schema_version": 1,
            "map_id": map_id,
            "fill_metatile": fill_metatile,
            "clear": [[x, y] for x, y in sorted(clear_cells)],
            "objects": objects,
            "grass_types": grass_types,
            "grass": grass_entries,
        }
        (OUTPUT / f"{map_id}.json").write_text(
            json.dumps(metadata, ensure_ascii=False, separators=(",", ":")) + "\n",
            encoding="utf-8",
        )
        return {
            "map_id": map_id,
            "objects": len(objects),
            "grass": len(grass_entries),
            "clear_cells": len(clear_cells),
            "sheet": [sheet.width, sheet.height],
        }
    return {"map_id": map_id, "objects": 0, "grass": len(grass_entries), "clear_cells": len(clear_cells)}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--maps", nargs="*", help="map IDs to build (default: all overworld maps)")
    parser.add_argument("--all", action="store_true", help="deprecated: all maps are built now")
    args = parser.parse_args()
    if args.maps:
        map_ids = args.maps
    else:
        map_ids = []
        for path in sorted(MAPS.glob("*.json")):
            data = load_json(path)
            map_ids.append(path.stem)
    results = []
    for map_id in map_ids:
        result = build_map(map_id)
        results.append(result)
        print(json.dumps(result, ensure_ascii=False))
    (OUTPUT / "_summary.json").write_text(
        json.dumps(results, ensure_ascii=False, indent=1) + "\n", encoding="utf-8"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
