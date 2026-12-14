"""Adapt archived SpriteCollab art to this project's 128px Godot atlases."""
from __future__ import annotations

import argparse
import bisect
import itertools
import os
import xml.etree.ElementTree as etree
from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass
from functools import partial
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "美术资源归档" / "SpriteCollab御三家"
KANTO_SOURCE = ROOT / "美术资源归档" / "SpriteCollab初代"
EVOLUTION_SOURCE = ROOT / "美术资源归档" / "SpriteCollab后续进化"
JOHTO_SOURCE = ROOT / "美术资源归档" / "SpriteCollab第二世代"
TARGET = ROOT / "assets" / "pokemon"
DEX = [*range(152, 161), *range(387, 396), 495, 496, *range(498, 504),
       *range(650, 656), *range(722, 731), *range(810, 819)]
CELL = 128
ANCHOR_X, ANCHOR_Y = 64, 83
NATIVE_ROWS = [0, 7, 6, 5, 4, 3, 2, 1]
# Fallbacks are ordered by similarity to the desired role.
ROLES = {
    "idle": ("Idle", "Walk"),
    "walk": ("Walk",),
    "hop": ("Hop", "LeapForth", "Walk"),
    "hurt": ("Hurt", "Pain", "Idle", "Walk"),
    "down": ("Faint", "Sleep", "Hurt", "Idle", "Walk"),
    "dash": ("Charge", "QuickStrike", "Attack", "Strike", "Swing", "Walk"),
    "dodge": ("Rotate", "Twirl", "Hop", "Walk"),
    "clash": ("Double", "SpAttack", "Shoot", "Attack", "Walk"),
    "melee": ("Attack", "Strike", "Swing", "Walk"),
    "swing": ("Slice", "Swing", "Strike", "Attack", "Walk"),
    "kick": ("Kick", "Strike", "Attack", "Swing", "Walk"),
    "ranged": ("Shoot", "SpAttack", "Emit", "Ricochet", "Strike", "Attack", "Swing", "Walk"),
    "special": ("SpAttack", "Shoot", "Emit", "Ricochet", "Strike", "Attack", "Swing", "Walk"),
    "ground": ("Rumble", "Slam", "SpAttack", "Strike", "Attack", "Swing", "Walk"),
}
FLYING = {169, 462, 722, 723, 724}
JOHTO_ALREADY_PRESENT = {
    152, 153, 154, 155, 156, 157, 158, 159, 160, 169, 182, 186, 196, 197, 199, 208,
    212, 230, 233, 242,
}
JOHTO_DEX = sorted(set(range(152, 252)) - JOHTO_ALREADY_PRESENT)
JOHTO_FLYING = {163, 164, 165, 166, 176, 178, 187, 188, 189, 193, 198, 207, 225, 226, 227, 249, 250, 251}

@dataclass(frozen=True)
class Clip:
    art: Image.Image
    shadow: Image.Image
    width: int
    height: int
    durations: tuple[int, ...]
    hit: int

    def frames(self, row: int):
        for column in range(len(self.durations)):
            box = (column * self.width, row * self.height,
                   (column + 1) * self.width, (row + 1) * self.height)
            art, shadow = self.art.crop(box), self.shadow.crop(box)
            marker = next(
                (offset for offset, rgba in enumerate(shadow.getdata()) if rgba == (255, 255, 255, 255)),
                None,
            )
            if marker is not None:
                sy, sx = divmod(marker, self.width)
            else:
                sx, sy = self.width // 2, self.height // 2
            yield art, sx, sy

    @property
    def rows(self):
        return self.art.height // self.height


