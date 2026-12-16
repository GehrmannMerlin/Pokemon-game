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
# Fallbacks are ordered by similarity to the desired role. Non-idle roles use
# the first candidate that visibly moves in all eight directions; the extra
# tail entries only cover sources whose earlier clips are static in some views.
ROLES = {
    "idle": ("Idle", "DeepBreath", "LookUp", "Nod", "Walk"),
    "walk": ("Walk", "Attack", "Hop"),
    "hop": ("Hop", "LeapForth", "Walk", "Rotate"),
    "hurt": ("Hurt", "Pain", "Cringe", "Idle", "Walk", "Attack", "Hop"),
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
ALTERNATE_ROLES = {"flight": ("Fly", "Hover", "Float", "Hop", "LeapForth")}
FLYING = {169, 462, 722, 723, 724}
HOENN_SOURCE = ROOT / "美术资源归档" / "SpriteCollab第三第四世代" / "sprite"
HOENN_DEX = list(range(252, 387))
SINNOH_SOURCE = ROOT / "美术资源归档" / "SpriteCollab第三第四世代" / "sprite"
SINNOH_DEX = list(range(387, 494))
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
    options_by_role = dict(ROLES)
    if flying or optional_flight:
        options_by_role["flight"] = ALTERNATE_ROLES["flight"]
    clips: dict[str, Clip] = {}
    activity_cache: dict[tuple[str, bool], tuple[int, int]] = {}

    def activity(name: str, normalize_translation: bool = False) -> tuple[int, int]:
        key = (name, normalize_translation)
        if key not in activity_cache:
            row_scores = effective_direction_scores(clips[name], normalize_translation)
            activity_cache[key] = (sum(score > 0 for score in row_scores), sum(row_scores))
        return activity_cache[key]

    def resolve(name: str) -> str:
        visited = set()
        while name in entries and (alias := entries[name].findtext("CopyOf")):
            if name in visited:
                raise ValueError(f"{source}: animation alias cycle at {name}")
            visited.add(name)
            name = alias
        return name

    def load_clip(name: str) -> Clip | None:
        name = resolve(name)
        if name in clips:
            return clips[name]
        art_path, shadow_path = source / f"{name}-Anim.png", source / f"{name}-Shadow.png"
        if name not in entries or not art_path.exists() or not shadow_path.exists():
            return None
        entry = entries[name]
        art = Image.open(art_path).convert("RGBA")
        shadow = Image.open(shadow_path).convert("RGBA")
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
        return clips[name]

    aliases = {}
    for role, options in options_by_role.items():
        candidates = []
        for option in options:
            if option not in entries:
                continue
            name = resolve(option)
            if load_clip(name) is not None and name not in candidates:
                candidates.append(name)
        if not candidates:
            if role == "flight" and optional_flight:
                continue
            raise ValueError(f"{source}: no clip for {role}")
        if role == "idle":
            # The idle atlas has its own eight-frame sampling and foot-locked
            # breathing fallback, so it only needs an intrinsically moving
            # source when every sampled frame would otherwise be identical.
            selected = candidates[0]
            if idle_motion_score(clips[selected]) == 0:
                selected = next((name for name in candidates[1:] if idle_motion_score(clips[name]) > 0), selected)
        else:
            # Hop and flight atlases anchor the feet to the shared anchor
            # because Godot supplies the actual vertical displacement. Every
            # other role keeps the source's vertical offset. Score each
            # candidate with the same anchoring its atlas will use, then take
            # the first semantically suitable source that moves in every
            # direction. This keeps cast/ground clips from falling back to a
            # more animated but less appropriate swing whenever a sparse
            # Shoot/SpAttack/Rumble clip is available.
            normalize_translation = role in {"hop", "flight"}
            selected = next(
                (name for name in candidates if activity(name, normalize_translation)[0] == 8),
                None,
            )
            if selected is None:
                # Optional flight is only emitted when its source really
                # animates; a pose-frozen hover adds no flapping or glide.
                if role == "flight" and optional_flight:
                    continue
                selected = max(
                    candidates,
                    key=lambda name: (*activity(name, normalize_translation), -candidates.index(name)),
                )
        aliases[role] = selected
    return aliases, clips


def motion_coverage(clip: Clip, normalize_translation: bool = False) -> int:
    """Count source directions that visibly change pose during the clip."""
    return sum(score > 0 for score in motion_scores_by_row(clip, normalize_translation))


def effective_direction_scores(clip: Clip, normalize_translation: bool = False) -> tuple[int, ...]:
    """Return motion scores for the eight output rows of a role atlas."""
    scores = motion_scores_by_row(clip, normalize_translation)
    if len(scores) == 1:
        # A single-direction source is reused for every output direction.
        return (scores[0],) * 8
    return tuple(scores[:8]) + (0,) * max(0, 8 - len(scores))


def motion_scores_by_row(clip: Clip, normalize_translation: bool = False) -> tuple[int, ...]:
    scores = []
    for row in range(clip.rows):
        previous = None
        changes = 0
        for art, sx, sy in clip.frames(row):
            if normalize_translation:
                box = art.getbbox()
                pivot_y = box[3] - 1 if box else sy
                cell = render_frame(art, sx, pivot_y, 1.0)
            else:
                cell = render_frame(art, sx, sy, 1.0)
            signature = cell.tobytes()
            if previous is not None and signature != previous:
                changes += 1
            previous = signature
        scores.append(changes)
    return tuple(scores)


def motion_score(clip: Clip, normalize_translation: bool = False) -> int:
    """Count visible pose changes across the eight source directions."""
    return sum(motion_scores_by_row(clip, normalize_translation))


def idle_motion_score(clip: Clip) -> int:
    changes = 0
    for row in range(clip.rows):
        frames = list(clip.frames(row))
        base, base_x, base_shadow_y = frames[0]
        if not (box := base.getbbox()):
            continue
        ground_delta = box[3] - 1 - base_shadow_y
        baseline = render_frame(base, base_x, box[3] - 1, 1.0)
        foot_strip = baseline.crop((0, ANCHOR_Y - 2, CELL, CELL))
        previous = None
        for art, sx, sy in frames:
            cell = render_frame(art, sx, sy + ground_delta, 1.0)
            cell.paste(foot_strip, (0, ANCHOR_Y - 2))
            signature = cell.tobytes()
            if previous is not None and signature != previous:
                changes += 1
            previous = signature
    return changes


def compact_flight_loop(clip: Clip) -> Clip:
    groups: list[list[int]] = []
    signatures = []
    for column in range(len(clip.durations)):
        parts = []
        for row in range(clip.rows):
            box = (column * clip.width, row * clip.height,
                   (column + 1) * clip.width, (row + 1) * clip.height)
            frame = clip.art.crop(box)
            shadow = clip.shadow.crop(box)
            marker = next((i for i, rgba in enumerate(shadow.get_flattened_data())
                           if rgba == (255, 255, 255, 255)), None)
            _sy, sx = divmod(marker, clip.width) if marker is not None else (
                clip.height // 2, clip.width // 2)
            bounds = frame.getbbox()
            pose = render_frame(frame, sx, bounds[3] - 1 if bounds else 0, 1.0)
            parts.append(pose.tobytes())
        signature = b"".join(parts)
        signatures.append(signature)
        if not groups or signature != signatures[groups[-1][0]]:
            groups.append([column])
        else:
            groups[-1].append(column)
    if len(groups) <= 1 or len(groups) == len(clip.durations):
        return clip

    width, height = clip.width, clip.height * clip.rows
    art = Image.new("RGBA", (width * len(groups), height))
    shadow = Image.new("RGBA", art.size)
    durations = []
    for output_column, source_columns in enumerate(groups):
        durations.append(sum(clip.durations[column] for column in source_columns))
        source_column = source_columns[0]
        for row in range(clip.rows):
            box = (source_column * width, row * clip.height,
                   (source_column + 1) * width, (row + 1) * clip.height)
            art.paste(clip.art.crop(box), (output_column * width, row * clip.height))
            shadow.paste(clip.shadow.crop(box), (output_column * width, row * clip.height))
    return Clip(art, shadow, clip.width, clip.height, tuple(durations), 0)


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
        idle_cells = []
        if idle:
            for art, sx, sy in frames:
                idle_cell = render_frame(art, sx, sy + ground_delta, scale)
                idle_cell.paste(base_cell.crop((0, ANCHOR_Y - 2, CELL, CELL)), (0, ANCHOR_Y - 2))
                idle_cells.append(idle_cell)
            static_idle = len({idle_cells[column].tobytes() for column in positions}) <= 1
        for col, column in enumerate(positions if idle else range(ncols)):
            art, sx, sy = frames[column]
            if art.getbbox() is None:
                cell = base_cell.copy()
            elif idle:
                if static_idle:
                    dy = (0, 1, 1, 0, -1, -1, 0, 0)[col]
                    cell = Image.new("RGBA", base_cell.size)
                    cell.paste(base_cell, (0, dy))
                else:
                    cell = idle_cells[column]
                cell.paste(base_cell.crop((0, ANCHOR_Y - 2, CELL, CELL)), (0, ANCHOR_Y - 2))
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
    is_gen34 = group in {"hoenn", "sinnoh"}
    roles, clips = read_clips(
        source,
        group == "kanto" or dex in FLYING or is_johto_flyer,
        optional_flight=group in {"johto", "hoenn", "sinnoh"} and not is_johto_flyer,
    )
    destination = output / "sprites" / group / stem
    destination.mkdir(parents=True, exist_ok=True)
    emitted = set()
    metadata = []
    idle_clip = clips[roles["idle"]]
    scale = resize_ratio(clips, idle_clip if group in {"kanto", "evolutions", "johto", "hoenn", "sinnoh"} else None)
    for role, name in roles.items():
        clip = clips[name]
        # Kanto flight historically reuses the hop atlas. Keep that shared
        # atlas uncompacted so its frame timings still match the ten-column
        # hop texture; every other flight role gets its own compacted atlas.
        shared_hop_atlas = group == "kanto" and role == "flight" and name == roles["hop"]
        if role == "flight" and name in {"Hop", "LeapForth"} and not shared_hop_atlas:
            clip = compact_flight_loop(clip)
        # Idle and airborne states use different frame and anchor processing.
        mode = role if role in {"idle", "hop", "flight"} else "combat"
        if shared_hop_atlas:
            mode = "hop"
        output_name = f"{mode}-{name.lower()}"
        if output_name not in emitted:
            build_atlas(clip, idle_clip, scale, mode).save(destination / f"{output_name}.png")
            emitted.add(output_name)
        durations = "1, 1, 1, 1, 1, 1, 1, 1" if role == "idle" else ", ".join(map(str, clip.durations))
        # Idle atlases are resampled to eight cells; their source hit frame is
        # not used by the battle player and can exceed the sampled columns.
        hit = 0 if role == "idle" else clip.hit
        metadata.append(f'\t\t"{role}": ["{output_name}", {hit}, [{durations}]],')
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
    source_group.add_argument("--hoenn", action="store_true",
                              help="Import available SpriteCollab animations for Hoenn #0252–0386.")
    source_group.add_argument("--sinnoh", action="store_true",
                              help="Import available SpriteCollab animations for Sinnoh #0387–0493.")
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
    elif args.hoenn:
        group, source, dex, metadata = "hoenn", HOENN_SOURCE, HOENN_DEX, "hoenn_animations.gd"
    elif args.sinnoh:
        group, source, dex, metadata = "sinnoh", SINNOH_SOURCE, SINNOH_DEX, "sinnoh_animations.gd"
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