def read_clips(source: Path, flying: bool, optional_flight: bool = False):
    manifest = etree.parse(source / "AnimData.xml")
    entries = {node.findtext("Name"): node for node in manifest.findall("./Anims/Anim")}
    aliases = {}

    roles_to_find = ROLES | ({"flight": ("Fly", "Hover", "Float", "Hop")} if flying or optional_flight else {})
    for role, options in roles_to_find.items():
        for name in options:
            if name not in entries:
                continue
            visited = {name}
            while alias := entries[name].findtext("CopyOf"):
                if alias in visited:
                    raise ValueError(f"{source}: animation alias cycle at {alias}")
                visited.add(alias)
                name = alias
            aliases[role] = name
            break
        else:
            if role == "flight" and optional_flight:
                continue
            raise ValueError(f"{source}: no clip for {role}")

    clips = {}
    for name in set(aliases.values()):
        entry = entries[name]
        art = Image.open(source / f"{name}-Anim.png").convert("RGBA")
        shadow = Image.open(source / f"{name}-Shadow.png").convert("RGBA")
        width = int(entry.findtext("FrameWidth"))
        height = int(entry.findtext("FrameHeight"))
        durations = tuple(int(f.text) for f in entry.findall("./Durations/Duration"))
        if not durations or any(duration <= 0 for duration in durations):
            raise ValueError(f"{source}: invalid timing for {name}")
        if (art.size != shadow.size or art.width != width * len(durations)
                or art.height not in (height, 8 * height)):
            raise ValueError(f"{source}: invalid sheet dimensions for {name}")
        hit = int(entry.findtext("HitFrame", entry.findtext("ReturnFrame", str(len(durations) - 1))))
        clips[name] = Clip(art, shadow, width, height, durations, min(max(hit, 0), len(durations) - 1))
    return aliases, clips


def render_frame(art, sx, sy, scale):
    box = art.getbbox()
    if box is None:
        return Image.new("RGBA", (CELL, CELL))
    left, top, right, bottom = box
    resized = art.crop(box).resize((round((right - left) * scale), round((bottom - top) * scale)),
                                  Image.Resampling.NEAREST)
    x = max(0, min(CELL - resized.width, ANCHOR_X + round((left - sx) * scale)))
    y = max(0, min(CELL - resized.height, ANCHOR_Y + 1 - round((sy - top + 1) * scale)))
    cell = Image.new("RGBA", (CELL, CELL))
    cell.paste(resized, (x, y))
    return cell


def resize_ratio(clips, idle_clip=None):
    max_dimension = 1
    for clip in clips.values():
        for row in range(clip.rows):
            for art, _, _ in clip.frames(row):
                if box := art.getbbox():
                    max_dimension = max(max_dimension, box[2] - box[0], box[3] - box[1])
    # Keep a single pixel scale across all states for a species.
    limit = CELL / max_dimension
    if idle_clip is not None:
        max_idle_height = max(
            box[3] - box[1] for row in range(idle_clip.rows)
            for art, _, _ in idle_clip.frames(row) if (box := art.getbbox()) is not None
        )
        limit = min(limit, (ANCHOR_Y + 1) / max_idle_height)
    return next((ratio for ratio in (2, 1.75, 1.5, 1.25, 1) if ratio <= limit), limit)


def build_atlas(clip, idle_clip, scale, kind):
    idle = kind == "idle"
    ncols = 8 if idle else len(clip.durations)
    atlas = Image.new("RGBA", (ncols * CELL, 8 * CELL))
    end_frames = tuple(itertools.accumulate(clip.durations))
    positions = [bisect.bisect_right(end_frames, i * end_frames[-1] / 8) for i in range(8)]
    for row, source_row in enumerate(NATIVE_ROWS):
        base, base_x, base_shadow_y = next(idle_clip.frames(source_row if idle_clip.rows > 1 else 0))
        if not (base_box := base.getbbox()):
            raise ValueError("empty standing baseline")
        base_y = base_box[3] - 1
        ground_delta = base_y - base_shadow_y
        base_cell = render_frame(base, base_x, base_y, scale)
        frames = list(clip.frames(source_row if clip.rows > 1 else 0))
        for col, column in enumerate(positions if idle else range(ncols)):
            art, sx, sy = frames[column]
            if art.getbbox() is None:
                cell = base_cell.copy()
            elif idle:
                cell = render_frame(art, sx, art.getbbox()[3] - 1, scale)
                if len(set(positions)) == 1 or frames[0][0].tobytes() == frames[-1][0].tobytes() and len(frames) == 2:
                    dy = (0, 1, 1, 0, -1, -1, 0, 0)[col]
                    cell = Image.new("RGBA", base_cell.size)
                    cell.paste(base_cell, (0, dy))
                cell.paste(base_cell.crop((0, ANCHOR_Y - 8, CELL, CELL)), (0, ANCHOR_Y - 8))
            else:
                # Godot already animates vertical motion for jump and flight.
                feet_y = art.getbbox()[3] - 1 if kind in {"hop", "flight"} else sy + ground_delta
                cell = render_frame(art, sx, feet_y, scale)
            atlas.paste(cell, (col * CELL, row * CELL))
    return atlas


def convert(dex: int, output: Path, source_root: Path, group: str):
    stem = f"{dex:04d}"
    dex_source = source_root / stem
    source = dex_source / "sprite" if group in {"evolutions", "johto"} else dex_source
    is_johto_flyer = group == "johto" and dex in JOHTO_FLYING
    roles, clips = read_clips(
        source,
        group == "kanto" or dex in FLYING or is_johto_flyer,
        optional_flight=group == "johto" and not is_johto_flyer,
    )
    destination = output / "sprites" / group / stem
    destination.mkdir(parents=True, exist_ok=True)
    emitted = set()
    metadata = []
    idle_clip = clips[roles["idle"]]
    scale = resize_ratio(clips, idle_clip if group in {"kanto", "evolutions", "johto"} else None)
    for role, name in roles.items():
        clip = clips[name]
        # Idle and airborne states use different frame and anchor processing.
        mode = role if role in {"idle", "hop", "flight"} else "combat"
        if group == "kanto" and role == "flight" and name == roles["hop"]:
            mode = "hop"
        output_name = f"{mode}-{name.lower()}"
        if output_name not in emitted:
            build_atlas(clip, idle_clip, scale, mode).save(destination / f"{output_name}.png")
            emitted.add(output_name)
        durations = "1, 1, 1, 1, 1, 1, 1, 1" if role == "idle" else ", ".join(map(str, clip.durations))
        metadata.append(f'\t\t"{role}": ["{output_name}", {clip.hit}, [{durations}]],')
    portrait_source = (
        dex_source / "portrait" / "Normal.png"
        if group in {"evolutions", "johto"}
        else source / "portrait.png"
    )
    Image.open(portrait_source).convert("RGBA").save(output / "portraits" / f"{stem}.png")
    return [f'\t"{stem}": {{', *metadata, '\t},']


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source_group = parser.add_mutually_exclusive_group()
    source_group.add_argument("--kanto", action="store_true", help="Import Kanto entries #0010 through #0151.")
    source_group.add_argument("--evolutions", action="store_true",
                              help="Import the 25 later evolutions descending from the Kanto roster.")
    source_group.add_argument("--johto", action="store_true",
                              help="Import the 80 missing normal forms from the second generation.")
    parser.add_argument("--output", type=Path, default=TARGET, help="Destination pokemon asset directory.")
    parser.add_argument("--workers", type=int, default=min(6, os.cpu_count() or 1))
    args = parser.parse_args()
    if args.kanto:
        group, source, dex, metadata = "kanto", KANTO_SOURCE, range(10, 152), "kanto_animations.gd"
    elif args.johto:
        group, source, dex, metadata = "johto", JOHTO_SOURCE, JOHTO_DEX, "johto_animations.gd"
    elif args.evolutions:
        group = "evolutions"
        source = EVOLUTION_SOURCE
        dex = [169, 182, 186, 196, 197, 199, 208, 212, 230, 233, 242,
               462, 463, 464, 465, 466, 467, 470, 471, 474, 700, 863, 865, 900, 979]
        metadata = "evolution_animations.gd"
    else:
        group, source, dex, metadata = "starters", SOURCE, DEX, "starter_animations.gd"
    for folder in ["data", "portraits"]:
        (args.output / folder).mkdir(parents=True, exist_ok=True)
    data = [
        "extends RefCounted",
        "",
        "# Generated by scripts/tools/import_starter_animations.py.",
        "# Each clip stores the atlas stem, source contact cell, and frame durations.",
        "const CLIPS := {",
    ]
    convert_entry = partial(convert, output=args.output, source_root=source, group=group)
    with ProcessPoolExecutor(max_workers=args.workers) as executor:
        for entry, definitions in zip(dex, executor.map(convert_entry, dex)):
            print(f"Imported #{entry:04d}", flush=True)
            data.extend(definitions)
    data.extend(["}", ""])
    (args.output / "data" / metadata).write_text("\n".join(data), encoding="utf-8")


if __name__ == "__main__":
    main()

